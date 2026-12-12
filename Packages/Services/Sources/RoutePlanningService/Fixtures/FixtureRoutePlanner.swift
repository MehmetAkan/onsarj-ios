// Geçici veri (K-23, K-26): backend hazır olana kadar plan bu kaynaktan gelir; backend bağlanınca dosya silinir.
#if DEBUG
import Foundation
import OnsarjDomain

/// Planı bellekteki backend'den (`FixtureRoutePlanBackend`) alan kaynak. Durakları belli olan planların bacakları
/// tahmini rota kaynağından (Debug'da Mapbox Directions) istenir ve plan bu gerçek bacaklarla yeniden hesaplanır
/// (`FixtureRoutePlanReplay`); kaynak hata verirse fixture çizgisi kalır. Gerçek istemciyle aynı yoldan geçer:
/// istek DTO'su JSON'a kodlanır, yanıt JSON'u `RoutePlanResponseDTO`'ya çözülür ve `RoutePlanMapper` ile Domain
/// modeline çevrilir. Backend'in araç kaydı yerine araç deposu kullanılır (aracın kapasitesi ve profilin tüketimi).
/// Değerler örnektir.
public struct FixtureRoutePlanner: RoutePlanning {
    private let vehicleRepository: any VehicleRepository
    private let estimator: any RouteEstimating
    private let scenario: FixtureRoutePlanScenario
    private let timeZone: TimeZone

    /// - Parameters:
    ///   - vehicleRepository: İstekteki aracın ve profilin kaynağı.
    ///   - estimator: Bacakların çizgisi, mesafesi ve süresi.
    ///   - scenario: Denenecek hal.
    ///   - timeZone: İstekteki kalkış zamanının yazıldığı saat dilimi.
    public init(
        vehicleRepository: any VehicleRepository,
        estimator: any RouteEstimating,
        scenario: FixtureRoutePlanScenario = .default,
        timeZone: TimeZone = .current
    ) {
        self.vehicleRepository = vehicleRepository
        self.estimator = estimator
        self.scenario = scenario
        self.timeZone = timeZone
    }

    public func plan(_ request: RoutePlanRequest) async throws -> [RoutePlan] {
        guard let body = RoutePlanRequestDTO(request, timeZone: timeZone).map(departing) else {
            throw RoutePlanError.unavailable
        }
        if scenario == .slow { try await Task.sleep(for: FixtureRoutePlanScenario.slowResponseDelay) }
        let vehicles = (try? await vehicleRepository.vehicles()) ?? []
        let encoded = try JSONEncoder().encode(body)
        let needed = try FixtureRoutePlanBackend.legs(for: encoded, vehicles: vehicles, scenario: scenario)
        let legs = await estimates(for: needed)
        let response = try FixtureRoutePlanBackend.respond(
            to: encoded, vehicles: vehicles, scenario: scenario, legs: legs)
        try Task.checkCancellation()
        let dto: RoutePlanResponseDTO
        do {
            dto = try JSONDecoder().decode(RoutePlanResponseDTO.self, from: response)
        } catch {
            throw RoutePlanError.unavailable
        }
        return try RoutePlanMapper.plans(from: dto, points: request.points)
    }

    /// Alternatifler bellekteki backend'den (`FixtureRoutePlanBackend.alternatives`); yanıt gerçek eşlemeden
    /// (`StopAlternativeMapper`) geçer. Backend planı kimliğiyle saklar; fixture planı istekten ve şarj
    /// duraklarından yeniden bulur.
    public func alternatives(
        for stopIndex: Int, in plan: RoutePlan, request: RoutePlanRequest
    ) async throws -> [StopAlternative] {
        guard plan.stops.indices.contains(stopIndex), let station = plan.stops[stopIndex].station,
            let body = RoutePlanRequestDTO(request, timeZone: timeZone).map(departing)
        else { throw RoutePlanError.unavailable }
        if scenario == .slow { try await Task.sleep(for: FixtureRoutePlanScenario.slowResponseDelay) }
        let vehicles = (try? await vehicleRepository.vehicles()) ?? []
        let response = try FixtureRoutePlanBackend.alternatives(
            for: try JSONEncoder().encode(body), planStationIDs: plan.stops.compactMap(\.station?.id.rawValue),
            stationID: station.id.rawValue, vehicles: vehicles)
        try Task.checkCancellation()
        guard let dto = try? JSONDecoder().decode(StopAlternativesResponseDTO.self, from: response) else {
            throw RoutePlanError.unavailable
        }
        return try StopAlternativeMapper.alternatives(from: dto)
    }

    /// `evening` senaryosunda kalkışı akşama alır; diğerlerinde gövde aynen kalır.
    private func departing(_ body: RoutePlanRequestDTO) -> RoutePlanRequestDTO {
        guard scenario == .evening,
            let requested = body.departureTime.flatMap(RoutePlanTime.date(from:)),
            let departure = FixtureRoutePlanScenario.eveningDeparture(on: requested, timeZone: timeZone)
        else { return body }
        return RoutePlanRequestDTO(
            points: body.points, vehicleId: body.vehicleId, drivingProfileId: body.drivingProfileId,
            startBatteryPercent: body.startBatteryPercent,
            departureTime: RoutePlanTime.string(from: departure, timeZone: timeZone), preferences: body.preferences,
            constraints: body.constraints)
    }

    /// Bacakların tahmini rotaları, eşzamanlı. Alınamayan bacak sonuçta yoktur; o bacağı içeren plan fixture
    /// çizgisiyle kalır.
    private func estimates(
        for legs: Set<FixtureRoutePlanReplay.Leg>
    ) async
        -> [FixtureRoutePlanReplay.Leg: RouteEstimate]
    {
        await withTaskGroup(of: (FixtureRoutePlanReplay.Leg, RouteEstimate?).self) { group in
            for leg in legs {
                group.addTask { [estimator] in (leg, try? await estimator.estimate([leg.from, leg.to]).primary) }
            }
            var result: [FixtureRoutePlanReplay.Leg: RouteEstimate] = [:]
            for await (leg, estimate) in group {
                result[leg] = estimate
            }
            return result
        }
    }
}
#endif
