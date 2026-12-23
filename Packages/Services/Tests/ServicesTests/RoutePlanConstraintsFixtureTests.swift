import Foundation
import OnsarjDomain
import Testing
import VehicleService

@testable import RoutePlanningService

@Suite("Plan fixture'ı: durak kısıtları ve durak alternatifleri")
struct RoutePlanConstraintsFixtureTests {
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

    init() {
        let vehicles = FixtureVehicleHarness().repository
        self.vehicles = vehicles
        planner = .fixture(vehicles: vehicles, estimator: FailingEstimator(), timeZone: Self.istanbul)
    }

    private struct FailingEstimator: RouteEstimating {
        func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimateSet {
            throw RouteEstimateError.offline
        }
    }

    private func request(
        _ constraints: RoutePlanConstraints = .none, preferences: RoutePreferences = .default
    ) async throws -> RoutePlanRequest {
        let vehicle = try #require(Vehicle.activeVehicle(in: try await vehicles.vehicles()))
        return RoutePlanRequest(
            draft: try #require(RouteDraft(points: Self.points)), currentLocation: nil, vehicleID: vehicle.id,
            drivingProfileID: vehicle.activeProfileID, startBattery: BatteryLevel(percent: 80),
            preferences: preferences, constraints: constraints, departureTime: Self.afternoon)
    }

    private func recommended(_ request: RoutePlanRequest) async throws -> RoutePlan {
        try #require(try await planner.plan(request).first)
    }

    private func chargeStations(_ plan: RoutePlan) -> [Station.ID] {
        plan.stops.compactMap(\.station?.id)
    }

    private func firstChargeIndex(_ plan: RoutePlan) throws -> Int {
        try #require(plan.stops.firstIndex { $0.isCharge })
    }

    // MARK: - İstek

    @Test("Kısıtlar istek gövdesine kararlı biçimde yazılır")
    func constraintsDTO() async throws {
        let constraints = RoutePlanConstraints(
            replacedStops: [StopReplacement(originalStationID: Station.ID("a"), replacementStationID: Station.ID("b"))],
            avoidedStationIDs: [Station.ID("z"), Station.ID("c")], pinnedStationIDs: [Station.ID("p")],
            minimumStopMinutes: [Station.ID("b"): 30], departureTargetPercent: [Station.ID("b"): 90],
            sameSideOnly: true)
        var preferences = RoutePreferences.default
        preferences.avoidStation(Station.ID("k"))
        let body = try #require(PlanCreateDTO(try await request(constraints, preferences: preferences)))
        let dto = try #require(body.constraints)
        #expect(dto.replaceStations == [.init(originalStationID: "a", replacementStationID: "b")])
        #expect(dto.avoidStationIDs == ["c", "z"] && dto.pinnedStationIDs == ["p"])
        #expect(dto.minStopDurationS == ["b": 1800] && dto.departSocFraction == ["b": 0.9])
        #expect(dto.sameSideOnly)
        #expect(body.preferences?.avoidedStationIDs == ["k"])
        let decoded = try JSONDecoder().decode(PlanCreateDTO.self, from: try JSONEncoder().encode(body))
        #expect(decoded == body)
    }

    // MARK: - Plan

    @Test("Değiştirilen durakta yeni istasyon kullanılır, özgün istasyon plandan çıkar")
    func replacement() async throws {
        let base = try await request()
        let plan = try await recommended(base)
        let index = try firstChargeIndex(plan)
        let original = try #require(plan.stops[index].station)
        let alternative = try #require(try await planner.alternatives(for: index, in: plan, request: base).first)
        var constraints = RoutePlanConstraints.none
        constraints.replace(original.id, with: alternative.station.id)
        let replanned = try await recommended(try await request(constraints))
        let stops = chargeStations(replanned)
        #expect(stops.contains(alternative.station.id) && !stops.contains(original.id))
        let stop = try #require(replanned.stops.first { $0.station?.id == alternative.station.id })
        #expect(stop.arrivalBatteryPercent == alternative.arrivalPercent)
    }

    @Test("Bu yolculukta ve her zaman kaçınılan istasyon planda yer almaz")
    func avoidance() async throws {
        let plan = try await recommended(try await request())
        let first = try #require(plan.stops.first { $0.isCharge }?.station?.id)
        let trip = try await recommended(try await request(RoutePlanConstraints(avoidedStationIDs: [first])))
        #expect(!chargeStations(trip).contains(first))
        var preferences = RoutePreferences.default
        preferences.avoidStation(first)
        let always = try await recommended(try await request(preferences: preferences))
        #expect(!chargeStations(always).contains(first))
    }

    @Test("Sabitlenen istasyonda durulur")
    func pinned() async throws {
        let pinned = Station.ID("st_073")
        let plan = try await recommended(try await request())
        #expect(!chargeStations(plan).contains(pinned))
        let replanned = try await recommended(try await request(RoutePlanConstraints(pinnedStationIDs: [pinned])))
        #expect(chargeStations(replanned).contains(pinned))
    }

    @Test("En az mola süresi ve çıkış yüzdesi uygulanır, sonraki yüzdeler yeniden hesaplanır")
    func stopRules() async throws {
        let plan = try await recommended(try await request())
        let index = try firstChargeIndex(plan)
        let station = try #require(plan.stops[index].station?.id)
        let rules = RoutePlanConstraints(minimumStopMinutes: [station: 60], departureTargetPercent: [station: 97])
        let replanned = try await recommended(try await request(rules))
        let stop = try #require(replanned.stops.first { $0.station?.id == station })
        let arrival = try #require(stop.arrivalTime)
        let departure = try #require(stop.departureTime)
        #expect(departure.timeIntervalSince(arrival) >= 60 * 60)
        #expect(stop.departureBatteryPercent == 97)
        let next = try #require(replanned.stops.firstIndex { $0.id == stop.id }).advanced(by: 1)
        #expect(replanned.stops[next].arrivalBatteryPercent != plan.stops[index + 1].arrivalBatteryPercent)
    }

    @Test("Yalnızca yol yönündekiler açıkken karşı yöndeki istasyon kullanılmaz ve önerilmez")
    func sameSideOnly() async throws {
        let constrained = try await request(RoutePlanConstraints(sameSideOnly: true))
        let plan = try await recommended(constrained)
        let opposite = ChargeStopAlternativeDTO.oppositeSide
        #expect(chargeStations(plan).allSatisfy { FixtureRoutePlanBackend.roadSide(of: $0.rawValue) != opposite })
        for index in plan.stops.indices where plan.stops[index].isCharge {
            let alternatives = try await planner.alternatives(for: index, in: plan, request: constrained)
            #expect(alternatives.allSatisfy { $0.roadSide != .oppositeSide })
        }
    }

    // MARK: - Alternatifler

    @Test("Alternatifler ulaşılabilir, sıralı ve sınırlıdır; plandaki istasyonlar önerilmez")
    func alternativesAreReachable() async throws {
        let base = try await request()
        let plan = try await recommended(base)
        var counts: [Int] = []
        for index in plan.stops.indices where plan.stops[index].isCharge {
            let original = try #require(plan.stops[index].station?.id)
            let alternatives = try await planner.alternatives(for: index, in: plan, request: base)
            counts.append(alternatives.count)
            #expect(alternatives.count <= FixtureRoutePlanBackend.alternativeLimit)
            #expect(alternatives.map(\.tripDeltaMinutes) == alternatives.map(\.tripDeltaMinutes).sorted())
            #expect(Set(alternatives.map(\.id)).isDisjoint(with: chargeStations(plan)))
            for alternative in alternatives {
                var constraints = RoutePlanConstraints.none
                constraints.replace(original, with: alternative.station.id)
                let replanned = try await recommended(try await request(constraints))
                #expect(chargeStations(replanned).contains(alternative.station.id))
            }
        }
        #expect(counts.contains { $0 >= 5 })
    }

    @Test("Alternatifin şarj bilgileri istasyon kaydıyla aynıdır")
    func alternativeMatchesRecord() async throws {
        let base = try await request()
        let plan = try await recommended(base)
        let records = try [FixtureRoutePlanBackend.chargersJSON, FixtureRoutePlanBackend.roadsideChargersJSON]
            .flatMap {
                try JSONDecoder().decode(Catalog.self, from: Data($0.utf8)).chargers
            }
        let alternatives = try await planner.alternatives(for: try firstChargeIndex(plan), in: plan, request: base)
        #expect(!alternatives.isEmpty)
        for alternative in alternatives {
            let record = try #require(records.first { $0.station.id == alternative.station.id.rawValue })
            #expect(alternative.maxPowerKw == record.chargerPowerKw)
            #expect(alternative.amenities.map(\.rawValue) == record.amenities)
            #expect(alternative.availableCount == record.availableCount && alternative.totalCount == record.totalCount)
            #expect(alternative.detourMinutes >= 2)
        }
    }

    @Test("Şarj durağı olmayan durağın alternatifi istenemez")
    func alternativesOfNonCharge() async throws {
        let base = try await request()
        let plan = try await recommended(base)
        await #expect(throws: RoutePlanError.unavailable) {
            try await planner.alternatives(for: 0, in: plan, request: base)
        }
    }

    private struct Catalog: Decodable {
        let chargers: [FixtureChargerRecord]
    }
}
