import Foundation
import Observation
import OnsarjDomain

/// Kayıt/giriş akışının durumu: hangi adımda olunduğu, kodun oturumu ve isteklerin sonuçları.
///
/// Kod doğrulanınca ad gerekiyorsa ad adımı akışın köküne geçer ve yığın boşalır: ad ekranından kod ya da telefon
/// ekranına hiçbir yoldan dönülemez (kod tek kullanımlıktır, oturum artık kayıtlıdır).
///
/// Yığınsız girişte (`SignInHostedFlow`) adımlar ev sahibinin yoluna itilir (`host`); ad gerekiyorsa akış kendi
/// köküne geçmez, `onNeedsName` çağrılır ve ad adımını uygulama katmanı geri dönülemeyecek biçimde açar.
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

    /// Yığınsız girişte adımların itildiği ev sahibi yolu.
    struct HostNavigation {
        let push: @MainActor (Step) -> Void
        let pop: @MainActor () -> Void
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
    @ObservationIgnored private let host: HostNavigation?
    @ObservationIgnored private let onNeedsName: (@MainActor () -> Void)?

    /// - Parameters:
    ///   - host: Verilirse adımlar akışın kendi yığınına (`path`) değil ev sahibinin yoluna itilir.
    ///   - onNeedsName: Verilirse ad gerektiğinde akış ad köküne geçmez, bu çağrılır (yığınsız giriş).
    init(
        entry: SignInEntry,
        signIn: any PhoneSignIn,
        account: any AccountRepository,
        host: HostNavigation? = nil,
        onNeedsName: (@MainActor () -> Void)? = nil,
        onFinished: @escaping @MainActor () -> Void
    ) {
        root = Root(entry)
        self.signIn = signIn
        self.account = account
        self.host = host
        self.onNeedsName = onNeedsName
        self.onFinished = onFinished
    }

    /// Ad adımında modal aşağı çekilerek kapatılamaz.
    var isAtNameStep: Bool {
        root == .name
    }

    /// Karşılamadan telefon ekranına.
    func openPhone() {
        push(.phone)
    }

    func pop() {
        if let host {
            host.pop()
            return
        }
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    private func push(_ step: Step) {
        if let host {
            host.push(step)
        } else {
            path.append(step)
        }
    }

    /// Numaraya kod gönderir; başarılıysa kod ekranı açılır.
    func requestCode(for phoneNumber: String) async throws(PhoneSignInError) {
        challenge = try await signIn.start(phoneNumber: phoneNumber)
        self.phoneNumber = phoneNumber
        push(.code)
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
        if let onNeedsName {
            onNeedsName()
            return
        }
        path.removeAll()
        root = .name
    }

    /// Ad ve soyadı ayrı kaydeder; başarılıysa akış biter. Başarısızsa `false`.
    func saveName(_ name: PersonName) async -> Bool {
        do {
            _ = try await account.updateName(name)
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
