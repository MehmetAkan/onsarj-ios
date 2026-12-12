import Foundation
import Observation

/// Kayıt/giriş modalının tek kapısı (K-30). Uygulama katmanı modalı `request`'e göre sunar ve bittiğinde `finish`
/// çağırır.
///
/// - **Plan:** `authorizePlan()` plan başlatan tek yoldur. Kayıtlı ve adlıysa hemen `true`; misafirse kayıt/giriş,
///   adsızsa ad modalı açılır ve sonuç beklenir: başarılıysa `true` (plan kaldığı yerden başlar), vazgeçilirse `false`.
///   Misafirken plan isteği gönderilmez.
/// - **Kayıt gerekiyor (`403 registration_required`) ve Ayarlar:** `requestSignIn` aynı modalı açar, sonuç beklenmez.
///
/// Aynı anda tek modal açılır; açıkken gelen yeni istek yok sayılır (`authorizePlan` `false` döner).
@MainActor
@Observable
public final class AuthGate {
    /// Modalın neden açıldığı.
    public enum Purpose: Sendable, Equatable {
        /// Hedefler'de "Plan"; telefon ekranı gerekçe metnini gösterir.
        case plan
        /// Backend bir istekte kayıt istedi; gerekçe metni gösterilir.
        case registrationRequired
        /// Ayarlar → "Giriş yap / Kayıt ol"; gerekçe metni yok.
        case settings
    }

    /// Açık modalın tanımı.
    public struct Request: Identifiable, Equatable, Sendable {
        public let id = UUID()
        public let purpose: Purpose
        /// Modalın ilk ekranı: telefon ya da (kayıtlı ama adsız oturumda) ad.
        public let entry: SignInEntry

        /// Telefon ekranında "Rota planlamak için…" gerekçesi gösterilir mi.
        public var showsReason: Bool {
            purpose != .settings
        }
    }

    /// Oturumun son bilinen durumu; Ayarlar'daki hesap satırı buna göre değişir.
    public private(set) var access: AccountAccess = .guest
    /// Açık modal; `nil` ise kapalı.
    public private(set) var request: Request?

    @ObservationIgnored private var continuation: CheckedContinuation<Bool, Never>?
    @ObservationIgnored private let readAccess: @MainActor () async -> AccountAccess

    /// - Parameter access: Oturumun güncel durumunu okur.
    public init(access: @escaping @MainActor () async -> AccountAccess) {
        readAccess = access
    }

    /// Oturum değiştiğinde (açılış, giriş, çıkış, oturumun bitmesi) çağrılır.
    public func refresh() async {
        access = await readAccess()
    }

    /// Plan başlatılabilir mi; gerekirse modalı açar ve sonucunu bekler.
    public func authorizePlan() async -> Bool {
        await refresh()
        switch access {
        case .registered: return true
        case .needsName: return await present(.plan, entry: .name)
        case .guest: return await present(.plan, entry: .phone)
        }
    }

    /// Modalı açar; sonuç beklenmez. Kayıtlı ve adlı oturumda bir şey yapmaz.
    public func requestSignIn(_ purpose: Purpose) {
        guard request == nil, access != .registered else { return }
        let entry: SignInEntry = access == .needsName ? .name : .phone
        Task { _ = await present(purpose, entry: entry) }
    }

    /// Modal kapandı. `signedIn`: akış tamamlandı (kayıt/giriş ve gerekiyorsa ad); `false` vazgeçildi (X, aşağı
    /// çekme). İkinci çağrı bir şey yapmaz.
    public func finish(signedIn: Bool) async {
        guard let continuation else {
            request = nil
            return
        }
        self.continuation = nil
        await refresh()
        request = nil
        continuation.resume(returning: signedIn)
    }

    private func present(_ purpose: Purpose, entry: SignInEntry) async -> Bool {
        guard request == nil else { return false }
        request = Request(purpose: purpose, entry: entry)
        return await withCheckedContinuation { continuation = $0 }
    }
}
