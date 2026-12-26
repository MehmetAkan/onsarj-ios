#if DEBUG
import Foundation
import OnsarjCore
import OnsarjDomain

/// Fixture kipinde açılışta yarım kalmış bir yolculuk hazırlar; açılışta sürdürme sorusunu sınayan UI testi içindir.
/// Fixture backend bellekte yaşadığı için uygulama kapanınca yolculuk kaybolur; argüman bunu tek açılışta kurar.
///
/// `-onsarjJourneyScenario unfinished`: etkin araçla Antalya → Gaziantep planlanır, plandan yolculuk oluşturulur ve
/// başlatılır (`navigating`). `-onsarjJourneyScenario atCharger`: aynı yolculukta ilk şarj durağına varılmıştır (konum
/// durakta, `atCharger`); araç ekranındaki durak uyarısını sınayan UI testi içindir. Yalnızca `-onsarjBackend fixture`
/// ile çalışır.
enum FixtureJourneySeed {
    private static let scenarioKey = "onsarjJourneyScenario"
    private static let unfinished = "unfinished"
    private static let atCharger = "atCharger"
    private static let backendKey = "onsarjBackend"
    private static let fixtureBackend = "fixture"

    private static let origin = RoutePoint(
        kind: .place(name: "Antalya", subtitle: nil, coordinate: GeoCoordinate(latitude: 36.8849, longitude: 30.7046)))
    private static let destination = RoutePoint(
        kind: .place(
            name: "Gaziantep", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.0662, longitude: 37.3833)))

    @MainActor
    static func runIfRequested(dependencies: AppDependencies) async {
        let defaults = UserDefaults.standard
        guard defaults.string(forKey: backendKey) == fixtureBackend,
            let scenario = defaults.string(forKey: scenarioKey), [unfinished, atCharger].contains(scenario)
        else { return }
        do {
            try await seed(dependencies: dependencies, arrivingAtCharger: scenario == atCharger)
        } catch {
            Log(.journeys).error("Fixture yolculuğu hazırlanamadı: \(error)")
        }
    }

    @MainActor
    private static func seed(dependencies: AppDependencies, arrivingAtCharger: Bool) async throws {
        let vehicles = try await dependencies.vehicleRepository.vehicles()
        guard let vehicle = Vehicle.activeVehicle(in: vehicles),
            let draft = RouteDraft(points: [origin, destination])
        else { return }
        let request = RoutePlanRequest(
            draft: draft, currentLocation: nil, vehicleID: vehicle.id, drivingProfileID: vehicle.activeProfileID,
            startBattery: BatteryLevel(percent: 80), preferences: .default, departureTime: .now)
        guard let plan = try await dependencies.routePlanner.plan(request).first else { return }
        let journey = try await dependencies.journeys.create(from: plan.id)
        _ = try await dependencies.journeys.perform(.start, on: journey.id, expectedVersion: journey.version)
        guard arrivingAtCharger, let charger = plan.stops.first(where: \.isCharge) else { return }
        let position = JourneyPosition(
            coordinate: charger.coordinate, horizontalAccuracyMeters: nil, battery: nil, recordedAt: .now)
        try await dependencies.journeys.report(position, for: journey.id)
        let current = try await dependencies.journeys.journey(journey.id)
        _ = try await dependencies.journeys.perform(.arriveAtCharger, on: journey.id, expectedVersion: current.version)
    }
}
#endif
