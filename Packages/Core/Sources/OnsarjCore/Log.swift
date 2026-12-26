import os

/// Uygulamanın cihazdaki yerel günlüğü: `os.Logger` sarmalayıcısı (CLAUDE.md 6.1). Çökme ve analitik değildir; onlar
/// `Telemetry` modülündedir (K-19).
///
/// **Gizlilik kuralı:** Token, istek/yanıt gövdesi, telefon numarası ve konum asla günlüğe yazılmaz. Ağ isteğinde
/// yalnızca yöntem, yol (sorgu parametreleri olmadan), durum kodu, süre ve `X-Request-ID` yazılır. Metinler günlükte
/// açık (`public`) görünür; bu yüzden çağıran yalnızca bu kurala uyan metin verir.
///
/// Günlük, simülatörde ve cihazda Console uygulamasıyla ya da
/// `log show --info --predicate 'subsystem == "com.onsarj.Onsarj"'` ile okunur.
public struct Log: Sendable {
    /// Günlüğün alanı; Console'da süzgeç olarak kullanılır.
    public enum Category: String, Sendable {
        case network
        case session
        case configuration
        case vehicles
        case stations
        case routePreferences
        case places
        case routePlanning
        case journeys
        case navigation
        case permissions
    }

    /// Uygulamanın paket kimliği; tüm kategoriler aynı alt sistemdedir.
    public static let subsystem = "com.onsarj.Onsarj"

    private let logger: Logger

    public init(_ category: Category) {
        logger = Logger(subsystem: Self.subsystem, category: category.rawValue)
    }

    /// Olağan olay (ör. tamamlanan istek).
    public func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
    }

    /// Beklenen ama dikkat isteyen durum (ör. alınamayan yapılandırma, düşen oturum).
    public func notice(_ message: String) {
        logger.notice("\(message, privacy: .public)")
    }

    /// Beklenmeyen hata (ör. Keychain'e yazılamadı).
    public func error(_ message: String) {
        logger.error("\(message, privacy: .public)")
    }
}
