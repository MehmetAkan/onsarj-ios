import Foundation
import OnsarjDomain

/// Oturumun plan ve hesap için anlamı (K-30).
public enum AccountAccess: Sendable, Equatable {
    /// Misafir ya da oturum yok: plan için kayıt/giriş gerekir.
    case guest
    /// Kayıtlı ama adı girilmedi: önce ad adımı.
    case needsName
    /// Kayıtlı ve adlı.
    case registered

    /// Keychain'deki oturumdan, ağ beklenmeden: yenileme süresi geçmiş kayıtlı oturum açılışta biter (misafir).
    public init(restored: StoredSession?, now: Date) {
        guard let restored, restored.kind == .registered, restored.tokens.refreshExpiresAt > now else {
            self = .guest
            return
        }
        self = restored.needsName ? .needsName : .registered
    }

    public init(state: SessionState, needsName: Bool) {
        switch state {
        case .registered: self = needsName ? .needsName : .registered
        case .guest, .none: self = .guest
        }
    }
}
