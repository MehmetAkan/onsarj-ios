// Geçici veri (K-23, K-26): backend hazır olana kadar plan uç noktaları bu sunucudan gelir; backend bağlanınca dosya
// silinir.
#if DEBUG
import Foundation
import OnsarjDomain

/// `/replans`'ta `soc_fraction` verilmediğinde sunucunun batarya tahmini, fixture yaklaşımıyla: sürücü etkin planın
/// rotasından `maximumOffRouteKm`'den uzaksa tahmin yapılmaz (backend `422`, alan `soc_fraction`). Değilse en yakın
/// plan noktasının (başlangıç, ara nokta, şarj durağı) çıkış bataryası, hedefte varış bataryası kullanılır.
enum FixtureReplanBattery {
    /// Sözleşmedeki sınır: rotadan bundan uzaksa sunucu tahmin edemez.
    static let maximumOffRouteKm = 30.0

    /// - Parameters:
    ///   - response: Etkin planı içeren bitmiş plan (`Plan`).
    ///   - planID: Etkin planın kimliği (önerilen ya da alternatif).
    ///   - position: Sürücünün konumu.
    /// - Returns: 0…1 arası tahmin; tahmin yapılamıyorsa `nil`.
    static func estimate(in response: Data, planID: String, at position: GeoCoordinate) -> Double? {
        guard let plan = try? JSONDecoder().decode(PlanDTO.self, from: response),
            let result = plan.id == planID ? plan.result : plan.alternatives?.first(where: { $0.planID == planID }),
            isOnRoute(position, result: result)
        else { return nil }
        let points = (result.waypoints ?? []).enumerated()
            .compactMap { index, point in
                coordinate(point.longitude, point.latitude).map { (index: index, coordinate: $0) }
            }
        guard
            let nearest = points.min(by: {
                GeoDistance.kilometers(from: $0.coordinate, to: position)
                    < GeoDistance.kilometers(from: $1.coordinate, to: position)
            })
        else { return nil }
        let legs = result.legs ?? []
        return legs.first(where: { $0.fromIndex == nearest.index })?.startSocFraction
            ?? legs.first(where: { $0.toIndex == nearest.index })?.endSocFraction
    }

    /// Rotanın çizgisindeki (yoksa noktalarındaki) en yakın köşe sınırın içinde mi.
    private static func isOnRoute(_ position: GeoCoordinate, result: PlanResultDTO) -> Bool {
        let line = (result.geometry?.coordinates ?? [])
            .compactMap { pair in
                pair.count >= 2 ? coordinate(pair[0], pair[1]) : nil
            }
        let points = line.isEmpty ? (result.waypoints ?? []).compactMap { coordinate($0.longitude, $0.latitude) } : line
        return points.contains { GeoDistance.kilometers(from: $0, to: position) <= maximumOffRouteKm }
    }

    private static func coordinate(_ longitude: Double?, _ latitude: Double?) -> GeoCoordinate? {
        guard let longitude, let latitude else { return nil }
        return GeoCoordinate(latitude: latitude, longitude: longitude)
    }
}
#endif
