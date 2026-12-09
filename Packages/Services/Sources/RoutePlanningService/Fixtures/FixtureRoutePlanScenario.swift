// Geçici (K-23): plan sonucunun hata ve yükleniyor hallerini kodu değiştirmeden denemek için.
// Yalnızca Debug derlemesinde var.
#if DEBUG
/// Fixture plan kaynağının senaryosu.
///
/// Uygulama başlatma argümanıyla seçilir: `-onsarjRouteScenario <değer>`. Argüman `UserDefaults.standard`'a
/// `userDefaultsKey` anahtarıyla düşer.
public enum FixtureRoutePlanScenario: String, Sendable {
    /// Plan hesaplanır (`FixtureRoutePlanCalculator`).
    case `default`
    /// Her istek `RoutePlanError.unreachable` döner: araç hiçbir şarjla hedefe ulaşamıyor.
    case unreachable
    /// Plan hesaplanır ama yanıt `slowResponseDelay` kadar gecikir: yükleniyor hali görülebilsin.
    case slow

    /// `slow` senaryosunda yanıtın gecikmesi.
    static let slowResponseDelay: Duration = .seconds(4)

    /// Başlatma argümanının `UserDefaults` anahtarı.
    public static let userDefaultsKey = "onsarjRouteScenario"

    /// - Parameter value: Argümanın değeri; yoksa veya tanınmıyorsa `default`.
    public init(value: String?) {
        self = value.flatMap(Self.init(rawValue:)) ?? .default
    }
}
#endif
