// Geçici veri (K-23, K-26): backend hazır olana kadar yolculuk fixture'ı planları bu özetle okur; backend bağlanınca
// dosya silinir.
#if DEBUG
/// Fixture plan sunucusundaki bir planın yolculuk için gereken hali: uygulanabilirliği ve liste satırındaki özeti.
/// Uygulama katmanı bunu yolculuk fixture'ına (`FixtureJourneyBackend`) verir; iki servis birbirini import etmez.
public struct FixturePlanJourneySummary: Sendable {
    public let isFeasible: Bool
    public let originName: String?
    public let destinationName: String?
    public let distanceM: Double?
    public let totalDurationS: Double?
    public let chargeStopCount: Int?
}
#endif
