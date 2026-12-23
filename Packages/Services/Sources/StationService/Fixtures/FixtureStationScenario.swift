// Debug fixture'ı (K-23): istasyon katmanını kodu değiştirmeden farklı yoğunlukta denemek için. Yalnızca Debug
// derlemesinde var.
#if DEBUG
/// Fixture istasyon backend'inin senaryosu.
///
/// Uygulama başlatma argümanıyla seçilir: `-onsarjStationScenario <değer>`. Argüman
/// `UserDefaults.standard`'a `userDefaultsKey` anahtarıyla düşer.
public enum FixtureStationScenario: String, Sendable {
    /// Elle yazılmış liste: Antalya'da ~60, İstanbul ve Ankara'da birkaçar istasyon, Antalya → Gaziantep yolları.
    case `default`
    /// Kümeleme ve performans sınaması: Antalya çevresinde 1000, doğusunda 1400 istasyon (sabit tohum). Bölgenin
    /// tamamı görünürken eşleşme 1500'ü aşar ve backend kümeleri döner.
    case dense

    /// Başlatma argümanının `UserDefaults` anahtarı.
    public static let userDefaultsKey = "onsarjStationScenario"

    /// - Parameter value: Argümanın değeri; yoksa veya tanınmıyorsa `default`.
    public init(value: String?) {
        self = value.flatMap(Self.init(rawValue:)) ?? .default
    }
}
#endif
