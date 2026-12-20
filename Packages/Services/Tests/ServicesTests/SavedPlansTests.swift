#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Testing
import VehicleService

@testable import RoutePlanningService

/// Kayıtlı planlar: gerçek istemciler (`RemoteRoutePlanner`, `RemoteSavedPlans`) bellekteki plan ve kayıt
/// sunucularına (`FixtureTransport`) bağlı.
@Suite("Kayıtlı planlar")
struct SavedPlansTests {
    private static func place(_ name: String, _ latitude: Double, _ longitude: Double) -> RoutePoint {
        RoutePoint(
            kind: .place(name: name, subtitle: nil, coordinate: GeoCoordinate(latitude: latitude, longitude: longitude))
        )
    }

    private static let points = [
        place("Antalya", 36.8849, 30.7046), place("Karaman", 37.1811, 33.2150), place("Gaziantep", 37.0662, 37.3833),
    ]
    private static let istanbul = TimeZone(identifier: "Europe/Istanbul") ?? .gmt
    /// 9 Aralık 2026, 15:00 (İstanbul).
    private static let afternoon = Date(timeIntervalSince1970: 1_796_817_600)

    private let vehicles: RemoteVehicleRepository
    private let planner: RemoteRoutePlanner
    private let saved: RemoteSavedPlans

    init() {
        vehicles = FixtureVehicleHarness().repository
        let server = FixtureRoutePlanServer(vehicles: vehicles, estimator: FailingEstimator(), timeZone: Self.istanbul)
        let backend = FixtureSavedPlanBackend(planServer: server, limit: 2, now: { Self.afternoon })
        let client = APIClient(
            configuration: FixtureTransport.configuration,
            transport: FixtureTransport(routes: server.routes + backend.routes), tokens: StaticTokens())
        planner = RemoteRoutePlanner(client: client)
        saved = RemoteSavedPlans(client: client)
    }

    private struct FailingEstimator: RouteEstimating {
        func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimateSet {
            throw RouteEstimateError.offline
        }
    }

    private func request(
        savedPlanID: SavedPlan.ID? = nil, constraints: RoutePlanConstraints = .none
    ) async throws -> RoutePlanRequest {
        let vehicle = try #require(Vehicle.activeVehicle(in: try await vehicles.vehicles()))
        return RoutePlanRequest(
            draft: try #require(RouteDraft(points: Self.points)), currentLocation: nil, vehicleID: vehicle.id,
            drivingProfileID: vehicle.activeProfileID, startBattery: BatteryLevel(percent: 80),
            preferences: .default, constraints: constraints, departureTime: Self.afternoon, savedPlanID: savedPlanID)
    }

    private func plans() async throws -> [RoutePlan] {
        try await planner.plan(try await request())
    }

    @Test("Kayıtlı plandan açılınca hesap kayıtlı girdiyle başlar; kısıt varsa normal plan isteği")
    func runsSavedPlan() async throws {
        let plan = try #require(try await plans().first)
        let record = try await saved.save(plan.id, name: "Yol")
        let fromSaved = try await request(savedPlanID: record.id)
        #expect(try RemoteRoutePlanner.creation(for: fromSaved).path == "/me/saved-plans/\(record.id.rawValue)/plans")
        let rerun = try #require(try await planner.plan(fromSaved).first)
        #expect(rerun.chargeStopCount == plan.chargeStopCount)
        #expect(rerun.id != plan.id)
        let constrained = try await request(
            savedPlanID: record.id, constraints: RoutePlanConstraints(sameSideOnly: true))
        #expect(try RemoteRoutePlanner.creation(for: constrained).path == "/plans")
    }

    @Test("Kaydedilen plan girdisini ve özetini taşır; liste en yeni başta")
    func saveAndList() async throws {
        let plan = try #require(try await plans().first)
        let first = try await saved.save(plan.id, name: "  Doğu turu ")
        #expect(first.name == "Doğu turu")
        #expect(first.points.map(\.name) == ["Antalya", "Karaman", "Gaziantep"])
        #expect(first.startBattery.percent == 80)
        #expect(first.chargeStopCount == plan.chargeStopCount)
        #expect(first.totalDurationMinutes == plan.totalDurationMinutes)
        #expect(first.createdAt == Self.afternoon)
        let second = try await saved.save(plan.id, name: "İkinci")
        #expect(try await saved.savedPlans().map(\.id) == [second.id, first.id])
    }

    @Test("Alternatif plan da kaydedilir; özet alternatiften gelir")
    func saveAlternative() async throws {
        let list = try await plans()
        let alternative = try #require(list.dropFirst().first)
        let record = try await saved.save(alternative.id, name: "Alternatif")
        #expect(record.chargeStopCount == alternative.chargeStopCount)
    }

    @Test("Sınır dolunca listFull; geçersiz ad istek göndermeden invalidName; bilinmeyen plan planExpired")
    func saveErrors() async throws {
        let plan = try #require(try await plans().first)
        await #expect(throws: SavedPlanError.invalidName) { try await saved.save(plan.id, name: "   ") }
        await #expect(throws: SavedPlanError.planExpired) { try await saved.save(RoutePlan.ID("yok"), name: "Yol") }
        _ = try await saved.save(plan.id, name: "1")
        _ = try await saved.save(plan.id, name: "2")
        await #expect(throws: SavedPlanError.listFull) { try await saved.save(plan.id, name: "3") }
    }

    @Test("Yeniden adlandırma ve silme; olmayan kayıt notFound")
    func renameAndDelete() async throws {
        let plan = try #require(try await plans().first)
        let record = try await saved.save(plan.id, name: "Eski")
        let renamed = try await saved.rename(record.id, to: "Yeni")
        #expect(renamed.name == "Yeni")
        #expect(renamed.id == record.id)
        try await saved.delete(record.id)
        #expect(try await saved.savedPlans().isEmpty)
        await #expect(throws: SavedPlanError.notFound) { try await saved.delete(record.id) }
        await #expect(throws: SavedPlanError.notFound) { _ = try await saved.rename(record.id, to: "X") }
    }

    @Test("Hata eşlemesi: bağlantı → offline, 403 kayıt → registrationRequired, 500 → unavailable")
    func errorMapping() {
        let server = { (status: Int, code: String) in
            APIError.server(
                APIServerError(
                    code: APIErrorCode(rawValue: code), message: "", fields: [:], requestID: nil, httpStatus: status,
                    retryAfter: nil))
        }
        #expect(RemoteSavedPlans.mapped(.offline, missing: .notFound) == .offline)
        let registration = RemoteSavedPlans.mapped(server(403, "registration_required"), missing: .notFound)
        #expect(registration == .registrationRequired)
        #expect(RemoteSavedPlans.mapped(server(410, "gone"), missing: .planExpired) == .planExpired)
        #expect(RemoteSavedPlans.mapped(server(500, "internal"), missing: .notFound) == .unavailable)
    }
}
#endif
