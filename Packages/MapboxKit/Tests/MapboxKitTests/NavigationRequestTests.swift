import MapboxDirections
import OnsarjDomain
import Testing

@testable import NavigationEngine

/// Plandan navigasyon girdisi ve SDK talimatından manevra türü.
@Suite("Navigasyon girdisi")
struct NavigationRequestTests {
    private static let origin = GeoCoordinate(latitude: 36.88, longitude: 30.70)
    private static let station = Station(
        id: Station.ID("st_1"), name: "Trugo Konya", network: nil,
        coordinate: GeoCoordinate(latitude: 37.87, longitude: 32.48), availability: .available)
    private static let destination = RoutePoint(
        kind: .place(name: "Gaziantep", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.07, longitude: 37.38)))

    private static func stop(_ id: String, _ kind: RoutePlanStop.Kind, _ coordinate: GeoCoordinate) -> RoutePlanStop {
        RoutePlanStop(
            id: RoutePlanStop.ID(id), kind: kind, coordinate: coordinate, arrivalTime: nil, departureTime: nil,
            arrivalBatteryPercent: nil, departureBatteryPercent: nil, charging: nil, legToNext: nil)
    }

    private static func plan(_ stops: [RoutePlanStop]) -> RoutePlan {
        RoutePlan(
            id: RoutePlan.ID("plan_1"), label: .recommended, totalDurationMinutes: 600, drivingMinutes: 500,
            chargingMinutes: 100, distanceKm: 620, energyKwh: 110, geometry: [], deltaMinutes: nil, advantage: nil,
            stops: stops)
    }

    @Test("Başlangıç dışındaki duraklar sırayla; şarj durağı istasyonunu taşır")
    func stops() throws {
        let request = try #require(
            NavigationRequest(
                plan: Self.plan([
                    Self.stop("o", .origin, Self.origin),
                    Self.stop("c", .charge(Self.station), Self.station.coordinate),
                    Self.stop("d", .destination(Self.destination), GeoCoordinate(latitude: 37.07, longitude: 37.38)),
                ])))
        #expect(request.origin == Self.origin)
        #expect(request.stops.map(\.name) == ["Trugo Konya", "Gaziantep"])
        #expect(request.stops.map(\.isCharge) == [true, false])
        #expect(request.remaining(fromStop: 1).map(\.name) == ["Gaziantep"])
        #expect(request.remaining(fromStop: 9).map(\.name) == ["Gaziantep"])
    }

    @Test("Durak işaretleri: ara duraklar geçilmemişler arasında sırayla numaralanır; şarj durağı numarasız, hedef yok")
    func stopMarkers() throws {
        func waypoint(_ name: String, _ latitude: Double) -> RoutePlanStop {
            let coordinate = GeoCoordinate(latitude: latitude, longitude: 31)
            let point = RoutePoint(kind: .place(name: name, subtitle: nil, coordinate: coordinate))
            return Self.stop(name, .waypoint(point), coordinate)
        }
        let request = try #require(
            NavigationRequest(
                plan: Self.plan([
                    Self.stop("o", .origin, Self.origin),
                    waypoint("Karaman", 37.1),
                    Self.stop("c", .charge(Self.station), Self.station.coordinate),
                    waypoint("Niğde", 37.9),
                    Self.stop("d", .destination(Self.destination), GeoCoordinate(latitude: 37.07, longitude: 37.38)),
                ])))
        let all = request.stopMarkers(fromStop: 0)
        #expect(all.map(\.kind) == [.waypoint(number: 1), .charge, .waypoint(number: 2)])
        #expect(all.map(\.stopIndex) == [0, 1, 2])
        #expect(all.last?.coordinate == GeoCoordinate(latitude: 37.9, longitude: 31))
        let afterFirst = request.stopMarkers(fromStop: 1)
        #expect(afterFirst.map(\.kind) == [.charge, .waypoint(number: 1)])
        #expect(afterFirst.map(\.stopIndex) == [1, 2])
        #expect(request.stopMarkers(fromStop: 3).isEmpty)
    }

    @Test("Başlangıcı ya da hedefi olmayan plandan girdi çıkmaz")
    func invalid() {
        #expect(NavigationRequest(plan: Self.plan([Self.stop("o", .origin, Self.origin)])) == nil)
        let noOrigin = Self.plan([
            Self.stop("d", .destination(Self.destination), GeoCoordinate(latitude: 37.07, longitude: 37.38))
        ])
        #expect(NavigationRequest(plan: noOrigin) == nil)
    }

    @Test(
        "Manevra türü",
        arguments: [
            (ManeuverType?.some(.arrive), ManeuverDirection?.some(.left), NavigationManeuver.Kind.arrive),
            (.takeRoundabout, .right, .roundabout),
            (.takeOffRamp, .slightLeft, .exitLeft),
            (.takeOffRamp, .right, .exitRight),
            (.turn, .sharpRight, .sharpRight),
            (.turn, .uTurn, .uTurn),
            (nil, nil, .straight),
        ])
    func maneuver(type: ManeuverType?, direction: ManeuverDirection?, kind: NavigationManeuver.Kind) {
        #expect(ManeuverMapper.kind(type: type, direction: direction) == kind)
    }
}
