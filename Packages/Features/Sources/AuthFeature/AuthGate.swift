import Foundation
import Observation

/// Kayıt/giriş modalının tek kapısı (K-30). Uygulama katmanı modalı `request`'e göre sunar ve bittiğinde `finish`
/// çağırır.
///
/// - **Plan:** `authorizePlan()` plan başlatan tek yoldur. Kayıtlı ve adlıysa hemen `true`; misafirse kayıt/giriş,
///   adsızsa ad modalı açılır ve sonuç beklenir: başarılıysa `true` (plan kaldığı yerden başlar), vazgeçilirse `false`.
///   Misafirken plan isteği gönderilmez.
/// - **Oy verme:** `authorize(.rating)` aynı kuralla çalışır.
/// - **Kayıt gerekiyor (`403 registration_required`):** `requestSignIn` aynı modalı açar, sonuç beklenmez.
///
/// Misafirin ana haritadaki aksiyonları bu modala değil küçük modala (`GuestPromptView`) gider; uygulama katmanı
/// kararı `access`'e bakarak verir (K-30 ek notu).
///
/// Aynı anda tek modal açılır; açıkken gelen yeni istek yok sayılır (`authorizePlan` `false` döner).
@MainActor
@Observable
public final class AuthGate {
    /// Modalın neden açıldığı.
    public enum Purpose: Sendable, Equatable {
        /// Hedefler'de "Plan"; telefon ekranı gerekçe metnini gösterir.
        case plan
        /// İstasyonun oylar sayfasında oy verme.
        case rating
        /// Backend bir istekte kayıt istedi; gerekçe metni gösterilir.
        case registrationRequired
    }

    /// Açık modalın tanımı.
    public struct Request: Identifiable, Equatable, Sendable {
        public let id = UUID()
        public let purpose: Purpose
        /// Modalın ilk ekranı: telefon ya da (kayıtlı ama adsız oturumda) ad.
        public let entry: SignInEntry
    }

    /// Oturumun son bilinen durumu. Misafirde ana haritadaki her aksiyon küçük modalı açar.
    public private(set) var access: AccountAccess
    /// Açık modal; `nil` ise kapalı.
    public private(set) var request: Request?

    @ObservationIgnored private var continuation: CheckedContinuation<Bool, Never>?
    @ObservationIgnored private let readAccess: @MainActor () async -> AccountAccess

    /// - Parameters:
    ///   - initialAccess: Açılıştaki durum (Keychain'deki oturumdan, ağ beklenmeden); ilk `refresh`'e kadar geçerli.
    ///     Böylece kayıtlı kullanıcı açılışta bir an misafir sayılmaz.
    ///   - access: Oturumun güncel durumunu okur.
    public init(initialAccess: AccountAccess = .guest, access: @escaping @MainActor () async -> AccountAccess) {
        self.access = initialAccess
        readAccess = access
    }

    /// Oturum değiştiğinde (açılış, giriş, çıkış, oturumun bitmesi) çağrılır.
    public func refresh() async {
        access = await readAccess()
    }

    /// Plan başlatılabilir mi; gerekirse modalı açar ve sonucunu bekler.
    public func authorizePlan() async -> Bool {
        await authorize(.plan)
    }

    /// Hesap isteyen bir eylem (plan, oy verme) yapılabilir mi: kayıtlı ve adlıysa hemen `true`; değilse kayıt/giriş
    /// ya da ad modalı açılır ve sonucu beklenir.
    public func authorize(_ purpose: Purpose) async -> Bool {
        await refresh()
        switch access {
        case .registered: return true
        case .needsName: return await present(purpose, entry: .name)
        case .guest: return await present(purpose, entry: .phone)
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
