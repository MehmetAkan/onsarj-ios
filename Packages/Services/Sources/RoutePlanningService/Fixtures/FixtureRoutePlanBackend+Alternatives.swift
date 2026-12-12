// Geçici (K-23, K-26): bir şarj durağının alternatifleri. Backend bağlanınca dosya silinir.
//
// Hesap ÖRNEKTİR; yalnızca ekranın tasarımı ve demo içindir.
#if DEBUG
import Foundation
import OnsarjDomain

/// `GET /routes/plans/{planId}/stops/{stopIndex}/alternatives` uç noktasının bellekteki karşılığı.
///
/// Gerçek backend planı kimliğiyle saklar; fixture saklamaz, planı isteğinden ve şarj duraklarından yeniden bulur.
///
/// **Hesap** (`Docs/Backend/routes.md` → Durak alternatifleri):
/// - **Adaylar:** rotanın yakın istasyonları (hazır rotada çizgiye en çok 30 km uzaktaki fixture istasyonları,
///   üretilen rotada rotanın adayları); önceki şarj durağı (yoksa kalkış) ile sonraki şarj durağı (yoksa hedef)
///   arasında olanlar. Plandaki şarj istasyonları, kaçınılanlar ve boş soketi olmayanlar elenir.
/// - **Ulaşılabilirlik:** her aday, durak onunla değiştirilerek aynı seçenekle yeniden planlanır; plan çıkmıyorsa
///   (batarya yetmiyor) aday dönmez.
/// - **Sapma** = 2 dk (yoldan çıkış ve dönüş) + çizgiden uzaklığın gidiş-dönüşü 50 km/sa ile.
/// - **Süre farkı** = (yeni planın süresi + adayın sapması) − (mevcut planın süresi + durağın sapması).
/// - **Konum ipucu:** adayın rotadaki yeri duraktan 2 km'den çok önce `earlier`, sonra `later`, arada `same`.
/// - **Yön:** `roadSide(of:)` (sabit tohum). Sıra en küçük süre farkından; en çok 8.
extension FixtureRoutePlanBackend {
    static let alternativeLimit = 8
    private static let exitMinutes = 2
    private static let detourSpeedKmh: Double = 50
    private static let positionToleranceKm: Double = 2

    /// - Parameters:
    ///   - body: Planı üreten istek (`RoutePlanRequestDTO`).
    ///   - planStationIDs: Planın şarj duraklarının istasyonları, sırayla (backend'in plan kaydının yerine).
    ///   - stationID: Alternatifleri istenen durağın istasyonu.
    static func alternatives(
        for body: Data, planStationIDs: [String], stationID: String, vehicles: [Vehicle]
    ) throws -> Data {
        let request = try validated(body, vehicles: vehicles)
        let (candidates, _) = try candidates(for: request, scenario: .default)
        guard let current = candidates.first(where: { $0.chargeStationIDs == planStationIDs }),
            let base = try routes(for: request.coordinates).first(where: { $0.id == current.routeID }),
            let stop = current.stops.first(where: { chargeStationID(of: $0) == stationID }),
            let stopCharger = base.nearby.first(where: { $0.id == stationID })
                ?? base.chargers.first(where: { $0.id == stationID })
        else { throw RoutePlanError.unavailable }
        let window = window(around: stop, in: current.stops)
        let pool = base.constrained(by: request.constraints).nearby
            .filter {
                $0.km > window.lowerBound && $0.km < window.upperBound && !planStationIDs.contains($0.id)
                    && $0.record.availableCount != 0
            }
        let alternatives = pool.compactMap { charger in
            alternative(charger, replacing: stopCharger, in: base, current: current, request: request)
        }
        let sorted = alternatives.sorted { first, second in
            let lhs: (Int, Int) = (first.tripDeltaMinutes ?? 0, first.detourMinutes ?? 0)
            let rhs: (Int, Int) = (second.tripDeltaMinutes ?? 0, second.detourMinutes ?? 0)
            return lhs < rhs
        }
        return try JSONEncoder()
            .encode(
                StopAlternativesResponseDTO(alternatives: Array(sorted.prefix(alternativeLimit))))
    }

    /// Durağın değiştirilebileceği aralık (km): önceki şarj durağından (yoksa kalkıştan) sonraki şarj durağına
    /// (yoksa hedefe) kadar.
    private static func window(
        around stop: FixtureRoutePlanCalculator.Stop, in stops: [FixtureRoutePlanCalculator.Stop]
    ) -> ClosedRange<Double> {
        let charges = stops.filter { chargeStationID(of: $0) != nil }.map(\.km)
        let lower = charges.last(where: { $0 < stop.km }) ?? 0
        let upper = charges.first(where: { $0 > stop.km }) ?? stops.last?.km ?? stop.km
        return lower...upper
    }

    private static func alternative(
        _ charger: FixtureRoutePlanCalculator.Route.Charger,
        replacing stop: FixtureRoutePlanCalculator.Route.Charger,
        in base: FixtureRoutePlanCalculator.Route,
        current: Candidate,
        request: ValidRequest
    ) -> StopAlternativeDTO? {
        let constraints = request.constraints.replacing(stop.id, with: charger.id)
        let calculator = FixtureRoutePlanCalculator(
            route: base.constrained(by: constraints), vehicle: request.vehicle, startPercent: request.startPercent,
            option: current.option, rules: constraints.rules)
        guard let stops = try? calculator.stops(),
            let arrival = stops.first(where: { chargeStationID(of: $0) == charger.id })?.arrivalPercent
        else { return nil }
        let replanned = Candidate(
            routeID: base.id, option: current.option, stops: stops, energyKwh: calculator.energyKwh,
            kwhPerKm: calculator.kwhPerKm)
        let detour = detourMinutes(charger.offsetKm)
        let delta = replanned.totalMinutes + detour - current.totalMinutes - detourMinutes(stop.offsetKm)
        let position =
            if charger.km < stop.km - positionToleranceKm {
                StopAlternativeDTO.earlier
            } else if charger.km > stop.km + positionToleranceKm {
                StopAlternativeDTO.later
            } else {
                StopAlternativeDTO.same
            }
        let record = charger.record
        return StopAlternativeDTO(
            station: record.station, chargerPowerKw: record.chargerPowerKw, availableCount: record.availableCount,
            totalCount: record.totalCount, amenities: record.amenities, rating: record.rating,
            tripDeltaMinutes: delta, detourMinutes: detour, roadSide: roadSide(of: charger.id), position: position,
            arrivalBatteryPercent: arrival)
    }

    private static func detourMinutes(_ offsetKm: Double) -> Int {
        exitMinutes + Int((offsetKm * 2 / detourSpeedKmh * 60).rounded())
    }

    private static func chargeStationID(of stop: FixtureRoutePlanCalculator.Stop) -> String? {
        if case .charge(let record, _) = stop.kind { record.station.id } else { nil }
    }
}
#endif
