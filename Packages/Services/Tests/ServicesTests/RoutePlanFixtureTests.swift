import Foundation
import Networking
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

    private let vehicles = FixtureVehicleHarness().repository

    private func request(
        _ points: [RoutePoint], start: Int = 80, chargeStops: ChargeStopStrategy = .optimal, profileIndex: Int = 0
    ) async throws -> RoutePlanRequest {
        let current = try #require(Vehicle.activeVehicle(in: try await vehicles.vehicles()))
        // Plan isteği profil taşımaz; backend aracın etkin profilini kullanır (`PlanCreate`).
        let vehicle = try await vehicles.setActiveProfile(current.drivingProfiles[profileIndex].id, for: current.id)
        return RoutePlanRequest(
            draft: try #require(RouteDraft(points: points)), currentLocation: nil, vehicleID: vehicle.id,
            drivingProfileID: vehicle.activeProfileID, startBattery: BatteryLevel(percent: start),
            preferences: RoutePreferences(chargeStops: chargeStops), departureTime: Self.afternoon)
    }

    private func plans(
        _ request: RoutePlanRequest,
        scenario: FixtureRoutePlanScenario = .default,
        estimator: any RouteEstimating = FailingEstimator()
    ) async throws -> [RoutePlan] {
        try await RemoteRoutePlanner.fixture(
            vehicles: vehicles, estimator: estimator, scenario: scenario, timeZone: Self.istanbul
        )
        .plan(request)
    }

    /// Her bacakta hata veren kaynak: plan fixture çizgisiyle kalır (önceki davranış).
    private struct FailingEstimator: RouteEstimating {
        func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimateSet {
            throw RouteEstimateError.offline
        }
    }

    /// Bacakları düz çizgi olarak veren kaynak: mesafe = kuş uçuşu × `factor`, hız 90 km/sa. İstekleri sayar.
    private actor StraightEstimator: RouteEstimating {
        let factor: Double
        private(set) var requests: [[GeoCoordinate]] = []

        init(factor: Double) {
            self.factor = factor
        }

        func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimateSet {
            requests.append(coordinates)
            let km = GeoDistance.kilometers(from: coordinates[0], to: coordinates[1]) * factor
            return RouteEstimateSet(
                primary: RouteEstimate(geometry: coordinates, distanceKm: km, durationMinutes: km / 90 * 60))
        }
    }

    @Test("Bacaklar kaynaktan gelir: çizgi bacakların, mesafe ve yüzdeler gerçek bacaklarla hesaplanır")
    func legsFromEstimator() async throws {
        let request = try await request([Self.antalya, Self.karaman, Self.gaziantep])
        let fixture = try await plans(request)
        let short = StraightEstimator(factor: 1.1)
        let shortPlans = try await plans(request, estimator: short)
        let long = try await plans(request, estimator: StraightEstimator(factor: 1.3))

        let recommended = try #require(shortPlans.first)
        // Düz bacaklar: çizgi yalnızca durak koordinatlarından geçer.
        #expect(recommended.geometry.count == recommended.stops.count)
        #expect(recommended.geometry != fixture[0].geometry)
        let legKm = recommended.stops.compactMap(\.legToNext?.distanceKm).reduce(0, +)
        #expect(abs(recommended.distanceKm - legKm) < 1)
        let legMinutes = recommended.stops.compactMap(\.legToNext?.durationMinutes).reduce(0, +)
        #expect(abs(recommended.drivingMinutes - legMinutes) <= recommended.stops.count)
        // Daha uzun bacaklar daha düşük varış yüzdesi verir.
        let shortArrival = try #require(recommended.destination?.arrivalBatteryPercent)
        let longArrival = try #require(long.first?.destination?.arrivalBatteryPercent)
        #expect(longArrival < shortArrival)
        // Aynı bacak bir kez istenir (planlar durak paylaşır).
        let requests = await short.requests
        #expect(Set(requests).count == requests.count)
    }

    @Test("Kaynak hata verirse fixture çizgisine düşülür")
    func estimatorFailureFallsBack() async throws {
        let plans = try await plans(try await request([Self.antalya, Self.gaziantep]))
        #expect(plans.count == 2)
        #expect(plans[0].geometry.count > plans[0].stops.count)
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
        #expect(Self.crossesMidnight(recommended, destination: destination, calendar: calendar))
        #expect(recommended.totalDurationMinutes == recommended.drivingMinutes + recommended.chargingMinutes)
    }

    @Test("'evening' senaryosu kalkışı 18:00'e alır: sabah istenen plan da gece yarısını geçer")
    func eveningScenario() async throws {
        let morning = Self.afternoon.addingTimeInterval(-9 * 3_600)
        let base = try await request([Self.antalya, Self.karaman, Self.gaziantep])
        let request = RoutePlanRequest(
            draft: try #require(RouteDraft(points: base.points)), currentLocation: nil, vehicleID: base.vehicleID,
            drivingProfileID: base.drivingProfileID, startBattery: BatteryLevel(percent: base.startBatteryPercent),
            preferences: base.preferences, departureTime: morning)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Self.istanbul

        let morningPlan = try #require(try await plans(request).first)
        let eveningPlan = try #require(try await plans(request, scenario: .evening).first)

        let morningDestination = try #require(morningPlan.destination)
        #expect(!Self.crossesMidnight(morningPlan, destination: morningDestination, calendar: calendar))
        let departure = try #require(eveningPlan.departureTime)
        #expect(calendar.component(.hour, from: departure) == FixtureRoutePlanScenario.eveningDepartureHour)
        #expect(calendar.isDate(departure, inSameDayAs: morning))
        let eveningDestination = try #require(eveningPlan.destination)
        #expect(Self.crossesMidnight(eveningPlan, destination: eveningDestination, calendar: calendar))
    }

    /// Hedefe varış, kalkıştan sonraki bir günde mi (takvimin saat dilimiyle).
    private static func crossesMidnight(_ plan: RoutePlan, destination: RoutePlanStop, calendar: Calendar) -> Bool {
        guard let departure = plan.departureTime, let arrival = destination.arrivalTime else { return false }
        return calendar.startOfDay(for: arrival) > calendar.startOfDay(for: departure)
    }

    @Test("Antalya → Gaziantep: iki alternatif, iki ayrı çizgi")
    func twoRoutes() async throws {
        let plans = try await plans(try await request([Self.antalya, Self.gaziantep]))
        #expect(plans.count == 2)
        #expect(plans[0].geometry != plans[1].geometry)
        #expect(plans[0].label == .recommended)
    }

    @Test("Plan, isteğin aracını, tercihlerini ve bu yolculukta kaçınılan istasyonlarını taşır (`Plan.request`)")
    func basis() async throws {
        var request = try await request([Self.antalya, Self.gaziantep], chargeStops: .fewest)
        request.constraints = RoutePlanConstraints(
            replacedStops: [], avoidedStationIDs: [Station.ID("st_999")], pinnedStationIDs: [Station.ID("st_050")])
        let plans = try await plans(request)
        #expect(plans.allSatisfy { $0.basis?.vehicleID == request.vehicleID })
        #expect(plans.allSatisfy { $0.basis?.preferences.chargeStops == .fewest })
        #expect(plans.allSatisfy { $0.basis?.avoidedStationIDs == [Station.ID("st_999")] })
        // Yeni hedefe yalnızca kaçınılan istasyonlar gider; sabitlenen durak eski rotaya bağlıdır.
        #expect(plans[0].basis?.constraints == RoutePlanConstraints(avoidedStationIDs: [Station.ID("st_999")]))
    }

    @Test("Garaj aracı ya da tercihler yoksa planın girdisi yoktur")
    func basisWithoutVehicle() {
        #expect(RoutePlanMapper.basis(from: nil) == nil)
        #expect(RoutePlanMapper.basis(from: PlanRequestDTO(userVehicleID: nil, preferences: nil)) == nil)
        #expect(RoutePlanMapper.basis(from: PlanRequestDTO(userVehicleID: "v1", preferences: nil)) == nil)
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

    /// Bildirilen aşamaları sırayla tutar.
    private actor StageRecorder {
        private(set) var stages: [RoutePlanStage] = []

        func record(_ stage: RoutePlanStage) {
            stages.append(stage)
        }
    }

    @Test("Aşamalar sırayla ve plan dönmeden önce bildirilir")
    func stages() async throws {
        let recorder = StageRecorder()
        let planner = RemoteRoutePlanner.fixture(
            vehicles: vehicles, estimator: FailingEstimator(), timeZone: Self.istanbul)
        let plans = try await planner.plan(try await request([Self.antalya, Self.gaziantep])) { stage in
            await recorder.record(stage)
        }
        #expect(!plans.isEmpty)
        #expect(await recorder.stages == RoutePlanStage.allCases)
    }

    @Test("'failed' ve 'rateLimited' senaryoları istemcinin hatalarına düşer")
    func failureScenarios() async throws {
        let request = try await request([Self.antalya, Self.gaziantep])
        await #expect(throws: RoutePlanError.failed(retryable: true)) { try await plans(request, scenario: .failed) }
        await #expect(throws: RoutePlanError.rateLimited(retryAfter: .seconds(30))) {
            try await plans(request, scenario: .rateLimited)
        }
        await #expect(throws: RoutePlanError.noRoute(NoRoadRoute(reason: .tooFarFromRoad, pointIndex: 1))) {
            try await plans(request, scenario: .noRoute)
        }
        await #expect(throws: RoutePlanError.offline) { try await plans(request, scenario: .offline) }
    }

    @Test("'warnings' senaryosunda önerilen planda yavaş şarj ve hava durumu uyarıları var, alternatiflerde yok")
    func warningsScenario() async throws {
        let request = try await request([Self.antalya, Self.gaziantep])
        let result = try await plans(request, scenario: .warnings)
        #expect(result.first?.warnings == [.slowChargersUsed, .weatherNotModeled])
        #expect(result.dropFirst().allSatisfy { $0.warnings.isEmpty })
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
        #expect(FixtureRoutePlanScenario(value: "rateLimited") == .rateLimited)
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

    @Test("Şarj adayları istasyon fixture'ındaki kayıtlarla aynıdır: ad, ağ, konum, güç ve ünite sayıları")
    func chargersMatchStations() async throws {
        let backend = FixtureStationBackend(scenario: .default) { _ in nil }
        let client = APIClient(
            configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: backend.routes),
            tokens: StaticTokens())
        let stations = RemoteStationRepository(fixtureClient: client)
        let records = try [FixtureRoutePlanBackend.chargersJSON, FixtureRoutePlanBackend.roadsideChargersJSON]
            .flatMap {
                try JSONDecoder().decode(ChargerList.self, from: Data($0.utf8)).chargers
            }
        #expect(records.count == 40)
        for record in records {
            let station = try RoutePlanMapper.station(from: record.summary, at: 0)
            let detail = try await stations.stationDetail(station.id)
            #expect(detail.station.name == station.name)
            #expect(detail.station.network?.id == station.network?.id)
            #expect(detail.station.coordinate == station.coordinate)
            #expect(detail.maxPowerKw == record.chargerPowerKw)
            #expect(detail.unitCount == record.totalCount)
            #expect(detail.availableUnitCount == record.availableCount)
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
