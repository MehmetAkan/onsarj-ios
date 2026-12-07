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
}
