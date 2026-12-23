// Geçici veri (K-23, K-26): backend hazır olana kadar yolculuğun tahmini bu hesapla üretilir; backend bağlanınca
// dosya silinir.
#if DEBUG
import Foundation
import OnsarjDomain

/// Fixture plan sunucusundaki bir planın, verilen konuma göre kalan kısmının tahmini (`JourneyForecast`'in fixture
/// karşılığı). Uygulama katmanı bunu yolculuk fixture'ına (`FixtureJourneyBackend`) verir; iki servis birbirini
/// import etmez.
///
/// Hesap (fixture yaklaşımı): konum planın çizgisinden 30 km'den uzaksa tahmin yoktur. Bulunulan bacak, sıradaki
/// noktaya uzaklığı bacağın uzunluğunu aşmayan ilk bacaktır; bacakta gidilen oran düz çizgi uzaklığıyla bulunur.
/// Planın saatleri, konumun plandaki zamanı ile şimdi arasındaki fark kadar kaydırılır; batarya bacakta doğrusal iner.
public struct FixturePlanForecast: Sendable {
    public let currentSocFraction: Double
    public let remainingDistanceM: Double
    public let remainingDurationS: Double
    /// Kalan şarj durakları ve en sonda hedef.
    public let points: [Point]

    public struct Point: Sendable {
        public let stationID: String?
        public let waypointIndex: Int
        public let arrivalSocFraction: Double
        public let eta: Date
    }

    static func make(from response: Data, planID: String, at position: GeoCoordinate, now: Date) -> Self? {
        guard let plan = try? JSONDecoder().decode(PlanDTO.self, from: response),
            let result = plan.id == planID ? plan.result : plan.alternatives?.first(where: { $0.planID == planID }),
            FixtureReplanBattery.estimate(in: response, planID: planID, at: position) != nil
        else { return nil }
        let waypoints = result.waypoints ?? []
        let legs = result.legs ?? []
        guard let next = nextIndex(waypoints, position), let leg = legs.first(where: { $0.toIndex == next }),
            let target = coordinate(waypoints[next]), let start = coordinate(waypoints[next - 1]),
            let nextETA = waypoints[next].eta.flatMap(PlanTime.date(from:))
        else { return nil }
        let legKm = max(GeoDistance.kilometers(from: start, to: target), 0.001)
        let remaining = min(1, GeoDistance.kilometers(from: position, to: target) / legKm)
        let shift = now.timeIntervalSince(nextETA.addingTimeInterval(-(leg.durationS ?? 0) * remaining))
        let points = remainingPoints(waypoints, legs: legs, from: next, shift: shift)
        guard let destination = points.last, let startSoc = leg.startSocFraction, let endSoc = leg.endSocFraction
        else { return nil }
        let laterM = legs.filter { ($0.fromIndex ?? 0) >= next }.compactMap(\.distanceM).reduce(0, +)
        return FixturePlanForecast(
            currentSocFraction: startSoc + (endSoc - startSoc) * (1 - remaining),
            remainingDistanceM: (leg.distanceM ?? 0) * remaining + laterM,
            remainingDurationS: max(0, destination.eta.timeIntervalSince(now)), points: points)
    }

    /// `from` ve sonrasındaki şarj durakları ve hedef; saatleri `shift` kadar kaydırılmış.
    private static func remainingPoints(
        _ waypoints: [RoutePointDTO], legs: [PlanLegDTO], from next: Int, shift: TimeInterval
    ) -> [Point] {
        waypoints.indices.dropFirst(next)
            .compactMap { index -> Point? in
                let point = waypoints[index]
                guard point.kind == RoutePointDTO.chargeStop || point.kind == RoutePointDTO.destination,
                    let eta = point.eta.flatMap(PlanTime.date(from:)),
                    let soc = legs.first(where: { $0.toIndex == index })?.endSocFraction
                else { return nil }
                return Point(
                    stationID: point.stationID, waypointIndex: index, arrivalSocFraction: soc,
                    eta: eta.addingTimeInterval(shift))
            }
    }

    /// Sıradaki noktanın yeri: konumun sıradaki noktaya uzaklığı bacağın uzunluğunu aşmayan ilk bacağın sonu.
    private static func nextIndex(_ waypoints: [RoutePointDTO], _ position: GeoCoordinate) -> Int? {
        let coordinates = waypoints.map(coordinate(_:))
        for index in coordinates.indices.dropFirst() {
            guard let from = coordinates[index - 1], let to = coordinates[index] else { continue }
            let legKm = GeoDistance.kilometers(from: from, to: to)
            if GeoDistance.kilometers(from: position, to: to) <= legKm + 1 { return index }
        }
        return nil
    }

    private static func coordinate(_ point: RoutePointDTO) -> GeoCoordinate? {
        guard let longitude = point.longitude, let latitude = point.latitude else { return nil }
        return GeoCoordinate(latitude: latitude, longitude: longitude)
    }
}
#endif
