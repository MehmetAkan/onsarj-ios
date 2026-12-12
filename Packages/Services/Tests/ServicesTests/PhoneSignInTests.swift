import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import AuthService

@Suite("Telefonla giriş")
struct PhoneSignInTests {
    private static let challengeJSON = #"{"challenge_id":"c-1","expires_in_s":300,"resend_after_s":45}"#
    private static let challenge = OtpChallenge(id: "c-1", expiresIn: 300, resendAfter: 45)

    private struct Context {
        let harness: AuthHarness
        let signIn: RemotePhoneSignIn
        let onboarding: OnboardingChoiceStore
    }

    /// Misafir oturumuyla başlar; `/auth/guest` dışındaki yollar `route`'a gider.
    private static func context(_ route: @escaping AuthStub.Route) async throws -> Context {
        let harness = try AuthHarness { path, request in
            path == "/auth/guest"
                ? URLProtocolStub.Reply(201, json: AuthStub.sessionJSON("g")) : route(path, request)
        }
        await harness.manager.start()
        let onboarding = OnboardingChoiceStore(suiteName: "onsarj.test.onboarding.\(UUID().uuidString)")
        let signIn = RemotePhoneSignIn(client: harness.api, session: harness.manager, onboarding: onboarding)
        return Context(harness: harness, signIn: signIn, onboarding: onboarding)
    }

    private static func registered(isNewUser: Bool, fullName: String?) -> URLProtocolStub.Reply {
        let user = AuthStub.userJSON(id: "u-1", kind: "registered", phone: "+905321234567", fullName: fullName)
        return URLProtocolStub.Reply(200, json: AuthStub.sessionJSON("r", user: user, isNewUser: isNewUser))
    }

    // MARK: - Kod gönderme

    @Test("Kod gönderme: numara gövdede, token'sız; yanıt OtpChallenge'a eşlenir")
    func startMapsChallenge() async throws {
        let context = try await Self.context { _, _ in URLProtocolStub.Reply(200, json: Self.challengeJSON) }
        let challenge = try await context.signIn.start(phoneNumber: "+905321234567")
        #expect(challenge == Self.challenge)
        #expect(context.harness.body(of: "/auth/otp/start") == ["phone": "+905321234567"])
        #expect(context.harness.authorization(of: "/auth/otp/start") == nil)
    }

    @Test(
        "Kod gönderme hataları",
        arguments: [
            (AuthStub.error(422, "validation_failed"), PhoneSignInError.invalidPhoneNumber),
            (AuthStub.error(429, "rate_limited", headers: ["Retry-After": "42"]), .rateLimited(retryAfter: 42)),
            (AuthStub.error(429, "rate_limited"), .rateLimited(retryAfter: nil)),
            (AuthStub.error(503, "sms_unavailable"), .smsUnavailable),
            (AuthStub.error(500, "internal"), .unavailable),
        ]
    )
    func startErrors(_ reply: URLProtocolStub.Reply, expected: PhoneSignInError) async throws {
        let context = try await Self.context { _, _ in reply }
        let error = await #expect(throws: PhoneSignInError.self) {
            try await context.signIn.start(phoneNumber: "+905321234567")
        }
        #expect(error == expected)
    }

    @Test("Bağlantı yokken kod gönderme offline")
    func offlineMapping() {
        #expect(RemotePhoneSignIn.signInError(from: APIError.offline, invalidInput: .invalidCode) == .offline)
        #expect(RemotePhoneSignIn.signInError(from: APIError.timedOut, invalidInput: .invalidCode) == .offline)
    }

    // MARK: - Doğrulama

    @Test("Doğrulama misafir token'ıyla gider; yeni çift eskisinin yerine geçer, karşılama seçimi tamamlanır")
    func verifySwapsTokens() async throws {
        let context = try await Self.context { _, _ in Self.registered(isNewUser: true, fullName: nil) }
        let result = try await context.signIn.verify(Self.challenge, code: "123456")
        #expect(context.harness.authorization(of: "/auth/otp/verify") == "Bearer g-access")
        #expect(context.harness.body(of: "/auth/otp/verify") == ["challenge_id": "c-1", "code": "123456"])
        #expect(await context.harness.manager.accessToken() == "r-access")
        #expect(await context.harness.manager.state == .registered(UserAccount.ID("u-1")))
        #expect(context.harness.store.load()?.tokens.refreshToken == "r-refresh")
        #expect(context.onboarding.isCompleted)
        #expect(result == PhoneSignInResult(isNewUser: true, needsName: true))
    }

    @Test(
        "is_new_user ve ad: ad adımı yalnızca yeni hesapta ya da adı boş hesapta",
        arguments: [
            (true, String?.none, true),
            (false, "Ayşe Kaya", false),
            (false, String?.none, true),
        ]
    )
    func nameStepBranching(isNewUser: Bool, fullName: String?, needsName: Bool) async throws {
        let context = try await Self.context { _, _ in Self.registered(isNewUser: isNewUser, fullName: fullName) }
        let result = try await context.signIn.verify(Self.challenge, code: "123456")
        #expect(result.needsName == needsName)
        #expect(await context.harness.manager.needsName == needsName)
    }

    @Test("400 invalid_code: kod hatası, oturum misafir kalır")
    func invalidCode() async throws {
        let context = try await Self.context { _, _ in AuthStub.error(400, "invalid_code") }
        let error = await #expect(throws: PhoneSignInError.self) {
            try await context.signIn.verify(Self.challenge, code: "000000")
        }
        #expect(error == .invalidCode)
        #expect(await context.harness.manager.accessToken() == "g-access")
        #expect(!context.onboarding.isCompleted)
    }
}
