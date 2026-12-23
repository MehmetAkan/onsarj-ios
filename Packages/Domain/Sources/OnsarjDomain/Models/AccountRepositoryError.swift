/// Hesap deposunun hataları. Backend'in hata yanıtları bunlara eşlenir.
public enum AccountRepositoryError: Error, Sendable, Equatable {
    /// Oturum yok veya sona ermiş (`401`).
    case notSignedIn
    /// Ad soyad sınırların dışında.
    case invalidName
    /// E-posta adresi geçersiz.
    case invalidEmail
    /// Hesapta e-posta alanı yok (`AccountRepository.supportsEmail` `false`).
    case emailUnsupported
    /// İşlem kayıtlı hesap ister; misafir oturumu yetmez (`403 registration_required`).
    case registrationRequired
}
