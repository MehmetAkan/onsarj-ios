/// Yer aramasının hataları. Ekran ham ağ hatasını görmez (CLAUDE.md 6.3).
public enum PlaceSearchError: Error, Sendable, Hashable {
    /// Bağlantı yok.
    case offline
    /// Sağlayıcı zamanında yanıt vermedi.
    case timedOut
    /// Erişim belirteci eksik, geçersiz veya yetkisiz (401, 403).
    case unauthorized
    /// İstek sınırı aşıldı (429).
    case rateLimited
    /// İstek geçersiz (400).
    case invalidRequest
    /// Seçilen yer artık bulunamıyor (404 veya boş yanıt).
    case notFound
    /// Sağlayıcıda hata (5xx ve diğerleri).
    case unavailable
    /// Yanıt çözülemedi.
    case invalidResponse
}
