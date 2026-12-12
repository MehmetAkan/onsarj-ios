import OnsarjDomain

/// Oturumun plan ve hesap için anlamı (K-30).
public enum AccountAccess: Sendable, Equatable {
    /// Misafir ya da oturum yok: plan için kayıt/giriş gerekir.
    case guest
    /// Kayıtlı ama adı girilmedi: önce ad adımı.
    case needsName
    /// Kayıtlı ve adlı.
    case registered

    public init(state: SessionState, needsName: Bool) {
        switch state {
        case .registered: self = needsName ? .needsName : .registered
        case .guest, .none: self = .guest
        }
    }
}
