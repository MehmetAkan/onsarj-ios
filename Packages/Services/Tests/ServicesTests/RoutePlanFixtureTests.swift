import Foundation
import OnsarjDomain
import StationService
import Testing
import VehicleService

@testable import RoutePlanningService

@Suite("Plan fixture'ı: senaryolar, yüzdeler, seçenekler ve istasyon tutarlılığı")
struct RoutePlanFixtureTests {
    private static func place(_ name: String, _ latitude: Double, _ longitude: Double) -> RoutePoint {
        RoutePoint(
            kind: .place(name: name, subtitle: nil, coordinate: GeoCoordinate(latitude: latitude, longitude: longitude))
        )
    }

    private static let antalya = place("Antalya", 36.8849, 30.7046)
    private static let karaman = place("Karaman", 37.1811, 33.2150)
    private static let gaziantep = place("Gaziantep", 37.0662, 37.3833)
    private static let izmir = place("İzmir", 38.4237, 27.1428)
    private static let istanbul = TimeZone(identifier: "Europe/Istanbul") ?? .gmt
    /// 9 Aralık 2026, 15:00 (İstanbul).
    private static let afternoon = Date(timeIntervalSince1970: 1_796_817_600)

    private let vehicles = FixtureVehicleRepository()

    private func request(
        _ points: [RoutePoint], start: Int = 80, chargeStops: ChargeStopStrategy = .optimal, profileIndex: Int = 0
    ) async throws -> RoutePlanRequest {
        let vehicle = try #require(Vehicle.activeVehicle(in: try await vehicles.vehicles()))
        return RoutePlanRequest(
            draft: try #require(RouteDraft(points: points)), currentLocation: nil, vehicleID: vehicle.id,
            drivingProfileID: vehicle.drivingProfiles[profileIndex].id, startBattery: BatteryLevel(percent: start),
            preferences: RoutePreferences(chargeStops: chargeStops), departureTime: Self.afternoon)
    }

    private func plans(
        _ request: RoutePlanRequest, scenario: FixtureRoutePlanScenario = .default
    ) async throws
        -> [RoutePlan]
    {
        try await FixtureRoutePlanner(vehicleRepository: vehicles, scenario: scenario, timeZone: Self.istanbul)
            .plan(request)
    }

    @Test("Antalya → Karaman → Gaziantep: üç alternatif, Karaman ara durak, gece yarısını geçer")
    func waypointScenario() async throws {
        let plans = try await plans(try await request([Self.antalya, Self.karaman, Self.gaziantep]))
        #expect(plans.map(\.label) == [.recommended, .fastest, .fewestStops])
        #expect(plans.allSatisfy { $0.chargeStopCount >= 4 })
        #expect(plans[0].deltaMinutes == nil && plans[1].deltaMinutes.map { $0 < 0 } == true)
        #expect(plans[2].advantage == .fewerStops)
        let recommended = plans[0]
        #expect(recommended.stops.contains { $0.kind == .waypoint(Self.karaman) })
        #expect(recommended.stops.last?.kind == .destination(Self.gaziantep))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Self.istanbul
        let destination = try #require(recommended.destination)
        #expect(recommended.dayIndex(of: destination, calendar: calendar) == 1)
        #expect(recommended.totalDurationMinutes == recommended.drivingMinutes + recommended.chargingMinutes)
    }

    @Test("Antalya → Gaziantep: iki alternatif, iki ayrı çizgi")
    func twoRoutes() async throws {
        let plans = try await plans(try await request([Self.antalya, Self.gaziantep]))
        #expect(plans.count == 2)
        #expect(plans[0].geometry != plans[1].geometry)
        #expect(plans[0].label == .recommended)
    }

    @Test("Başlangıç yüzdesi varış yüzdelerini değiştirir; çok düşük yüzde ulaşılamaz")
    func startPercent() async throws {
        let high = try await plans(try await request([Self.antalya, Self.gaziantep], start: 90))[0]
        let low = try await plans(try await request([Self.antalya, Self.gaziantep], start: 40))[0]
        #expect(high.stops[0].departureBatteryPercent == 90 && low.stops[0].departureBatteryPercent == 40)
        #expect(
            high.stops[1].arrivalBatteryPercent != low.stops[1].arrivalBatteryPercent
                || high.stops[1].id != low.stops[1].id)
        await #expect(throws: RoutePlanError.unreachable) {
            try await plans(try await request([Self.antalya, Self.gaziantep], start: 5))
        }
    }

    @Test("Profilin tüketimi enerjiyi ve varış yüzdesini değiştirir")
    func profileConsumption() async throws {
        let standard = try await plans(try await request([Self.antalya, Self.izmir], profileIndex: 0))[0]
        let highway = try await plans(try await request([Self.antalya, Self.izmir], profileIndex: 1))[0]
        #expect(highway.energyKwh > standard.energyKwh)
        #expect(
            (highway.destination?.arrivalBatteryPercent ?? 0) != (standard.destination?.arrivalBatteryPercent ?? 0)
                || highway.chargingMinutes > standard.chargingMinutes)
    }

    @Test("'unreachable' senaryosu her istekte ulaşılamaz döner")
    func unreachableScenario() async throws {
        let request = try await request([Self.antalya, Self.gaziantep])
        await #expect(throws: RoutePlanError.unreachable) { try await plans(request, scenario: .unreachable) }
        #expect(FixtureRoutePlanScenario(value: "unreachable") == .unreachable)
        #expect(FixtureRoutePlanScenario(value: "slow") == .slow)
        #expect(FixtureRoutePlanScenario(value: "x") == .default)
    }

    @Test("Durak sıklığı alternatiflerin sırasını ve sayısını değiştirir")
    func chargeStopsPreference() async throws {
        let points = [Self.antalya, Self.karaman, Self.gaziantep]
        let optimal = try await plans(try await request(points))
        let fewest = try await plans(try await request(points, chargeStops: .fewest))
        #expect(optimal.count == 3 && fewest.count == 2)
        #expect(fewest[0].chargeStopCount < optimal[0].chargeStopCount)
        #expect(fewest[0].chargeStopCount == optimal.map(\.chargeStopCount).min())
    }

    @Test("Şarj adayları istasyon fixture'ındaki kayıtlarla aynıdır")
    func chargersMatchStations() async throws {
        let stations = FixtureStationRepository()
        let records = try JSONDecoder().decode(ChargerList.self, from: Data(FixtureRoutePlanBackend.chargersJSON.utf8))
        #expect(records.chargers.count == 13)
        for record in records.chargers {
            let station = try RoutePlanMapper.station(from: record.station)
            let detail = try await stations.stationDetail(station.id)
            #expect(detail.station.name == station.name)
            #expect(detail.station.network.id == station.network.id)
            #expect(detail.station.coordinate == station.coordinate)
            #expect(detail.station.availability == station.availability)
            #expect(detail.availability == station.availability)
            #expect(detail.maxPowerKw == record.chargerPowerKw)
            #expect(detail.availableCount == record.availableCount && detail.totalCount == record.totalCount)
            #expect(detail.amenities.map(\.rawValue) == record.amenities)
            #expect(detail.rating?.average == record.rating?.average && detail.rating?.count == record.rating?.count)
        }
    }

    @Test("Plandaki şarj durakları müsait istasyonlardır")
    func chargeStopsAreAvailable() async throws {
        let plans = try await plans(try await request([Self.antalya, Self.karaman, Self.gaziantep]))
        let charges = plans.flatMap(\.stops).compactMap(\.charging)
        #expect(!charges.isEmpty && charges.allSatisfy { $0.availableCount != 0 })
    }

    private struct ChargerList: Decodable {
        let chargers: [FixtureChargerRecord]
    }
}
