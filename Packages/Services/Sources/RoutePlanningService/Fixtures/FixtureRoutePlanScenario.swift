// Geçici (K-23): plan sonucunun hata ve yükleniyor hallerini kodu değiştirmeden denemek için.
// Yalnızca Debug derlemesinde var.
#if DEBUG
import Foundation

/// Fixture plan sunucusunun (`FixtureRoutePlanServer`) senaryosu.
///
/// Uygulama başlatma argümanıyla seçilir: `-onsarjRouteScenario <değer>`. Argüman `UserDefaults.standard`'a
/// `userDefaultsKey` anahtarıyla düşer.
public enum FixtureRoutePlanScenario: String, Sendable {
    /// Plan hesaplanır (`FixtureRoutePlanCalculator`).
    case `default`
    /// Her istek `RoutePlanError.unreachable` döner: araç hiçbir şarjla hedefe ulaşamıyor.
    case unreachable
    /// Plan hesaplanır ama aşama olayları `slowStageInterval` aralıklarla gelir ve alternatifler `slowResponseDelay`
    /// kadar gecikir: yükleniyor hali ve adım adım ilerleme görülebilsin.
    case slow
    /// Plan hesaplanır ama kalkış, istekteki günün `eveningDepartureHour` saatine alınır: uzun plan gece yarısını
    /// geçer ve durak listesinde "Gün 2" ayracı testin koştuğu saatten bağımsız görünür.
    case evening
    /// Hesap sunucuda başarısız olur (`failed`, yeniden denenebilir).
    case failed
    /// Plan isteği sınıra takılır (`429 rate_limited`, `Retry-After: 30`).
    case rateLimited
    /// Noktalar arasında karayolu yok: plan `no_feasible_plan_found` ve `no_road_route` uyarısıyla biter; neden
    /// `too_far_from_road`, sorunlu nokta hedef.
    case noRoute
    /// Bağlantı yok: plan isteği `URLError.notConnectedToInternet` ile başarısız olur.
    case offline
    /// Plan hesaplanır; önerilen planda yavaş şarj cihazı uyarısı (`slow_chargers_used`) ve gösterilmeyen hava
    /// durumu uyarısı (`weather_not_modeled`) vardır.
    case warnings

    /// `slow` senaryosunda alternatif yanıtının gecikmesi.
    static let slowResponseDelay: Duration = .seconds(4)
    /// `slow` senaryosunda aşama olayları arasındaki süre.
    static let slowStageInterval: Duration = .milliseconds(1500)
    /// `evening` senaryosunda kalkış saati (yerel).
    static let eveningDepartureHour = 18

    /// `evening` senaryosunda kalkış: `date`'in günündeki `eveningDepartureHour`, `timeZone` saatiyle.
    static func eveningDeparture(on date: Date, timeZone: TimeZone) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(bySettingHour: eveningDepartureHour, minute: 0, second: 0, of: date)
    }

    /// Başlatma argümanının `UserDefaults` anahtarı.
    public static let userDefaultsKey = "onsarjRouteScenario"

    /// - Parameter value: Argümanın değeri; yoksa veya tanınmıyorsa `default`.
    public init(value: String?) {
        self = value.flatMap(Self.init(rawValue:)) ?? .default
    }
}
#endif
