import Foundation
import OnsarjCore
import OnsarjDomain
import Storage

/// Oturumu Keychain'de tek kayıt olarak saklar (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`, `KeychainStore`).
/// Token'lar uygulamada başka hiçbir yere yazılmaz.
public struct KeychainSessionStore: SessionStoring {
    /// Uygulamanın Keychain servis adı.
    public static let appService = "com.onsarj.Onsarj.session"
    private static let account = "session"

    private let keychain: KeychainStore
    private let log = Log(.session)

    /// - Parameter service: Keychain servis adı; testler kendi adını verir.
    public init(service: String = Self.appService) {
        keychain = KeychainStore(service: service)
    }

    public func load() -> StoredSession? {
        do {
            guard let data = try keychain.data(for: Self.account) else { return nil }
            return try JSONDecoder().decode(Record.self, from: data).session
        } catch let error as KeychainError {
            log.error("Oturum Keychain'den okunamadı (OSStatus \(error.status)).")
        } catch {
            log.error("Saklı oturum kaydı çözülemedi.")
        }
        return nil
    }

    public func save(_ session: StoredSession) throws {
        try keychain.set(JSONEncoder().encode(Record(session)), for: Self.account)
    }

    public func clear() throws {
        try keychain.remove(Self.account)
    }

    /// Keychain'deki kayıt biçimi; yalnızca bu depo okur ve yazar.
    private struct Record: Codable {
        let userID: String
        let kind: String
        let accessToken: String
        let accessExpiresAt: Date
        let refreshToken: String
        let refreshExpiresAt: Date
        /// API-1 kayıtlarında yok; yoksa `false`.
        let needsName: Bool?

        init(_ session: StoredSession) {
            userID = session.userID.rawValue
            kind = session.kind.rawValue
            accessToken = session.tokens.accessToken
            accessExpiresAt = session.tokens.accessExpiresAt
            refreshToken = session.tokens.refreshToken
            refreshExpiresAt = session.tokens.refreshExpiresAt
            needsName = session.needsName
        }

        var session: StoredSession? {
            guard let kind = StoredSession.Kind(rawValue: kind) else { return nil }
            return StoredSession(
                userID: UserAccount.ID(userID), kind: kind,
                tokens: SessionTokens(
                    accessToken: accessToken, accessExpiresAt: accessExpiresAt,
                    refreshToken: refreshToken, refreshExpiresAt: refreshExpiresAt),
                needsName: needsName ?? false)
        }
    }
}
