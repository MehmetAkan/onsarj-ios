import Foundation
import OnsarjDomain
import Testing

@testable import AuthFeature

@MainActor
@Suite("Kayıt/giriş akışı")
struct SignInFlowModelTests {
    /// Kod gönderme ve doğrulamanın taklidi.
    private actor ScriptedSignIn: PhoneSignIn {
        var starts: [String] = []
        var verifications: [(challenge: String, code: String)] = []
        var result = PhoneSignInResult(isNewUser: true, needsName: true)
        var startError: PhoneSignInError?

        func setResult(_ result: PhoneSignInResult) { self.result = result }
        func setStartError(_ error: PhoneSignInError?) { startError = error }

        func start(phoneNumber: String) async throws(PhoneSignInError) -> OtpChallenge {
            starts.append(phoneNumber)
            if let startError { throw startError }
            return OtpChallenge(id: "c-\(starts.count)", expiresIn: 300, resendAfter: 30 + starts.count)
        }

        func verify(_ challenge: OtpChallenge, code: String) async throws(PhoneSignInError) -> PhoneSignInResult {
            verifications.append((challenge.id, code))
            guard code == "123456" else { throw .invalidCode }
            return result
        }
    }

    /// Adı kaydeder ya da başarısız olur.
    private actor NameRecorder: AccountRepository {
        nonisolated let supportsEmail = false
        var names: [PersonName] = []
        var fails = false

        func setFails(_ fails: Bool) { self.fails = fails }

        func updateName(_ name: PersonName) async throws -> UserAccount {
            names.append(name)
            if fails { throw AccountRepositoryError.notSignedIn }
            return UserAccount(
                id: UserAccount.ID("u"), supportID: nil, fullName: name.fullName, givenName: name.first,
                familyName: name.last, phoneNumber: "+905321234567",
                email: nil, createdAt: .distantPast)
        }

        func account() async throws -> UserAccount { throw AccountRepositoryError.notSignedIn }
        func updateEmail(_ email: String?) async throws -> UserAccount { throw AccountRepositoryError.emailUnsupported }
        func signOut() async throws {}
        func deleteAccount() async throws {}
    }

    @MainActor
    private final class Finish {
        var calls = 0
    }

    private func flow(
        _ entry: SignInEntry, signIn: ScriptedSignIn, account: NameRecorder = NameRecorder(), finish: Finish
    ) -> SignInFlowModel {
        SignInFlowModel(entry: entry, signIn: signIn, account: account) { finish.calls += 1 }
    }

    /// Ev sahibinin yolu (yığınsız giriş).
    @MainActor
    private final class HostPath {
        var steps: [SignInFlowModel.Step] = []
        var needsNameCalls = 0

        var navigation: SignInFlowModel.HostNavigation {
            SignInFlowModel.HostNavigation(
                push: { self.steps.append($0) },
                pop: { if !self.steps.isEmpty { self.steps.removeLast() } }
            )
        }
    }

    private func hostedFlow(signIn: ScriptedSignIn, host: HostPath, finish: Finish) -> SignInFlowModel {
        SignInFlowModel(
            entry: .phone, signIn: signIn, account: NameRecorder(), host: host.navigation,
            onNeedsName: { host.needsNameCalls += 1 }, onFinished: { finish.calls += 1 })
    }

    @Test("Yığınsız giriş: kod adımı ev sahibinin yoluna itilir, geri oradan çıkarır; kendi yığını boş kalır")
    func hostedPushesToHost() async throws {
        let host = HostPath()
        let model = hostedFlow(signIn: ScriptedSignIn(), host: host, finish: Finish())
        try await model.requestCode(for: "+905321234567")
        #expect(host.steps == [.code])
        #expect(model.path.isEmpty)
        model.pop()
        #expect(host.steps.isEmpty)
    }

    @Test("Yığınsız giriş: ad gerekiyorsa ad köküne geçilmez, ev sahibine bildirilir")
    func hostedNeedsNameNotifiesHost() async throws {
        let host = HostPath()
        let finish = Finish()
        let model = hostedFlow(signIn: ScriptedSignIn(), host: host, finish: finish)
        try await model.requestCode(for: "+905321234567")
        try await model.verify("123456")
        #expect(host.needsNameCalls == 1)
        #expect(model.root == .phone)
        #expect(finish.calls == 0)
    }

    @Test("Yığınsız giriş: adlı hesapta akış biter")
    func hostedExistingUserFinishes() async throws {
        let signIn = ScriptedSignIn()
        await signIn.setResult(PhoneSignInResult(isNewUser: false, needsName: false))
        let host = HostPath()
        let finish = Finish()
        let model = hostedFlow(signIn: signIn, host: host, finish: finish)
        try await model.requestCode(for: "+905321234567")
        try await model.verify("123456")
        #expect(finish.calls == 1)
        #expect(host.needsNameCalls == 0)
    }

    @Test("Karşılama → telefon → kod: kod istenir, kod ekranı açılır")
    func welcomeToCode() async throws {
        let signIn = ScriptedSignIn()
        let model = flow(.welcome, signIn: signIn, finish: Finish())
        model.openPhone()
        try await model.requestCode(for: "+905321234567")
        #expect(model.path == [.phone, .code])
        #expect(model.challenge?.id == "c-1")
        #expect(await signIn.starts == ["+905321234567"])
    }

    @Test("Kod istenemezse kod ekranı açılmaz")
    func startFailureStaysOnPhone() async {
        let signIn = ScriptedSignIn()
        await signIn.setStartError(.rateLimited(retryAfter: 40))
        let model = flow(.phone, signIn: signIn, finish: Finish())
        await #expect(throws: PhoneSignInError.rateLimited(retryAfter: 40)) {
            try await model.requestCode(for: "+905321234567")
        }
        #expect(model.path.isEmpty)
    }

    @Test("Tekrar gönderme aynı numaraya yeni oturum açar ve yeni süreyi verir")
    func resend() async throws {
        let signIn = ScriptedSignIn()
        let model = flow(.phone, signIn: signIn, finish: Finish())
        try await model.requestCode(for: "+905321234567")
        #expect(try await model.resendCode() == 32)
        #expect(model.challenge?.id == "c-2")
        #expect(await signIn.starts == ["+905321234567", "+905321234567"])
    }

    @Test("Yeni hesap: kod doğrulanınca ad köke geçer, yığın boşalır; ad kaydedilince akış biter")
    func newUserGoesToName() async throws {
        let signIn = ScriptedSignIn()
        let account = NameRecorder()
        let finish = Finish()
        let model = flow(.phone, signIn: signIn, account: account, finish: finish)
        try await model.requestCode(for: "+905321234567")
        try await model.verify("123456")
        #expect(model.root == .name)
        #expect(model.path.isEmpty, "Ad ekranından koda dönülemez")
        #expect(model.isAtNameStep)
        #expect(finish.calls == 0)

        #expect(await model.saveName(PersonName(first: "Ayşe", last: "Kaya")))
        #expect(await account.names == [PersonName(first: "Ayşe", last: "Kaya")])
        #expect(finish.calls == 1)
    }

    @Test("Var olan adlı hesap: ad adımı gelmez, akış biter")
    func existingUserFinishes() async throws {
        let signIn = ScriptedSignIn()
        await signIn.setResult(PhoneSignInResult(isNewUser: false, needsName: false))
        let finish = Finish()
        let model = flow(.phone, signIn: signIn, finish: finish)
        try await model.requestCode(for: "+905321234567")
        try await model.verify("123456")
        #expect(finish.calls == 1)
        #expect(model.root == .phone)
    }

    @Test("Yanlış kod akışı ilerletmez")
    func invalidCode() async throws {
        let finish = Finish()
        let model = flow(.phone, signIn: ScriptedSignIn(), finish: finish)
        try await model.requestCode(for: "+905321234567")
        await #expect(throws: PhoneSignInError.invalidCode) { try await model.verify("000000") }
        #expect(model.path == [.code])
        #expect(finish.calls == 0)
    }

    @Test("Ad kaydedilemezse akış bitmez")
    func nameSaveFailure() async {
        let account = NameRecorder()
        await account.setFails(true)
        let finish = Finish()
        let model = flow(.name, signIn: ScriptedSignIn(), account: account, finish: finish)
        #expect(model.isAtNameStep)
        #expect(await model.saveName(PersonName(first: "Ayşe", last: "Kaya")) == false)
        #expect(finish.calls == 0)
    }
}
