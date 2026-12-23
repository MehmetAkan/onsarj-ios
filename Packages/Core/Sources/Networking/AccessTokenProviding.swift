/// `APIClient`'e access token veren ve reddedilen token'ı yenileyen kaynak (uygulamada oturum yöneticisi,
/// `AuthService`). Ağ katmanı oturumun nasıl saklandığını ve yenilendiğini bilmez.
public protocol AccessTokenProviding: Sendable {
    /// Geçerli access token; oturum yoksa `nil` (istek kimliksiz gider).
    func accessToken() async -> String?

    /// `rejected` token sunucuda `401 invalid_token` aldı; yenisini döner. Eşzamanlı çağrılar **tek** yenilemeyi
    /// bekler; token bu arada zaten yenilendiyse yeni token hemen döner. Yenilenemezse (oturum bitti, bağlantı yok)
    /// fırlatır.
    func refreshedAccessToken(replacing rejected: String) async throws -> String
}
