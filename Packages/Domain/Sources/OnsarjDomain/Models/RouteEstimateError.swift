/// Ön rota isteğinin hataları.
public enum RouteEstimateError: Error, Sendable, Equatable {
    /// İstek geçersiz: ikiden az nokta veya aralık dışı koordinat.
    case invalidRequest
    /// Bu noktalar arasında rota bulunamadı.
    case noRoute
    /// Ön rota kaynağı yok (ör. backend bağlanmadan önceki Release derlemesi).
    case unavailable
    /// Yanıt çözülemedi veya eksik alan taşıyor.
    case invalidResponse
    /// Nokta sayısı kaynağın sınırını aşıyor (Mapbox Directions: en çok 25 nokta).
    case tooManyPoints
    /// Bağlantı yok.
    case offline
    /// İstek zaman aşımına uğradı.
    case timedOut
    /// Erişim belirteci yok, geçersiz veya bu istek için yetkisiz (HTTP 401, 403).
    case unauthorized
    /// Kota aşıldı (HTTP 429).
    case rateLimited
}
