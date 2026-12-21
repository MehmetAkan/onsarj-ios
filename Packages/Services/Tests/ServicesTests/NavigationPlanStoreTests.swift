#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Storage
import Testing
import VehicleService

@testable import RoutePlanningService

/// Navigasyon planının cihazdaki kopyası: gerçek istemci bellekteki plan sunucusuna, kopya bellekteki veritabanına
/// bağlı.
@Suite("Navigasyon planı")
struct NavigationPlanStoreTests {
    private static func place(_ name: String, _ latitude: Double, _ longitude: Double) -> RoutePoint {
        RoutePoint(
            kind: .place(name: name, subtitle: nil, coordinate: GeoCoordinate(latitude: latitude, longitude: longitude))
        )
    }

    private static let points = [place("Antalya", 36.8849, 30.7046), place("Gaziantep", 37.0662, 37.3833)]
    private static let istanbul = TimeZone(identifier: "Europe/Istanbul") ?? .gmt
    /// 9 Aralık 2026, 15:00 (İstanbul).
    private static let afternoon = Date(timeIntervalSince1970: 1_796_817_600)

    private let vehicles: RemoteVehicleRepository
    private let planner: RemoteRoutePlanner
    private let store: RemoteNavigationPlanStore

    init() throws {
        vehicles = FixtureVehicleHarness().repository
        let server = FixtureRoutePlanServer(vehicles: vehicles, estimator: OfflineEstimator(), timeZone: Self.istanbul)
        let client = APIClient(
            configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: server.routes),
            tokens: StaticTokens())
        planner = RemoteRoutePlanner(client: client)
        store = RemoteNavigationPlanStore(client: client, database: try LocalDatabase.inMemory())
    }

    private struct OfflineEstimator: RouteEstimating {
        func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimateSet {
            throw RouteEstimateError.offline
        }
    }

    private func plans() async throws -> [RoutePlan] {
        let vehicle = try #require(Vehicle.activeVehicle(in: try await vehicles.vehicles()))
        let request = RoutePlanRequest(
            draft: try #require(RouteDraft(points: Self.points)), currentLocation: nil, vehicleID: vehicle.id,
            drivingProfileID: vehicle.activeProfileID, startBattery: BatteryLevel(percent: 80),
            preferences: .default, constraints: .none, departureTime: Self.afternoon, savedPlanID: nil)
        return try await planner.plan(request)
    }

    @Test("Plan backend'den alınıp saklanır; saklanan plan duraklarıyla aynıdır; yalnızca son plan kalır")
    func refreshAndRead() async throws {
        let all = try await plans()
        let plan = try #require(all.last)
        #expect(await store.storedPlan(plan.id) == nil)
        let fetched = try await store.refreshPlan(plan.id)
        #expect(fetched.id == plan.id)
        #expect(fetched.chargeStopCount == plan.chargeStopCount)
        #expect(fetched.stops.map(\.coordinate) == plan.stops.map(\.coordinate))
        let stored = try #require(await store.storedPlan(plan.id))
        #expect(stored.id == fetched.id)
        #expect(stored.stops.map(\.coordinate) == fetched.stops.map(\.coordinate))
        let first = try #require(all.first)
        try await store.refreshPlan(first.id)
        #expect(await store.storedPlan(plan.id) == nil)
        await store.discardPlans()
        #expect(await store.storedPlan(first.id) == nil)
    }

    @Test("Bilinmeyen plan süresi dolmuş sayılır; saklanan kopya değişmez")
    func unknownPlan() async throws {
        let plan = try #require(try await plans().first)
        try await store.refreshPlan(plan.id)
        await #expect(throws: RoutePlanError.expired) {
            try await store.refreshPlan(RoutePlan.ID("plan_yok"))
        }
        #expect(await store.storedPlan(plan.id) != nil)
    }
}
#endif
