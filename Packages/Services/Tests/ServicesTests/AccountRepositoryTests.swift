import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import AuthService

@Suite("Hesap deposu")
struct AccountRepositoryTests {
    private struct Context {
        let harness: AuthHarness
        let repository: RemoteAccountRepository
        let onboarding: OnboardingChoiceStore
    }

    /// Kayıtlı oturumla başlar; `/auth/guest` yeni misafir (`u-guest`) açar, diğer yollar `route`'a gider.
    private static func context(
        kind: StoredSession.Kind = .registered, _ route: @escaping AuthStub.Route
    ) async throws -> Context {
        let harness = try AuthHarness(store: InMemorySessionStore(AuthStub.stored("r", kind: kind))) { path, request in
            path == "/auth/guest"
                ? URLProtocolStub.Reply(201, json: AuthStub.sessionJSON("g", id: "u-guest")) : route(path, request)
        }
        await harness.manager.start()
        let onboarding = OnboardingChoiceStore(suiteName: "onsarj.test.onboarding.\(UUID().uuidString)")
        onboarding.markCompleted()
        let repository = RemoteAccountRepository(client: harness.api, session: harness.manager, onboarding: onboarding)
        return Context(harness: harness, repository: repository, onboarding: onboarding)
    }

    private static let userJSON = AuthStub.userJSON(
        id: "u-0", kind: "registered", phone: "+905321234567", fullName: "Ayşe Kaya")

    @Test("Hesap User şemasından eşlenir; e-posta ve destek kimliği sözleşmede yok")
    func accountMapping() async throws {
        let context = try await Self.context { _, _ in URLProtocolStub.Reply(200, json: Self.userJSON) }
        let account = try await context.repository.account()
        #expect(account.fullName == "Ayşe Kaya")
        #expect(account.phoneNumber == "+905321234567")
        #expect(account.supportID == nil)
        #expect(account.email == nil)
        #expect(!context.repository.supportsEmail)
    }

    @Test("Misafirde hesap istenmez")
    func guestHasNoAccount() async throws {
        let context = try await Self.context(kind: .guest) { _, _ in URLProtocolStub.Reply(200, json: Self.userJSON) }
        await #expect(throws: AccountRepositoryError.notSignedIn) { try await context.repository.account() }
        #expect(context.harness.count("/me") == 0)
    }

    @Test("Ad kırpılarak gönderilir; ad adımı tamamlanır")
    func updateName() async throws {
        let context = try await Self.context { _, _ in URLProtocolStub.Reply(200, json: Self.userJSON) }
        await context.harness.manager.adopt(AuthStub.stored("r", needsName: true))
        _ = try await context.repository.updateName("  Ayşe Kaya ")
        #expect(context.harness.body(of: "/me") == ["full_name": "Ayşe Kaya"])
        #expect(await !context.harness.manager.needsName)
    }

    @Test("Ad sınır dışındaysa istek atılmaz; 403 registration_required kendi hatasına eşlenir")
    func updateNameErrors() async throws {
        let context = try await Self.context { _, _ in AuthStub.error(403, "registration_required") }
        await #expect(throws: AccountRepositoryError.invalidName) {
            try await context.repository.updateName(String(repeating: "a", count: 81))
        }
        #expect(context.harness.count("/me") == 0)
        await #expect(throws: AccountRepositoryError.registrationRequired) {
            try await context.repository.updateName("Ayşe")
        }
    }

    @Test(
        "Çıkış ve silme: istek gider, oturum misafire döner, karşılama seçimi sıfırlanır",
        arguments: [("/auth/logout", true), ("/me", false)]
    )
    func endSession(path: String, isSignOut: Bool) async throws {
        let context = try await Self.context { _, _ in URLProtocolStub.Reply(204) }
        if isSignOut {
            try await context.repository.signOut()
        } else {
            try await context.repository.deleteAccount()
        }
        #expect(context.harness.authorization(of: path) == "Bearer r-access")
        #expect(await context.harness.manager.state == .guest(UserAccount.ID("u-guest")))
        #expect(!context.onboarding.isCompleted)
        #expect(await AuthStub.first(of: context.harness.manager.endings) == nil)
    }

    @Test("Silme başarısızsa oturum ve seçim kalır")
    func failedDeletionKeepsSession() async throws {
        let context = try await Self.context { _, _ in AuthStub.error(500, "internal") }
        await #expect(throws: APIError.self) { try await context.repository.deleteAccount() }
        #expect(await context.harness.manager.state == .registered(UserAccount.ID("u-0")))
        #expect(context.onboarding.isCompleted)
    }
}
