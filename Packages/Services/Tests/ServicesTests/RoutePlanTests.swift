import Foundation
import OnsarjDomain
import Testing

@testable import RoutePlanningService

@Suite("Plan: istek ve yanıt eşlemesi")
struct RoutePlanMappingTests {
    private static let points = [
        RoutePoint(kind: .currentLocation),
        RoutePoint(
            kind: .place(name: "Karaman", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.18, longitude: 33.21))),
        RoutePoint(
            kind: .place(name: "Gaziantep", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.07, longitude: 37.38))
        ),
    ]

    private static let defaultCharge = """
        {"chargeMinutes": 21, "chargerPowerKw": 180, "availableCount": 3, "totalCount": 4,
         "amenities": AMENITIES, "rating": {"average": 4.4, "count": 37}}
        """

    private static func response(
        label: String = "recommended",
        advantage: String? = "energy_saving",
        amenities: String = #"["food", "spa"]"#,
        arrivalPercent: Int = 42,
        chargeBlock: String = defaultCharge,
        destinationIndex: Int = 2
    ) -> Data {
        let advantageJSON = advantage.map { "\"\($0)\"" } ?? "null"
        let charge = chargeBlock.replacingOccurrences(of: "AMENITIES", with: amenities)
        return Data(
            """
            {"plans": [{
              "id": "plan_1", "label": "\(label)", "totalDurationMinutes": 861, "drivingMinutes": 716,
              "chargingMinutes": 126, "distanceKm": 968.2, "energyKwh": 171.3, "deltaMinutes": -14,
              "advantage": \(advantageJSON),
              "geometry": {"type": "LineString", "coordinates": [[30.7, 36.9], [33.2, 37.2], [37.4, 37.1]]},
              "stops": \(stopsJSON(charge: charge, arrivalPercent: arrivalPercent, destinationIndex: destinationIndex))
            }]}
            """
            .utf8)
    }

    private static func stopsJSON(charge: String, arrivalPercent: Int, destinationIndex: Int) -> String {
        """
        [
            {"id": "s0", "type": "origin", "pointIndex": 0, "coordinate": {"latitude": 36.9, "longitude": 30.7},
             "arrivalTime": null, "departureTime": "2026-12-09T15:00:00+03:00", "arrivalBatteryPercent": null,
             "departureBatteryPercent": 80, "charge": null,
             "legToNext": {"durationMinutes": 95, "distanceKm": 120.4}},
            {"id": "s1", "type": "charge", "station": {"id": "st_050", "name": "ZES Manavgat Otogar",
             "availability": "busy",
             "network": {"id": "4e0c7a10-0000-4000-8000-000000000001", "name": "ZES", "logo_url": null},
             "coordinate": {"latitude": 36.787, "longitude": 31.443}},
             "coordinate": {"latitude": 36.787, "longitude": 31.443}, "arrivalTime": "2026-12-09T13:35:00Z",
             "departureTime": "2026-12-09T13:56:00Z", "arrivalBatteryPercent": \(arrivalPercent),
             "departureBatteryPercent": 80, "charge": \(charge),
             "legToNext": {"durationMinutes": 300, "distanceKm": 400}},
            {"id": "s2", "type": "waypoint", "pointIndex": 1, "coordinate": {"latitude": 37.18, "longitude": 33.21},
             "arrivalTime": "2026-12-09T18:56:00Z", "departureTime": "2026-12-09T18:56:00Z",
             "arrivalBatteryPercent": 30, "departureBatteryPercent": 30,
             "legToNext": {"durationMinutes": 200, "distanceKm": 400}},
            {"id": "s3", "type": "destination", "pointIndex": \(destinationIndex),
             "coordinate": {"latitude": 37.07, "longitude": 37.38}, "arrivalTime": "2026-12-10T01:21:00+03:00",
             "arrivalBatteryPercent": 10}
        ]
        """
    }

    private static func plans(_ data: Data) throws -> [RoutePlan] {
        try RoutePlanMapper.plans(from: JSONDecoder().decode(RoutePlanResponseDTO.self, from: data), points: points)
    }

    @Test("İstek gövdesi: noktalar, araç, profil, yüzde, saat dilimli kalkış ve tercihler")
    func requestBody() throws {
        let draft = try #require(RouteDraft(points: Self.points))
        let request = RoutePlanRequest(
            draft: draft, currentLocation: GeoCoordinate(latitude: 36.88, longitude: 30.70),
            vehicleID: Vehicle.ID("veh_1"),
            drivingProfileID: DrivingProfile.ID("prof_1"), startBattery: BatteryLevel(percent: 80),
            preferences: RoutePreferences(chargeStops: .fewer, avoid: [.tolls]),
            departureTime: Date(timeIntervalSince1970: 1_796_817_600))
        let istanbul = try #require(TimeZone(identifier: "Europe/Istanbul"))
        let dto = try #require(RoutePlanRequestDTO(request, timeZone: istanbul))
        #expect(RoutePlanRequestDTO.path == "/routes/plan")
        #expect(dto.points.map(\.type) == ["currentLocation", "place", "place"])
        #expect(dto.points[0].latitude == 36.88 && dto.points[0].name == nil)
        #expect(dto.points[1].name == "Karaman")
        #expect(dto.vehicleId == "veh_1" && dto.drivingProfileId == "prof_1" && dto.startBatteryPercent == 80)
        #expect(dto.departureTime == "2026-12-09T15:00:00+03:00")
        #expect(dto.preferences?.chargeStops == "fewer" && dto.preferences?.avoid == ["tolls"])
        let withoutLocation = RoutePlanRequest(
            draft: draft, currentLocation: nil, vehicleID: Vehicle.ID("v"), drivingProfileID: DrivingProfile.ID("p"),
            startBattery: .initial, preferences: .default, departureTime: .now)
        #expect(RoutePlanRequestDTO(withoutLocation, timeZone: istanbul) == nil)
    }

    @Test("Yanıt eşlemesi: zamanlar, yüzdeler, duraklar, şarj bilgisi")
    func mapping() throws {
        let plan = try #require(try Self.plans(Self.response()).first)
        #expect(plan.label == .recommended && plan.advantage == .energySaving && plan.deltaMinutes == -14)
        #expect(plan.totalDurationMinutes == 861 && plan.distanceKm == 968.2 && plan.energyKwh == 171.3)
        #expect(plan.chargeStopCount == 1 && plan.geometry.count == 3)
        #expect(plan.stops[0].departureTime == RoutePlanTime.date(from: "2026-12-09T12:00:00Z"))
        #expect(plan.stops[1].arrivalTime == plan.stops[0].departureTime?.addingTimeInterval(95 * 60))
        #expect(plan.stops[1].arrivalBatteryPercent == 42 && plan.stops[1].departureBatteryPercent == 80)
        let charging = try #require(plan.stops[1].charging)
        #expect(charging.chargeMinutes == 21 && charging.chargerPowerKw == 180)
        #expect(charging.availableCount == 3 && charging.totalCount == 4)
        #expect(charging.amenities == [.food])
        #expect(charging.rating == RatingSummary(average: 4.4, count: 37))
        #expect(plan.stops[1].station?.availability == .unknown)
        #expect(plan.stops[2].kind == .waypoint(Self.points[1]))
        #expect(plan.stops[3].kind == .destination(Self.points[2]))
        #expect(
            plan.stops[3].legToNext == nil
                && plan.stops[0].legToNext == RouteLeg(durationMinutes: 95, distanceKm: 120.4))
    }

    @Test("Tanınmayan etiket ve avantaj nil olur")
    func unknownValues() throws {
        let plan = try #require(try Self.plans(Self.response(label: "cheapest", advantage: "scenic")).first)
        #expect(plan.label == nil && plan.advantage == nil)
        #expect(RoutePlanMapper.label(from: "fewest_stops") == .fewestStops)
        #expect(RoutePlanMapper.label(from: "fastest") == .fastest)
        #expect(RoutePlanMapper.advantage(from: "fewer_stops") == .fewerStops)
        #expect(RoutePlanMapper.advantage(from: "faster") == .faster)
        #expect(RoutePlanMapper.advantage(from: nil) == nil)
    }

    @Test("Geçersiz yanıt kullanılmaz: yüzde aralık dışı, şarjsız şarj durağı, olmayan nokta")
    func invalidResponses() {
        #expect(throws: RoutePlanError.unavailable) { try Self.plans(Self.response(arrivalPercent: 120)) }
        #expect(throws: RoutePlanError.unavailable) { try Self.plans(Self.response(chargeBlock: "null")) }
        #expect(throws: RoutePlanError.unavailable) { try Self.plans(Self.response(destinationIndex: 7)) }
        #expect(throws: RoutePlanError.unavailable) { try Self.plans(Data(#"{"plans": []}"#.utf8)) }
    }
}
