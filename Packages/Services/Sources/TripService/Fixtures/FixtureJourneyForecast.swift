// Geçici veri (K-23, K-26): backend hazır olana kadar yolculuğun tahmini fixture'dan gelir; backend bağlanınca dosya
// silinir.
#if DEBUG
import Foundation

/// Yolculuk fixture'ının tahmini (`JourneyForecast` şemasının girdisi): uygulama katmanı plan sunucusunun hesabını
/// (`FixturePlanForecast`) buna çevirir; iki servis birbirini import etmez.
public struct FixtureJourneyForecast: Sendable {
    let currentSocFraction: Double
    let remainingDistanceM: Double
    let remainingDurationS: Double
    /// Kalan şarj durakları ve en sonda hedef.
    let points: [Point]

    public struct Point: Sendable {
        let stationID: String?
        let waypointIndex: Int
        let arrivalSocFraction: Double
        let eta: Date

        public init(stationID: String?, waypointIndex: Int, arrivalSocFraction: Double, eta: Date) {
            self.stationID = stationID
            self.waypointIndex = waypointIndex
            self.arrivalSocFraction = arrivalSocFraction
            self.eta = eta
        }
    }

    public init(currentSocFraction: Double, remainingDistanceM: Double, remainingDurationS: Double, points: [Point]) {
        self.currentSocFraction = currentSocFraction
        self.remainingDistanceM = remainingDistanceM
        self.remainingDurationS = remainingDurationS
        self.points = points
    }

    /// Yanıt biçimi. Ölçülmüş batarya (son konumun `soc_fraction`'ı) varsa güncel batarya odur ve kalan noktalar
    /// aradaki fark kadar kaydırılır. Rezerv sınırı fixture'da %10'dur.
    func dto(planID: String, checkpoint: CheckpointDTO) -> JourneyForecastDTO? {
        guard let sequence = checkpoint.sequence else { return nil }
        let measured = checkpoint.socFraction
        let delta = measured.map { $0 - currentSocFraction } ?? 0
        let mapped = points.map { point in
            let soc = min(1, max(0, point.arrivalSocFraction + delta))
            return ForecastPointDTO(
                stationID: point.stationID, waypointIndex: point.waypointIndex, arrivalSocFraction: soc,
                eta: point.eta, belowReserve: soc < Self.reserveFraction)
        }
        guard let destination = mapped.last else { return nil }
        return JourneyForecastDTO(
            planID: planID, sequence: sequence, onRoute: true,
            socSource: measured == nil ? "estimated" : JourneyForecastDTO.measured,
            currentSocFraction: measured ?? currentSocFraction, remainingDistanceM: remainingDistanceM,
            remainingDurationS: remainingDurationS, chargeStops: Array(mapped.dropLast()), destination: destination)
    }

    static let reserveFraction = 0.1
}
#endif
