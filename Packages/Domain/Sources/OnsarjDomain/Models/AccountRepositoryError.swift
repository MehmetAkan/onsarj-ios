/// Hesap deposunun hataları. Backend'in hata yanıtları bunlara eşlenir.
public enum AccountRepositoryError: Error, Sendable, Equatable {
    /// Oturum yok veya sona ermiş (`401`).
    case notSignedIn
    /// Ad soyad sınırların dışında.
    case invalidName
    /// E-posta adresi geçersiz.
    case invalidEmail
}
