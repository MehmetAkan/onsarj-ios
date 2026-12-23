#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Testing
import VehicleService

@testable import RoutePlanningService

/// Son planlar: gerçek istemciler (`RemoteRoutePlanner`, `RemoteRecentPlans`) bellekteki plan sunucusuna ve son plan
/// uç noktalarına (`FixtureRecentPlanBackend`) bağlı.
@Suite("Son planlar")
struct RecentPlansTests {
    private static func place(_ name: String, _ latitude: Double, _ longitude: Double) -> RoutePoint {
        RoutePoint(
            kind: .place(name: name, subtitle: nil, coordinate: GeoCoordinate(latitude: latitude, longitude: longitude))
        )
    }

    private static let antalya = place("Antalya", 36.8849, 30.7046)
    private static let gaziantep = place("Gaziantep", 37.0662, 37.3833)
    private static let konya = place("Konya", 37.8746, 32.4932)
    private static let afternoon = Date(timeIntervalSince1970: 1_796_817_600)

    private let vehicles: RemoteVehicleRepository
    private let planner: RemoteRoutePlanner
    private let recent: RemoteRecentPlans

    init() {
        vehicles = FixtureVehicleHarness().repository
        let server = FixtureRoutePlanServer(vehicles: vehicles, estimator: FailingEstimator())
        let backend = FixtureRecentPlanBackend(planServer: server)
        let client = APIClient(
            configuration: FixtureTransport.configuration,
            transport: FixtureTransport(routes: server.routes + backend.routes), tokens: StaticTokens())
        planner = RemoteRoutePlanner(client: client)
        recent = RemoteRecentPlans(client: client)
    }

    private struct FailingEstimator: RouteEstimating {
        func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimateSet {
            throw RouteEstimateError.offline
        }
    }

    @discardableResult
    private func plan(_ points: [RoutePoint]) async throws -> RoutePlan {
        let vehicle = try #require(Vehicle.activeVehicle(in: try await vehicles.vehicles()))
        let request = RoutePlanRequest(
            draft: try #require(RouteDraft(points: points)), currentLocation: nil, vehicleID: vehicle.id,
            drivingProfileID: vehicle.activeProfileID, startBattery: BatteryLevel(percent: 80),
            preferences: .default, constraints: .none, departureTime: Self.afternoon)
        return try #require(try await planner.plan(request).first)
    }

    @Test("Başlatılan plan listeye girer, en yeni başta; aynı noktalı plan tek satır olur ve başa çıkar")
    func listsNewestFirstAndMergesSamePoints() async throws {
        let first = try await plan([Self.antalya, Self.gaziantep])
        let second = try await plan([Self.antalya, Self.konya])
        #expect(try await recent.recentPlans().map(\.id) == [second.id, first.id])
        let again = try await plan([Self.antalya, Self.gaziantep])
        let rows = try await recent.recentPlans()
        #expect(rows.map(\.id) == [again.id, second.id])
        let row = try #require(rows.first)
        #expect(row.origin.name == "Antalya")
        #expect(row.destination.name == "Gaziantep")
        #expect(row.startBattery == BatteryLevel(percent: 80))
        #expect(row.chargeStopCount == again.chargeStopCount)
    }

    @Test("Satır silinince listeden kalkar; bilinmeyen satır notFound")
    func delete() async throws {
        let created = try await plan([Self.antalya, Self.gaziantep])
        try await recent.delete(created.id)
        #expect(try await recent.recentPlans().isEmpty)
        await #expect(throws: SavedPlanError.notFound) { try await recent.delete(created.id) }
    }

    @Test("Eksik zorunlu alanlı satır listede atlanır")
    func skipsInvalidRows() throws {
        let json = #"""
            {"plans":[{"plan_id":"p1","origin":{"longitude":30.7,"latitude":36.8,"name":null},
            "destination":{"longitude":37.3,"latitude":37.0,"name":"Gaziantep"},"via":[],"user_vehicle_id":null,
            "driving_profile_id":null,"start_soc_fraction":0.8,"distance_m":null,"total_duration_s":null,
            "charge_stop_count":null,"created_at":"2026-12-22T10:00:00Z"},
            {"plan_id":"p2","origin":null,"destination":null,"via":[],"start_soc_fraction":0.5,
            "created_at":"2026-12-22T10:00:00Z"}]}
            """#
        let dto = try JSONDecoder().decode(RecentPlanListDTO.self, from: Data(json.utf8))
        let plans = RecentPlanMapper.plans(from: dto)
        #expect(plans.map(\.id) == [RoutePlan.ID("p1")])
        #expect(plans.first?.origin.name == nil)
        #expect(plans.first?.distanceKm == nil)
    }
}
#endif
