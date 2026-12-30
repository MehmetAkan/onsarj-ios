import Foundation
import OnsarjDomain
import Testing

@testable import CarPlayFeature

/// Araçtaki Son planlar: aynı yolculuğun tekrarlarından en yenisi kalır; araç ya da duraklar farklıysa ayrı satırdır.
@Suite("CarPlay: Son planlarda tekrar")
struct CarPlayRecentPlansTests {
    private static let antalya = RecentPlan.Point(
        name: "a", coordinate: GeoCoordinate(latitude: 36.88, longitude: 30.70))
    private static let konya = RecentPlan.Point(
        name: "b", coordinate: GeoCoordinate(latitude: 37.87, longitude: 32.48))
    private static let burdur = RecentPlan.Point(
        name: "c", coordinate: GeoCoordinate(latitude: 37.20, longitude: 31.20))

    @Test("Aynı başlangıç, duraklar, hedef ve araç: en yenisi kalır")
    func keepsNewestOfDuplicates() {
        let old = Self.plan("old", age: 300)
        let new = Self.plan("new", age: 10)
        #expect(CarPlayRecentPlans.latestDistinct([old, new]).map(\.id.rawValue) == ["new"])
    }

    @Test("Araç ya da ara durak farklıysa tekrar sayılmaz")
    func differentVehicleOrStopsAreDistinct() {
        let base = Self.plan("1", age: 30)
        let otherVehicle = Self.plan("2", age: 20, vehicle: "veh_2")
        let withStop = Self.plan("3", age: 10, via: [Self.burdur])
        let result = CarPlayRecentPlans.latestDistinct([base, otherVehicle, withStop]).map(\.id.rawValue)
        #expect(result == ["3", "2", "1"])
    }

    @Test("Adsız başlangıç 'Benim konumum'dur: konum farklı olsa da aynı satır")
    func unnamedOriginsMatch() {
        let here1 = RecentPlan.Point(name: nil, coordinate: GeoCoordinate(latitude: 36.0, longitude: 30.0))
        let here2 = RecentPlan.Point(name: nil, coordinate: GeoCoordinate(latitude: 36.5, longitude: 30.5))
        let first = Self.plan("1", age: 30, origin: here1)
        let second = Self.plan("2", age: 10, origin: here2)
        #expect(CarPlayRecentPlans.latestDistinct([first, second]).map(\.id.rawValue) == ["2"])
        #expect(CarPlayRecentPlans.latestDistinct([first, Self.plan("3", age: 5)]).count == 2)
    }

    private static func plan(
        _ id: String,
        age: TimeInterval,
        origin: RecentPlan.Point = antalya,
        via: [RecentPlan.Point] = [],
        vehicle: String = "veh_1"
    ) -> RecentPlan {
        RecentPlan(
            id: RoutePlan.ID(id), origin: origin, via: via, destination: konya, vehicleID: Vehicle.ID(vehicle),
            startBattery: BatteryLevel(percent: 50), distanceKm: nil, totalDurationMinutes: nil, chargeStopCount: nil,
            createdAt: Date(timeIntervalSince1970: 1_800_000_000 - age))
    }
}
