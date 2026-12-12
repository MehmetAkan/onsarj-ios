import Foundation
import Observation
import OnsarjDomain

/// Kayıt/giriş akışının durumu: hangi adımda olunduğu, kodun oturumu ve isteklerin sonuçları.
///
/// Kod doğrulanınca ad gerekiyorsa ad adımı akışın köküne geçer ve yığın boşalır: ad ekranından kod ya da telefon
/// ekranına hiçbir yoldan dönülemez (kod tek kullanımlıktır, oturum artık kayıtlıdır).
@MainActor
@Observable
final class SignInFlowModel {
    /// Akışın kökü.
    enum Root: Equatable {
        case welcome
        case phone
        case name

        init(_ entry: SignInEntry) {
            switch entry {
            case .welcome: self = .welcome
            case .phone: self = .phone
            case .name: self = .name
            }
        }
    }

    /// Kökün üstündeki adımlar.
    enum Step: Hashable {
        case phone
        case code
    }

    private(set) var root: Root
    var path: [Step] = []
    /// Son gönderilen kodun oturumu; yalnızca bellekte.
    private(set) var challenge: OtpChallenge?
    /// Kodun gönderildiği numara, E.164.
    private(set) var phoneNumber: String?

    @ObservationIgnored private let signIn: any PhoneSignIn
    @ObservationIgnored private let account: any AccountRepository
    @ObservationIgnored private let onFinished: @MainActor () -> Void

    init(
        entry: SignInEntry,
        signIn: any PhoneSignIn,
        account: any AccountRepository,
        onFinished: @escaping @MainActor () -> Void
    ) {
        root = Root(entry)
        self.signIn = signIn
        self.account = account
        self.onFinished = onFinished
    }

    /// Ad adımında modal aşağı çekilerek kapatılamaz.
    var isAtNameStep: Bool {
        root == .name
    }

    /// Karşılamadan telefon ekranına.
    func openPhone() {
        path.append(.phone)
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    /// Numaraya kod gönderir; başarılıysa kod ekranı açılır.
    func requestCode(for phoneNumber: String) async throws(PhoneSignInError) {
        challenge = try await signIn.start(phoneNumber: phoneNumber)
        self.phoneNumber = phoneNumber
        path.append(.code)
    }

    /// Kodu yeniden gönderir; yeni bekleme süresini (saniye) döner.
    func resendCode() async throws(PhoneSignInError) -> Int {
        guard let phoneNumber else { throw .unavailable }
        let challenge = try await signIn.start(phoneNumber: phoneNumber)
        self.challenge = challenge
        return challenge.resendAfter
    }

    /// Kodu doğrular. Ad gerekiyorsa ad adımına geçer; gerekmiyorsa akış biter.
    func verify(_ code: String) async throws(PhoneSignInError) {
        guard let challenge else { throw .invalidCode }
        let result = try await signIn.verify(challenge, code: code)
        self.challenge = nil
        guard result.needsName else {
            onFinished()
            return
        }
        path.removeAll()
        root = .name
    }

    /// Adı kaydeder; başarılıysa akış biter. Başarısızsa `false`.
    func saveName(_ fullName: String) async -> Bool {
        do {
            _ = try await account.updateName(fullName)
        } catch {
            return false
        }
        onFinished()
        return true
    }
}

/// Kayıt/giriş akışının ilk ekranı.
public enum SignInEntry: Sendable, Equatable {
    /// Karşılama (açılış); telefon ekranında "Misafir olarak devam et" bulunur.
    case welcome
    /// Telefon (tetikleyiciyle açılan modal).
    case phone
    /// Yalnızca ad: oturum kayıtlı ama adsız.
    case name
}
