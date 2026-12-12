// Geçici (K-23, K-26): Debug'da plan çizgisinin yollardan geçmesi için. Backend bağlanınca dosya silinir.
//
// Gerçek backend geldiğinde çizgi, mesafe ve süreler backend'den gelir; bu yol yalnızca Debug görselliğidir.
#if DEBUG
import Foundation
import OnsarjDomain

/// Durakları belli bir planı gerçek bacaklarla (tahmini rota kaynağından, Debug'da Mapbox Directions) yeniden
/// hesaplar. Durakların sırası ve şarj hedefleri değişmez; mesafe, süre, varış yüzdeleri ve şarj süreleri
/// bacakların gerçek değerleriyle hesaplanır (hesap `FixtureRoutePlanCalculator`'daki gibi).
enum FixtureRoutePlanReplay {
    /// İki durak arasındaki bacak; anahtar olarak kullanılır.
    struct Leg: Hashable, Sendable {
        let from: GeoCoordinate
        let to: GeoCoordinate
    }

    /// Aynı noktada kalan bacak (ör. kalkış noktası ara durakla aynı).
    private static let standstill = RouteEstimate(geometry: [], distanceKm: 0, durationMinutes: 0)

    /// Planın bacakları, sırayla.
    static func legs(of stops: [FixtureRoutePlanCalculator.Stop]) -> [Leg] {
        zip(stops, stops.dropFirst()).map { Leg(from: $0.coordinate, to: $1.coordinate) }
    }

    /// Duraklar gerçek bacaklarla. Bacaklardan biri eksikse veya bir durağa batarya bitmeden varılamıyorsa `nil`
    /// (çağıran fixture çizgisine düşer).
    static func replay(
        _ stops: [FixtureRoutePlanCalculator.Stop],
        legs estimates: [Leg: RouteEstimate],
        vehicle: FixtureRoutePlanCalculator.Vehicle,
        kwhPerKm: Double,
        minimumMinutes: [String: Int]
    ) -> [FixtureRoutePlanCalculator.Stop]? {
        guard let origin = stops.first, let startPercent = origin.departurePercent else { return nil }
        var soc = vehicle.usableKwh * Double(startPercent) / 100
        var km = 0.0
        var minute = 0.0
        var result = [origin]
        for (leg, stop) in zip(legs(of: stops), stops.dropFirst()) {
            let estimate = leg.from == leg.to ? Self.standstill : estimates[leg]
            guard let estimate else { return nil }
            km += estimate.distanceKm
            minute += estimate.durationMinutes
            soc -= estimate.distanceKm * kwhPerKm
            guard soc >= 0 else { return nil }
            let arrival = (minute: minute, soc: soc)
            let kind = recharge(stop, soc: &soc, minute: &minute, vehicle: vehicle, minimumMinutes: minimumMinutes)
            let isDestination = stop.departureMinute == nil
            result.append(
                FixtureRoutePlanCalculator.Stop(
                    kind: kind, km: km, coordinate: stop.coordinate, arrivalMinute: arrival.minute,
                    departureMinute: isDestination ? nil : minute,
                    arrivalPercent: FixtureRoutePlanCalculator.percent(arrival.soc, of: vehicle),
                    departurePercent: isDestination ? nil : FixtureRoutePlanCalculator.percent(soc, of: vehicle)))
        }
        return result
    }

    /// Şarj durağında planın ayrılış yüzdesine kadar şarj edilir; süre gerçek varış yüzdesinden hesaplanır ve
    /// istasyonun en az mola süresinden kısa olmaz.
    private static func recharge(
        _ stop: FixtureRoutePlanCalculator.Stop,
        soc: inout Double,
        minute: inout Double,
        vehicle: FixtureRoutePlanCalculator.Vehicle,
        minimumMinutes: [String: Int]
    ) -> FixtureRoutePlanCalculator.Stop.Kind {
        guard case .charge(let record, _) = stop.kind, let target = stop.departurePercent else { return stop.kind }
        let goal = min(max(soc, vehicle.usableKwh * Double(target) / 100), vehicle.usableKwh)
        let charging = Int(
            FixtureRoutePlanCalculator.chargingMinutes(
                from: soc, to: goal, powerKw: record.chargerPowerKw, vehicle: vehicle
            )
            .rounded(.up))
        let minutes = max(charging, minimumMinutes[record.station.id ?? ""] ?? 0)
        soc = goal
        minute += Double(minutes)
        return .charge(record, minutes: minutes)
    }

    /// Bacakların çizgileri art arda; birleşim noktaları tekrarlanmaz.
    static func geometry(
        of stops: [FixtureRoutePlanCalculator.Stop], legs estimates: [Leg: RouteEstimate]
    )
        -> [GeoCoordinate]
    {
        legs(of: stops)
            .reduce(into: [GeoCoordinate]()) { line, leg in
                let points = estimates[leg]?.geometry ?? []
                line += line.last == points.first ? points.dropFirst() : points[...]
            }
    }
}
#endif
