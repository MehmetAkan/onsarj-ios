/// Plan isteğinin hataları.
public enum RoutePlanError: Error, Sendable, Equatable {
    /// Aracın menzili hiçbir şarj durağıyla hedefe yetmiyor (ör. başlangıç yüzdesi ilk istasyona yetmiyor).
    case unreachable
    /// Noktalar arasında karayolu rotası yok; ayrıntısı (neden, sorunlu nokta) biliniyorsa `NoRoadRoute`'ta.
    case noRoute(NoRoadRoute)
    /// Plan kaynağı yok veya yanıt kullanılamıyor (beklenmeyen yanıt, geçersiz istek).
    case unavailable
    /// Hesap bitmedi (sunucuda süre doldu, iç hata, yol hizmeti yok ya da planlayıcı dolu). `retryable` doğruysa
    /// aynı istek yeniden denenebilir.
    case failed(retryable: Bool)
    /// İstek sınırı aşıldı; `retryAfter` (biliniyorsa) sonra yeniden denenebilir.
    case rateLimited(retryAfter: Duration?)
    /// Plan sunucuda artık yok (süresi doldu); plan yeniden istenmelidir.
    case expired
    /// Bağlantı yok ya da istek zaman aşımına uğradı.
    case offline
    /// Yolda yeniden planda batarya verilmedi ve sunucu tahmin edemedi (`422`, `soc_fraction`); batarya sürücüye
    /// sorulup istek yinelenir.
    case batteryRequired
}
