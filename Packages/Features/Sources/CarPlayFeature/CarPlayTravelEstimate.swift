import CarPlay
import Foundation

/// Araca gönderilen kalan mesafe ve süre, aracın gösterdiği hassasiyete yuvarlanmış halde. Apple tahminlerin yalnızca
/// görünen değer değiştiğinde güncellenmesini ister (CarPlay Developer Guide, navigasyon); iki tahmin eşitse araca
/// yeniden gönderilmez.
///
/// Süre yukarı yuvarlanmış dakikadır (telefondaki kalan süre gibi); manevra tahmininde süre bilinmez (`nil`) ve
/// araca sıfır gider: araç manevra kartında yalnızca mesafeyi gösterir. Mesafe telefonun yakın mesafe biçimiyle aynı
/// basamaklara oturur (`TravelFormat.nearbyDistance`): 1 km'nin altında 10 m, 10 km'nin altında 100 m, üstünde 1 km.
struct CarPlayTravelEstimate: Equatable {
    private static let meterStep: Double = 10
    private static let tenthKilometerStep: Double = 100
    private static let kilometerStep: Double = 1_000
    private static let oneKilometer: Double = 1_000
    private static let tenKilometers: Double = 10_000

    /// Yuvarlanmış mesafe, metre.
    let meters: Double
    /// Yukarı yuvarlanmış süre, dakika; bilinmiyorsa `nil`.
    let minutes: Int?

    init(meters: Double, seconds: TimeInterval?) {
        self.meters = Self.rounded(meters: max(0, meters))
        minutes = seconds.map { max(0, Int(($0 / 60).rounded(.up))) }
    }

    var travelEstimates: CPTravelEstimates {
        let distance =
            meters < Self.oneKilometer
            ? Measurement(value: meters, unit: UnitLength.meters)
            : Measurement(value: meters / Self.oneKilometer, unit: UnitLength.kilometers)
        return CPTravelEstimates(distanceRemaining: distance, timeRemaining: TimeInterval((minutes ?? 0) * 60))
    }

    private static func rounded(meters: Double) -> Double {
        let step =
            switch meters {
            case ..<oneKilometer: meterStep
            case ..<tenKilometers: tenthKilometerStep
            default: kilometerStep
            }
        return (meters / step).rounded() * step
    }
}
