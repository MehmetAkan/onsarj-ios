// Geçici veri (K-23, K-26): backend hazır olana kadar plan bu kaynaktan gelir; backend bağlanınca dosya silinir.
#if DEBUG
import Foundation
import OnsarjDomain

/// Planı bellekteki backend'den (`FixtureRoutePlanBackend`) alan kaynak. Gerçek istemciyle aynı yoldan geçer:
/// istek DTO'su JSON'a kodlanır, yanıt JSON'u `RoutePlanResponseDTO`'ya çözülür ve `RoutePlanMapper` ile Domain
/// modeline çevrilir. Backend'in araç kaydı yerine araç deposu kullanılır (aracın kapasitesi ve profilin tüketimi).
/// Değerler örnektir.
public struct FixtureRoutePlanner: RoutePlanning {
    private let vehicleRepository: any VehicleRepository
    private let scenario: FixtureRoutePlanScenario
    private let timeZone: TimeZone

    /// - Parameters:
    ///   - vehicleRepository: İstekteki aracın ve profilin kaynağı.
    ///   - scenario: Denenecek hal.
    ///   - timeZone: İstekteki kalkış zamanının yazıldığı saat dilimi.
    public init(
        vehicleRepository: any VehicleRepository,
        scenario: FixtureRoutePlanScenario = .default,
        timeZone: TimeZone = .current
    ) {
        self.vehicleRepository = vehicleRepository
        self.scenario = scenario
        self.timeZone = timeZone
    }

    public func plan(_ request: RoutePlanRequest) async throws -> [RoutePlan] {
        guard let body = RoutePlanRequestDTO(request, timeZone: timeZone) else { throw RoutePlanError.unavailable }
        if scenario == .slow { try await Task.sleep(for: FixtureRoutePlanScenario.slowResponseDelay) }
        let vehicles = (try? await vehicleRepository.vehicles()) ?? []
        let response = try FixtureRoutePlanBackend.respond(
            to: try JSONEncoder().encode(body), vehicles: vehicles, scenario: scenario)
        try Task.checkCancellation()
        let dto: RoutePlanResponseDTO
        do {
            dto = try JSONDecoder().decode(RoutePlanResponseDTO.self, from: response)
        } catch {
            throw RoutePlanError.unavailable
        }
        return try RoutePlanMapper.plans(from: dto, points: request.points)
    }
}
#endif
