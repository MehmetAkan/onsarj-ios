import Foundation

/// Cihazda saklanan oturum: kullanıcı ve token çifti. Yalnızca güvenli depoda (Keychain) saklanır (CLAUDE.md 7);
/// `UserDefaults`'a ya da günlüğe yazılmaz.
public struct StoredSession: Sendable, Equatable {
    /// Hesap türü.
    public enum Kind: String, Sendable, Equatable {
        case guest
        case registered
    }

    public let userID: UserAccount.ID
    public let kind: Kind
    public let tokens: SessionTokens
    /// Kayıtlı hesabın adı henüz girilmedi (yeni hesap ya da ad adımı yarıda kaldı). Uygulama ad girilmeden haritaya
    /// ve plana geçmez (K-30).
    public let needsName: Bool

    public init(userID: UserAccount.ID, kind: Kind, tokens: SessionTokens, needsName: Bool = false) {
        self.userID = userID
        self.kind = kind
        self.tokens = tokens
        self.needsName = needsName
    }

    /// Aynı kullanıcı, yeni token çifti (yenilemeden sonra).
    public func replacing(tokens: SessionTokens) -> StoredSession {
        StoredSession(userID: userID, kind: kind, tokens: tokens, needsName: needsName)
    }

    /// Aynı oturum, ad girildi.
    public func withNameCompleted() -> StoredSession {
        StoredSession(userID: userID, kind: kind, tokens: tokens, needsName: false)
    }

    public var state: SessionState {
        switch kind {
        case .guest: .guest(userID)
        case .registered: .registered(userID)
        }
    }
}

/// Access ve refresh token çifti; sunucu her yenilemede ikisini birlikte değiştirir ve eski çift geçersiz olur.
public struct SessionTokens: Sendable, Equatable {
    public let accessToken: String
    public let accessExpiresAt: Date
    public let refreshToken: String
    public let refreshExpiresAt: Date

    public init(accessToken: String, accessExpiresAt: Date, refreshToken: String, refreshExpiresAt: Date) {
        self.accessToken = accessToken
        self.accessExpiresAt = accessExpiresAt
        self.refreshToken = refreshToken
        self.refreshExpiresAt = refreshExpiresAt
    }
}
