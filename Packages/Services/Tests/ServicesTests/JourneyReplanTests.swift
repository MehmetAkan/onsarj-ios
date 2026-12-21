#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Testing
import VehicleService
import os

@testable import RoutePlanningService

/// Yolda yeniden plan: gerçek istemci bellekteki plan sunucusunun `replans` ucuna bağlı. Yolculuğun etkin planı ve
/// bekleyen planın bildirimi testte tutulur.
@Suite("Yolda yeniden plan")
struct JourneyReplanTests {
    private static func place(_ name: String, _ latitude: Double, _ longitude: Double) -> RoutePoint {
        RoutePoint(
            kind: .place(name: name, subtitle: nil, coordinate: GeoCoordinate(latitude: latitude, longitude: longitude))
        )
    }

    private static let points = [place("Antalya", 36.8849, 30.7046), place("Gaziantep", 37.0662, 37.3833)]
    private static let konya = GeoCoordinate(latitude: 37.8746, longitude: 32.4932)
    private static let istanbul = TimeZone(identifier: "Europe/Istanbul") ?? .gmt
    /// 9 Aralık 2026, 15:00 (İstanbul).
    private static let afternoon = Date(timeIntervalSince1970: 1_796_817_600)
    private static let journeyID = Journey.ID("j1")

    private let vehicles: RemoteVehicleRepository
    private let planner: RemoteRoutePlanner
    /// Yolculuğun etkin planı ve bildirilen bekleyen planlar (plan, yolculuk).
    private let activePlan = OSAllocatedUnfairLock<String?>(initialState: nil)
    private let pending = OSAllocatedUnfairLock<[[String]]>(initialState: [])

    init() {
        vehicles = FixtureVehicleHarness().repository
        let server = FixtureRoutePlanServer(vehicles: vehicles, estimator: OfflineEstimator(), timeZone: Self.istanbul)
        let activePlan = activePlan
        let pending = pending
        let replans = server.replanRoutes(
            activePlan: { _ in activePlan.withLock { $0 } },
            onPending: { plan, journey in pending.withLock { $0.append([plan, journey]) } })
        let client = APIClient(
            configuration: FixtureTransport.configuration,
            transport: FixtureTransport(routes: server.routes + replans), tokens: StaticTokens())
        planner = RemoteRoutePlanner(client: client)
    }

    private struct OfflineEstimator: RouteEstimating {
        func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimateSet {
            throw RouteEstimateError.offline
        }
    }

    private func startedPlan() async throws -> RoutePlan {
        let vehicle = try #require(Vehicle.activeVehicle(in: try await vehicles.vehicles()))
        let request = RoutePlanRequest(
            draft: try #require(RouteDraft(points: Self.points)), currentLocation: nil, vehicleID: vehicle.id,
            drivingProfileID: vehicle.activeProfileID, startBattery: BatteryLevel(percent: 80),
            preferences: .default, constraints: .none, departureTime: Self.afternoon, savedPlanID: nil)
        let plan = try #require(try await planner.plan(request).first)
        activePlan.withLock { $0 = plan.id.rawValue }
        return plan
    }

    private func replanRequest(battery: Int, via: [JourneyReplanRequest.Waypoint] = []) -> JourneyReplanRequest {
        JourneyReplanRequest(
            journeyID: Self.journeyID, position: Self.konya, battery: BatteryLevel(percent: battery), via: via)
    }

    @Test("Yeni plan güncel konumdan başlar, hedef aynı kalır ve yolculuğun bekleyen planı olur")
    func replan() async throws {
        let original = try await startedPlan()
        let plan = try await planner.replan(replanRequest(battery: 40))
        #expect(plan.id != original.id)
        let origin = try #require(plan.stops.first)
        #expect(abs(origin.coordinate.latitude - Self.konya.latitude) < 0.001)
        #expect(abs(origin.coordinate.longitude - Self.konya.longitude) < 0.001)
        #expect(plan.destination?.coordinate == original.destination?.coordinate)
        #expect(plan.distanceKm < original.distanceKm)
        #expect(pending.withLock { $0 } == [[plan.id.rawValue, Self.journeyID.rawValue]])
    }

    @Test("Etkin planı olmayan yolculuk hata verir; ara noktalardan en çok beşi gönderilir, batarya 0…1")
    func limitsAndFailures() async throws {
        await #expect(throws: (any Error).self) { try await planner.replan(replanRequest(battery: 40)) }
        #expect(pending.withLock { $0 }.isEmpty)
        var via: [JourneyReplanRequest.Waypoint] = []
        for index in 0..<7 {
            let coordinate = GeoCoordinate(latitude: 37.5, longitude: 33 + Double(index) * 0.5)
            via.append(JourneyReplanRequest.Waypoint(coordinate: coordinate, name: "Durak \(index)"))
        }
        #expect(JourneyReplanDTO(replanRequest(battery: 60, via: via)).via?.count == 5)
        #expect(JourneyReplanDTO(replanRequest(battery: 60)).via == nil)
        #expect(JourneyReplanDTO(replanRequest(battery: 35)).socFraction == 0.35)
    }
}
#endif
