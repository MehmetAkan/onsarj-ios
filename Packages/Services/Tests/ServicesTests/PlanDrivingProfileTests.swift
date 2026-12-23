#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Testing
import VehicleService

@testable import RoutePlanningService

/// Plan isteğinde sürüş profili (1.5.0, B-29): gerçek istemci (`RemoteRoutePlanner`) bellekteki plan sunucusuna bağlı.
@Suite("Plan: sürüş profili")
struct PlanDrivingProfileTests {
    private let vehicles: RemoteVehicleRepository
    private let planner: RemoteRoutePlanner

    init() {
        vehicles = FixtureVehicleHarness().repository
        let server = FixtureRoutePlanServer(vehicles: vehicles, estimator: FailingEstimator())
        planner = RemoteRoutePlanner(
            client: APIClient(
                configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: server.routes),
                tokens: StaticTokens()))
    }

    private struct FailingEstimator: RouteEstimating {
        func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimateSet {
            throw RouteEstimateError.offline
        }
    }

    private func request(profile: DrivingProfile.ID?) async throws -> RoutePlanRequest {
        let vehicle = try #require(Vehicle.activeVehicle(in: try await vehicles.vehicles()))
        let points = [
            RoutePoint(
                kind: .place(
                    name: "Antalya", subtitle: nil, coordinate: GeoCoordinate(latitude: 36.88, longitude: 30.70))),
            RoutePoint(
                kind: .place(
                    name: "Gaziantep", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.07, longitude: 37.38))),
        ]
        return RoutePlanRequest(
            draft: try #require(RouteDraft(points: points)), currentLocation: nil, vehicleID: vehicle.id,
            drivingProfileID: profile ?? vehicle.activeProfileID, startBattery: BatteryLevel(percent: 80),
            preferences: .default, departureTime: Date(timeIntervalSince1970: 1_796_817_600))
    }

    @Test("Aracın profili plan isteğiyle gider ve plan çıkar")
    func usesVehicleProfile() async throws {
        let plans = try await planner.plan(try await request(profile: nil))
        #expect(!plans.isEmpty)
    }

    @Test("Araçta olmayan profil reddedilir (backend 422)")
    func rejectsForeignProfile() async throws {
        let request = try await request(profile: DrivingProfile.ID("baska-aracin-profili"))
        await #expect(throws: RoutePlanError.unavailable) { try await planner.plan(request) }
    }
}
#endif
