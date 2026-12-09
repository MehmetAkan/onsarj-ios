import Foundation
import MapEngine
import OnsarjDomain
import Testing

@testable import RoutePlanningFeature

@MainActor
@Suite("Plan sonucu: istek, hatalar, seçim ve harita")
struct PlanResultModelTests {
    /// İstekleri sayan ve verilen sonucu dönen plan kaynağı.
    private actor RecordingPlanner: RoutePlanning {
        private(set) var requests: [RoutePlanRequest] = []
        private let error: RoutePlanError?

        init(error: RoutePlanError? = nil) {
            self.error = error
        }

        func plan(_ request: RoutePlanRequest) async throws -> [RoutePlan] {
            requests.append(request)
            if let error { throw error }
            return TestPlans.plans
        }
    }

    private struct Vehicles: VehicleRepository {
        let vehicles: [Vehicle]
        func vehicles() async throws -> [Vehicle] { vehicles }
        func updateVehicle(_ id: Vehicle.ID, _ update: VehicleUpdate) async throws -> Vehicle { throw Unused() }
        func deleteVehicle(_ id: Vehicle.ID) async throws { throw Unused() }
        func saveProfile(_ draft: DrivingProfileDraft, for vehicleID: Vehicle.ID) async throws -> Vehicle {
            throw Unused()
        }
        func deleteProfile(_ id: DrivingProfile.ID, for vehicleID: Vehicle.ID) async throws -> Vehicle {
            throw Unused()
        }
        func setActiveProfile(_ id: DrivingProfile.ID, for vehicleID: Vehicle.ID) async throws -> Vehicle {
            throw Unused()
        }
        func addVehicle(variantID: VehicleVariant.ID) async throws -> Vehicle { throw Unused() }
        func setDefaultVehicle(_ id: Vehicle.ID) async throws -> Vehicle { throw Unused() }
    }

    private struct Unused: Error {}

    private struct Battery: BatteryLevelStoring {
        let percent: Int?
        func storedLevel(for vehicleID: Vehicle.ID) async -> StoredBatteryLevel? {
            percent.map { StoredBatteryLevel(level: BatteryLevel(percent: $0), recordedAt: .now) }
        }
        func save(_ level: BatteryLevel, for vehicleID: Vehicle.ID, at date: Date) async {}
    }

    private func makeModel(
        _ planner: RecordingPlanner, vehicles: [Vehicle] = [TestVehicles.dolphin()], battery: Int? = 64
    ) -> PlanResultModel {
        PlanResultModel(
            planner: planner, vehicleRepository: Vehicles(vehicles: vehicles), batteryStore: Battery(percent: battery),
            now: { Date(timeIntervalSince1970: 1_796_817_600) })
    }

    /// Aynı taslak: noktaların kimlikleri her yeni taslakta değişir.
    private static let draft = RouteDraft(fromCurrentLocationTo: TestPlans.gaziantep)

    private func input(_ chargeStops: ChargeStopStrategy = .optimal) throws -> PlanResultModel.Input {
        PlanResultModel.Input(
            draft: try #require(Self.draft),
            preferences: RoutePreferences(chargeStops: chargeStops))
    }

    private func settle() async throws {
        try await Task.sleep(for: .milliseconds(100))
    }

    private static let here = GeoCoordinate(latitude: 36.8849, longitude: 30.7046)

    @Test("İstek etkin aracı, etkin profili, kayıtlı yüzdeyi, konumu ve seçenekleri taşır")
    func requestContents() async throws {
        let planner = RecordingPlanner()
        let model = makeModel(planner)
        model.request(try input(.fewer), currentLocation: Self.here)
        try await settle()
        let request = try #require(await planner.requests.first)
        #expect(request.vehicleID == TestVehicles.dolphin().id)
        #expect(request.drivingProfileID == TestVehicles.standard.id)
        #expect(request.startBatteryPercent == 64)
        #expect(request.currentLocation == Self.here)
        #expect(request.preferences.chargeStops == .fewer)
        #expect(request.departureTime == Date(timeIntervalSince1970: 1_796_817_600))
        #expect(model.state == .loaded(TestPlans.plans))
        #expect(model.selectedID == TestPlans.plans[0].id)
    }

    @Test("Kayıtlı yüzde yoksa kartın varsayılanı kullanılır")
    func defaultBattery() async throws {
        let planner = RecordingPlanner()
        let model = makeModel(planner, battery: nil)
        model.request(try input(), currentLocation: Self.here)
        try await settle()
        #expect(await planner.requests.first?.startBatteryPercent == BatteryLevel.initial.percent)
    }

    @Test("Seçenek değişikliği başına bir kez yeniden istenir; aynı girdiler istek atmaz")
    func requestOncePerChange() async throws {
        let planner = RecordingPlanner()
        let model = makeModel(planner)
        model.request(try input(), currentLocation: Self.here)
        try await settle()
        model.request(try input(), currentLocation: Self.here)
        model.request(try input(.fewest), currentLocation: Self.here)
        model.request(try input(.fewest), currentLocation: Self.here)
        try await settle()
        let requests = await planner.requests
        #expect(requests.map(\.preferences.chargeStops) == [.optimal, .fewest])
    }

    @Test("Ulaşılamıyor, araç yok ve diğer hatalar ayrı durumlardır; hata halinde aynı girdi yeniden istenir")
    func failures() async throws {
        let unreachable = makeModel(RecordingPlanner(error: .unreachable))
        unreachable.request(try input(), currentLocation: Self.here)
        let noVehicle = makeModel(RecordingPlanner(), vehicles: [])
        noVehicle.request(try input(), currentLocation: Self.here)
        let failingPlanner = RecordingPlanner(error: .unavailable)
        let failing = makeModel(failingPlanner)
        failing.request(try input(), currentLocation: Self.here)
        try await settle()
        #expect(unreachable.state == .failed(.unreachable))
        #expect(noVehicle.state == .failed(.noVehicle))
        #expect(failing.state == .failed(.other))
        failing.request(try input(), currentLocation: Self.here)
        try await settle()
        failing.retry()
        try await settle()
        #expect(await failingPlanner.requests.count == 3)
    }

    @Test("Alternatif seçimi model ile haritada aynıdır")
    func selectionMatchesMap() async throws {
        let model = makeModel(RecordingPlanner())
        model.request(try input(), currentLocation: Self.here)
        try await settle()
        var tapped: RoutePlan.ID?
        let initial = MapRoutePlan(
            plans: model.plans, selectedID: model.selectedID, locale: Locale(identifier: "tr_TR"),
            onAlternativeTapped: { tapped = $0 }, onChargeStopTapped: { _ in })
        #expect(initial.selectedID == TestPlans.plans[0].id)
        #expect(initial.alternatives.map(\.id) == TestPlans.plans.map(\.id))
        #expect(initial.alternatives[0].comparison == nil)
        #expect(initial.alternatives[1].comparison?.advantage == .energySaving)
        #expect(initial.chargeStops.map(\.station.id) == [Station.ID("p1_st")])
        #expect(initial.balloons.map(\.kind) == [.charge(.ultraFast), .destination])

        initial.onAlternativeTapped(TestPlans.plans[1].id)
        model.select(try #require(tapped))
        let selected = MapRoutePlan(
            plans: model.plans, selectedID: model.selectedID, locale: Locale(identifier: "tr_TR"),
            onAlternativeTapped: { _ in }, onChargeStopTapped: { _ in })
        #expect(model.selectedPlan?.id == TestPlans.plans[1].id && model.selectedIndex == 1)
        #expect(selected.selectedID == TestPlans.plans[1].id)
        #expect(selected.chargeStops.map(\.station.id) == [Station.ID("p2_st")])
        model.select(RoutePlan.ID("yok"))
        #expect(model.selectedID == TestPlans.plans[1].id)
    }

    @Test("Biçimler dile göre: süre, yüzde, fark ve avantaj")
    func formats() {
        let tr = Locale(identifier: "tr_TR")
        let en = Locale(identifier: "en_US")
        #expect(PlanFormat.duration(minutes: 861, locale: tr).contains("14"))
        #expect(PlanFormat.duration(minutes: 861, locale: tr).contains("21"))
        #expect(PlanFormat.percent(10, locale: tr) == "%10")
        #expect(PlanFormat.percent(10, locale: en) == "10%")
        #expect(PlanFormat.delta(minutes: -14, locale: tr).hasPrefix("−"))
        #expect(PlanFormat.delta(minutes: 38, locale: tr).hasPrefix("+"))
        #expect(PlanFormat.distance(km: 954.3, locale: tr).contains("954"))
        #expect(PlanFormat.energy(kwh: 169.9, locale: en).contains("170"))
    }
}

/// Testlerin plan verisi; ana aktöre bağlı değildir (plan kaynağı aktörü de okur).
private enum TestPlans {
    static let gaziantep = RoutePoint(
        kind: .place(name: "Gaziantep", subtitle: nil, coordinate: destination))
    static let destination = GeoCoordinate(latitude: 37.0662, longitude: 37.3833)
    static let origin = GeoCoordinate(latitude: 36.9, longitude: 30.7)

    static let plans = [
        plan("p1", delta: nil, advantage: nil, chargeAt: 31),
        plan("p2", delta: -14, advantage: .energySaving, chargeAt: 32),
    ]

    static func plan(
        _ id: String, delta: Int?, advantage: PlanAdvantage?, chargeAt longitude: Double
    )
        -> RoutePlan
    {
        let station = Station(
            id: Station.ID("\(id)_st"), name: "İstasyon",
            network: ChargingNetwork(id: ChargingNetwork.ID("zes"), name: "ZES"),
            coordinate: GeoCoordinate(latitude: 37, longitude: longitude), availability: .available)
        let stops = [
            RoutePlanStop(
                id: RoutePlanStop.ID("\(id)_o"), kind: .origin, coordinate: origin,
                arrivalTime: nil, departureTime: nil, arrivalBatteryPercent: nil, departureBatteryPercent: 80,
                charging: nil, legToNext: nil),
            RoutePlanStop(
                id: RoutePlanStop.ID("\(id)_c"), kind: .charge(station), coordinate: station.coordinate,
                arrivalTime: nil,
                departureTime: nil, arrivalBatteryPercent: 20, departureBatteryPercent: 80,
                charging: RoutePlanCharging(
                    chargeMinutes: 21, chargerPowerKw: 180, availableCount: 2, totalCount: 4, amenities: [],
                    rating: nil),
                legToNext: nil),
            RoutePlanStop(
                id: RoutePlanStop.ID("\(id)_d"), kind: .destination(gaziantep),
                coordinate: GeoCoordinate(
                    latitude: 37.0662, longitude: 37.3833), arrivalTime: nil, departureTime: nil,
                arrivalBatteryPercent: 10, departureBatteryPercent: nil, charging: nil, legToNext: nil),
        ]
        return RoutePlan(
            id: RoutePlan.ID(id), label: delta == nil ? .recommended : .fastest, totalDurationMinutes: 600,
            drivingMinutes: 500, chargingMinutes: 100, distanceKm: 800, energyKwh: 150,
            geometry: [origin, GeoCoordinate(latitude: 37, longitude: longitude)],
            deltaMinutes: delta, advantage: advantage, stops: stops)
    }
}
