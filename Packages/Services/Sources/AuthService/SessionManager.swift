import Foundation
import Networking
import OnsarjCore
import OnsarjDomain

/// Uygulamanın tek oturum yöneticisi: oturumu açar, saklar, access token'ı verir ve yeniler.
///
/// - **Açılış (`start`):** saklı oturum varsa kullanılır; yoksa misafir oturumu açılır (`POST /auth/guest`). Misafir
///   açılamazsa uygulama yine açılır, durum `none` kalır ve bir sonraki açılışta yeniden denenir (açılış başına bir
///   deneme). Saklı oturum `init`'te okunur (`restoredSession`); ilk ekran ağ beklemeden seçilir. Token isteyen her
///   çağrı açılışı bekler (gerekirse başlatır): açılışta ekranların attığı ilk istekler (ör. araç kartı) misafir
///   oturumu açılmadan token'sız gitmez.
/// - **Yenileme:** `APIClient` `401 invalid_token` aldığında çağırır. Eşzamanlı istekler tek yenilemeyi bekler.
///   Yenilenen çift hemen Keychain'e yazılır; eski refresh token bir daha gönderilmez.
/// - **Oturumun bitmesi:** refresh `401 invalid_refresh_token` alırsa ya da `refresh_expires_at` istemcinin saatine
///   göre geçmişse (istek atılmadan): Keychain temizlenir, `endings` akışına biten oturumun türü gider ve yeni misafir
///   oturumu açılır.
/// - **Giriş ve çıkış:** telefonla doğrulanan oturum `adopt` ile benimsenir (eski çift bırakılır); çıkış ve hesap
///   silme `signOut` ile oturumu kapatır ve yeni misafir açar. Bunlar `endings`'e sinyal vermez.
///
/// Yenileme sürerken oturum değişirse (giriş, çıkış) yenilemenin sonucu yeni oturumu ezmez.
public actor SessionManager: AccessTokenProviding {
    /// Oturum istem dışı bittiğinde biten oturumun türünü verir. Tek dinleyici: uygulama katmanı.
    public nonisolated let endings: AsyncStream<StoredSession.Kind>
    /// Açılışta Keychain'den okunan oturum.
    public nonisolated let restoredSession: StoredSession?

    private let endingsContinuation: AsyncStream<StoredSession.Kind>.Continuation
    private let store: any SessionStoring
    private let client: APIClient
    private let now: @Sendable () -> Date
    private let log = Log(.session)

    private var session: StoredSession?
    private var refreshTask: Task<SessionTokens, any Error>?
    private var guestTask: Task<Void, Never>?
    private var startTask: Task<Void, Never>?

    /// - Parameters:
    ///   - store: Oturumun güvenli deposu; saklı oturum burada bir kez okunur.
    ///   - client: Kimlik uç noktalarının istemcisi; **token kaynağı verilmemiş** olmalıdır (bu uç noktalar
    ///     `security: []`, yenileme döngüye girmez).
    ///   - now: Saat; testler sabit verir.
    public init(store: any SessionStoring, client: APIClient, now: @escaping @Sendable () -> Date = Date.init) {
        self.store = store
        self.client = client
        self.now = now
        restoredSession = store.load()
        (endings, endingsContinuation) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
    }

    /// Geçerli oturum durumu.
    public var state: SessionState {
        session?.state ?? .none
    }

    /// Kayıtlı hesabın adı henüz girilmedi (K-30).
    public var needsName: Bool {
        session?.needsName ?? false
    }

    /// Açılış: yalnızca ilk çağrı çalışır, sonrakiler onu bekler (açılış başına bir deneme).
    public func start() async {
        if startTask == nil {
            startTask = Task { await restoreOrOpenGuest() }
        }
        await startTask?.value
    }

    private func restoreOrOpenGuest() async {
        // Açılıştan önce benimsenmiş oturum (`adopt`) korunur.
        guard session == nil else { return }
        guard let stored = restoredSession else {
            await openGuestSession()
            return
        }
        guard stored.tokens.refreshExpiresAt > now() else {
            log.notice("Saklı oturumun yenileme süresi dolmuş; oturum istek atılmadan bitirildi.")
            await endSession(stored.kind)
            return
        }
        session = stored
        log.info("Saklı oturum kullanılıyor (\(stored.kind.rawValue)).")
    }

    // MARK: - Giriş ve çıkış

    /// Telefonla doğrulanmış oturuma geçer: yeni çift Keychain'e yazılır, eski çift bırakılır.
    public func adopt(_ signedIn: StoredSession) {
        session = signedIn
        persist(signedIn)
        log.info("Oturum açıldı (\(signedIn.kind.rawValue)).")
    }

    /// Ad girildi; oturum artık ad adımı istemez.
    public func markNameCompleted() {
        guard let session, session.needsName else { return }
        let updated = session.withNameCompleted()
        self.session = updated
        persist(updated)
    }

    /// Çıkış veya hesap silme sonrası: Keychain temizlenir ve yeni misafir oturumu açılır. `endings`'e sinyal vermez.
    public func signOut() async {
        clear()
        log.info("Oturum kapatıldı.")
        await openGuestSession()
    }

    // MARK: - AccessTokenProviding

    /// Açılışı ve süren misafir açılışını (çıkış sonrası) bekler; oturum yoksa `nil`.
    public func accessToken() async -> String? {
        await start()
        if let guestTask {
            await guestTask.value
        }
        return session?.tokens.accessToken
    }

    public func refreshedAccessToken(replacing rejected: String) async throws -> String {
        if let refreshTask {
            return try await refreshTask.value.accessToken
        }
        guard let current = session else { throw SessionError.noSession }
        guard current.tokens.accessToken == rejected else { return current.tokens.accessToken }
        guard current.tokens.refreshExpiresAt > now() else {
            log.notice("Yenileme süresi dolmuş; oturum istek atılmadan bitirildi.")
            await endSession(current.kind)
            throw SessionError.ended
        }
        let task = Task { try await refresh(current) }
        refreshTask = task
        defer { refreshTask = nil }
        return try await task.value.accessToken
    }

    // MARK: - Yenileme ve bitiş

    private func refresh(_ current: StoredSession) async throws -> SessionTokens {
        do {
            let response = try await client.send(AuthRequests.refresh(current.tokens.refreshToken))
            guard session == current else {
                log.notice("Yenileme sürerken oturum değişti; sonuç kullanılmadı.")
                return try currentTokens()
            }
            let updated = current.replacing(tokens: SessionMapper.tokens(from: response.tokens))
            session = updated
            persist(updated)
            log.info("Token çifti yenilendi.")
            return updated.tokens
        } catch APIError.server(let error) where error.code == .invalidRefreshToken {
            guard session == current else { return try currentTokens() }
            log.notice("Yenileme reddedildi (\(APIError.server(error).logSummary)); oturum bitti.")
            await endSession(current.kind)
            throw APIError.server(error)
        } catch let error as APIError {
            log.notice("Token yenilenemedi: \(error.logSummary).")
            throw error
        }
    }

    /// Yenileme sürerken oturum değiştiyse yeni oturumun token'ları; oturum yoksa hata.
    private func currentTokens() throws -> SessionTokens {
        guard let session else { throw SessionError.noSession }
        return session.tokens
    }

    /// Keychain'i temizler, biten oturumun türünü bildirir ve yeni misafir oturumu açar.
    private func endSession(_ kind: StoredSession.Kind) async {
        clear()
        endingsContinuation.yield(kind)
        await openGuestSession()
    }

    private func clear() {
        session = nil
        do {
            try store.clear()
        } catch {
            log.error("Oturum Keychain'den silinemedi.")
        }
    }

    /// Misafir oturumu açar; aynı anda gelen çağrılar aynı denemeyi bekler. Başarısızsa yeniden denemez.
    private func openGuestSession() async {
        if let guestTask {
            await guestTask.value
            return
        }
        let task = Task { await createGuest() }
        guestTask = task
        await task.value
        guestTask = nil
    }

    private func createGuest() async {
        do {
            let created = try SessionMapper.session(from: try await client.send(AuthRequests.guest))
            session = created
            persist(created)
            log.info("Misafir oturumu açıldı.")
        } catch let error as APIError {
            log.notice("Misafir oturumu açılamadı: \(error.logSummary).")
        } catch let error as SessionMapper.MappingError {
            log.error("Misafir oturumu açılamadı: yanıttaki \(error.field) alanı eşlenemedi.")
        } catch {
            log.notice("Misafir oturumu açılamadı.")
        }
    }

    /// Keychain'e yazar. Yazılamazsa oturum bu açılış boyunca bellekte sürer; günlüğe yazılır.
    private func persist(_ session: StoredSession) {
        do {
            try store.save(session)
        } catch {
            log.error("Oturum Keychain'e yazılamadı.")
        }
    }
}

/// Token yenilenemeden biten durumlar; `APIClient` bunları ilk `401` hatasına çevirir.
enum SessionError: Error, Equatable {
    /// Oturum yok (misafir açılamadı).
    case noSession
    /// Yenileme süresi istemcide dolmuştu; oturum bitirildi.
    case ended
}
