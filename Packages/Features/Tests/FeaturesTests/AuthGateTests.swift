import Foundation
import OnsarjDomain
import Testing

@testable import AuthFeature

@MainActor
@Suite("Kayıt kapısı (K-30)")
struct AuthGateTests {
    /// Oturumun durumu; testte değiştirilir (giriş, ad girilmesi).
    @MainActor
    private final class Session {
        var access: AccountAccess

        init(_ access: AccountAccess) {
            self.access = access
        }
    }

    /// Kapının modal açmasını bekler.
    private func waitForRequest(_ gate: AuthGate) async -> AuthGate.Request? {
        for _ in 0..<100 where gate.request == nil {
            await Task.yield()
        }
        return gate.request
    }

    @Test("Kayıtlı ve adlı oturumda plan hemen başlar; modal açılmaz")
    func registeredPlansImmediately() async {
        let session = Session(.registered)
        let gate = AuthGate { session.access }
        #expect(await gate.authorizePlan())
        #expect(gate.request == nil)
    }

    @Test("Misafir Plan'a basınca modal açılır; kayıt olununca plan kaldığı yerden başlar")
    func guestPlanStartsAfterRegistration() async {
        let session = Session(.guest)
        let gate = AuthGate { session.access }
        let plan = Task { await gate.authorizePlan() }

        let request = await waitForRequest(gate)
        #expect(request?.purpose == .plan)
        #expect(request?.entry == .phone)

        session.access = .registered
        await gate.finish(signedIn: true)
        #expect(await plan.value)
        #expect(gate.request == nil)
        #expect(gate.access == .registered)
    }

    @Test("Vazgeçilirse plan başlamaz; ikinci kapanış bir şey yapmaz")
    func cancelKeepsDestinations() async {
        let gate = AuthGate { .guest }
        let plan = Task { await gate.authorizePlan() }
        _ = await waitForRequest(gate)
        await gate.finish(signedIn: false)
        await gate.finish(signedIn: true)
        #expect(await plan.value == false)
    }

    @Test("Kayıtlı ama adsız oturumda Plan önce ad modalını açar")
    func namelessPlanAsksForName() async {
        let session = Session(.needsName)
        let gate = AuthGate { session.access }
        let plan = Task { await gate.authorizePlan() }
        #expect(await waitForRequest(gate)?.entry == .name)
        session.access = .registered
        await gate.finish(signedIn: true)
        #expect(await plan.value)
    }

    @Test("403 registration_required aynı modalı açar; açık modal varken yenisi açılmaz; kayıtlıda açılmaz")
    func requestSignIn() async {
        let gate = AuthGate { .guest }
        await gate.refresh()
        gate.requestSignIn(.registrationRequired)
        let first = await waitForRequest(gate)
        #expect(first?.purpose == .registrationRequired)
        gate.requestSignIn(.registrationRequired)
        #expect(gate.request?.id == first?.id, "Açık modal varken yenisi açılmaz")
        await gate.finish(signedIn: false)
        #expect(gate.request == nil)

        let registered = AuthGate { .registered }
        await registered.refresh()
        registered.requestSignIn(.registrationRequired)
        await Task.yield()
        #expect(registered.request == nil)
    }

    @Test("Oturum durumu erişime çevrilir")
    func accessMapping() {
        let id = UserAccount.ID("u")
        #expect(AccountAccess(state: .none, needsName: false) == .guest)
        #expect(AccountAccess(state: .guest(id), needsName: false) == .guest)
        #expect(AccountAccess(state: .registered(id), needsName: true) == .needsName)
        #expect(AccountAccess(state: .registered(id), needsName: false) == .registered)
    }

    @Test("Kapının ilk durumu açılıştaki oturumdan gelir; ilk yenilemeye kadar geçerlidir (K-30 ek notu)")
    func initialAccess() async {
        let session = Session(.guest)
        let gate = AuthGate(initialAccess: .registered) { session.access }
        #expect(gate.access == .registered, "Kayıtlı kullanıcı açılışta bir an misafir sayılmaz")
        await gate.refresh()
        #expect(gate.access == .guest)
        #expect(AuthGate { .registered }.access == .guest)
    }
}

@Suite("Açılış hedefi (K-30)")
struct LaunchDestinationTests {
    private static let now = Date(timeIntervalSince1970: 1_797_071_400)

    private static func session(
        _ kind: StoredSession.Kind, needsName: Bool = false, expired: Bool = false
    ) -> StoredSession {
        StoredSession(
            userID: UserAccount.ID("u"), kind: kind,
            tokens: SessionTokens(
                accessToken: "a", accessExpiresAt: now, refreshToken: "r",
                refreshExpiresAt: now.addingTimeInterval(expired ? -1 : 86_400)),
            needsName: needsName)
    }

    @Test(
        "Kayıtlı → harita; adsız kayıtlı → ad; misafir seçimi → harita; hiçbiri → karşılama",
        arguments: [
            (StoredSession?.some(session(.registered)), false, LaunchDestination.home),
            (session(.registered, needsName: true), true, .nameEntry),
            (session(.guest), true, .home),
            (session(.guest), false, .welcome),
            (nil, true, .home),
            (nil, false, .welcome),
            (session(.registered, expired: true), true, .home),
        ]
    )
    func destination(restored: StoredSession?, onboardingCompleted: Bool, expected: LaunchDestination) {
        let destination = LaunchDestination(
            restored: restored, onboardingCompleted: onboardingCompleted, now: Self.now)
        #expect(destination == expected)
    }

    @Test(
        "Açılıştaki erişim: kayıtlı, adsız kayıtlı; misafir, oturum yok ve süresi geçmiş kayıtlı misafir sayılır",
        arguments: [
            (StoredSession?.some(session(.registered)), AccountAccess.registered),
            (session(.registered, needsName: true), .needsName),
            (session(.guest), .guest),
            (nil, .guest),
            (session(.registered, expired: true), .guest),
        ]
    )
    func launchAccess(restored: StoredSession?, expected: AccountAccess) {
        #expect(AccountAccess(restored: restored, now: Self.now) == expected)
    }
}
