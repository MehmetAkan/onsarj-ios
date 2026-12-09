/// Plan isteğinin hataları.
public enum RoutePlanError: Error, Sendable, Equatable {
    /// Aracın menzili hiçbir şarj durağıyla hedefe yetmiyor (ör. başlangıç yüzdesi ilk istasyona yetmiyor).
    case unreachable
    /// Noktalar arasında karayolu rotası yok.
    case noRoute
    /// Plan kaynağı yok veya yanıt kullanılamıyor (bağlantı, sunucu, Release'de backend bağlanmadan önce).
    case unavailable
}
