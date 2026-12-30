import Foundation
import OnsarjDomain
import Testing

@testable import RoutePlanningService

/// Sözleşme biçimindeki (`Plan`, `PlanResult`) örnek yanıtlar. Değerler örnektir.
enum PlanJSON {
    static let station = """
        {"id": "st_050", "name": "ZES Manavgat Otogar", "longitude": 31.443, "latitude": 36.787,
         "network_id": "4e0c7a10-0000-4000-8000-000000000001", "network_name": "ZES", "network_logo_url": null,
         "max_power_kw": 180, "connector_types": ["ccs2"], "evse_count": 4, "available_evse_count": 3,
         "amenities": ["food", "spa"], "rating": {"average": 4.4, "count": 37}, "status": "busy"}
        """

    static func chargeStops(station: String = station, arriveFraction: Double = 0.42) -> String {
        """
        [{"waypoint_index": 1, "station_id": "st_050", "station_name": "ZES Manavgat Otogar",
          "network_id": "4e0c7a10-0000-4000-8000-000000000001", "network_name": "ZES",
          "longitude": 31.443, "latitude": 36.787, "power_kw": 180, "arrive_soc_fraction": \(arriveFraction),
          "depart_soc_fraction": 0.8, "charge_duration_s": 1260, "station": \(station)}]
        """
    }

    static func waypoints(viaKind: String = "via") -> String {
        """
        [{"kind": "origin", "longitude": 30.7, "latitude": 36.9, "eta": null, "etd": "2026-12-09T12:00:00Z"},
         {"kind": "charge_stop", "longitude": 31.443, "latitude": 36.787, "station_id": "st_050",
          "eta": "2026-12-09T13:35:00Z", "etd": "2026-12-09T13:56:00Z"},
         {"kind": "\(viaKind)", "longitude": 33.21, "latitude": 37.18, "name": "Karaman",
          "eta": "2026-12-09T18:56:00Z", "etd": "2026-12-09T18:56:00Z"},
         {"kind": "destination", "longitude": 37.38, "latitude": 37.07, "name": "Gaziantep",
          "eta": "2026-12-09T22:21:00Z", "etd": null}]
        """
    }

    static let legs = """
        [{"from_index": 0, "to_index": 1, "distance_m": 120400, "duration_s": 5700,
          "start_soc_fraction": 0.8, "end_soc_fraction": 0.42},
         {"from_index": 1, "to_index": 2, "distance_m": 400000, "duration_s": 18000,
          "start_soc_fraction": 0.8, "end_soc_fraction": 0.3},
         {"from_index": 2, "to_index": 3, "distance_m": 400000, "duration_s": 12000,
          "start_soc_fraction": 0.3, "end_soc_fraction": 0.1}]
        """

    static func result(
        planID: String = "plan_1",
        label: String = "recommended",
        advantage: String = "energy_saving",
        waypoints: String = waypoints(),
        chargeStops: String = chargeStops(),
        legs: String = legs
    ) -> String {
        """
        {"plan_id": "\(planID)", "label": "\(label)",
         "comparison": {"delta_duration_s": -840, "advantage": "\(advantage)"},
         "summary": {"distance_m": 968200, "drive_duration_s": 42960, "charge_duration_s": 7560,
                     "total_duration_s": 51660, "drive_energy_wh": 171300},
         "waypoints": \(waypoints), "legs": \(legs), "charge_stops": \(chargeStops),
         "geometry": {"type": "LineString", "coordinates": [[30.7, 36.9], [33.2, 37.2], [37.4, 37.1]]},
         "warnings": [{"code": "live_availability_unknown"}, {"code": "future_code"}]}
        """
    }

    static func plan(
        status: String = "succeeded",
        feasibility: String = "feasible",
        result: String = result(),
        alternatives: [String] = []
    ) -> Data {
        Data(
            """
            {"id": "plan_1", "status": "\(status)", "feasibility": "\(feasibility)", "result": \(result),
             "alternatives": [\(alternatives.joined(separator: ","))]}
            """
            .utf8)
    }

    static func infeasible(_ feasibility: String, warning: String?) -> Data {
        let warnings = warning.map { #"[{"code": "\#($0)"}]"# } ?? "[]"
        return Data(
            """
            {"id": "plan_9", "status": "succeeded", "feasibility": "\(feasibility)",
             "result": {"plan_id": "plan_9", "warnings": \(warnings)}}
            """
            .utf8)
    }
}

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

    private static func plans(_ data: Data) throws -> [RoutePlan] {
        try RoutePlanMapper.plans(from: JSONDecoder().decode(PlanDTO.self, from: data), points: points)
    }

    @Test("İstek gövdesi: noktalar, araç, kesir, UTC kalkış, tercihler ve kısıtlar")
    func requestBody() throws {
        let draft = try #require(RouteDraft(points: Self.points))
        let request = RoutePlanRequest(
            draft: draft, currentLocation: GeoCoordinate(latitude: 36.88, longitude: 30.70),
            vehicleID: Vehicle.ID("veh_1"),
            drivingProfileID: DrivingProfile.ID("prof_1"), startBattery: BatteryLevel(percent: 80),
            preferences: RoutePreferences(chargeStops: .fewer, avoid: [.tolls]),
            departureTime: Date(timeIntervalSince1970: 1_796_817_600))
        let dto = try #require(PlanCreateDTO(request))
        #expect(PlanCreateDTO.path == "/plans")
        #expect(dto.origin?.latitude == 36.88 && dto.origin?.name == nil)
        #expect(dto.via.map(\.name) == ["Karaman"] && dto.destination?.name == "Gaziantep")
        #expect(dto.userVehicleID == "veh_1" && dto.startSocFraction == 0.8)
        #expect(dto.drivingProfileID == "prof_1")
        #expect(dto.departureTime == "2026-12-09T12:00:00Z")
        #expect(dto.preferences?.chargeStops == "fewer" && dto.preferences?.avoid == ["tolls"])
        #expect(dto.constraints?.sameSideOnly == false)
        let json = try #require(String(bytes: try JSONEncoder().encode(dto), encoding: .utf8))
        #expect(json.contains("\"user_vehicle_id\"") && json.contains("\"start_soc_fraction\""))
        #expect(json.contains("\"driving_profile_id\":\"prof_1\""))
        let withoutLocation = RoutePlanRequest(
            draft: draft, currentLocation: nil, vehicleID: Vehicle.ID("v"), drivingProfileID: DrivingProfile.ID("p"),
            startBattery: .initial, preferences: .default, departureTime: .now)
        #expect(PlanCreateDTO(withoutLocation) == nil)
    }

    @Test("Yanıt eşlemesi: birimler, zamanlar, yüzdeler, duraklar, şarj bilgisi, uyarılar")
    func mapping() throws {
        let plan = try #require(try Self.plans(PlanJSON.plan()).first)
        #expect(plan.id == RoutePlan.ID("plan_1") && plan.label == .recommended && plan.advantage == .energySaving)
        #expect(plan.deltaMinutes == -14 && plan.totalDurationMinutes == 861 && plan.drivingMinutes == 716)
        #expect(plan.chargingMinutes == 126 && plan.distanceKm == 968.2 && plan.energyKwh == 171.3)
        #expect(plan.chargeStopCount == 1 && plan.geometry.count == 3)
        #expect(plan.warnings == [.liveAvailabilityUnknown])
        #expect(plan.stops.map(\.id.rawValue) == ["plan_1_0", "plan_1_1", "plan_1_2", "plan_1_3"])
        #expect(plan.stops[0].departureTime == PlanTime.date(from: "2026-12-09T12:00:00Z"))
        #expect(plan.stops[1].arrivalTime == plan.stops[0].departureTime?.addingTimeInterval(95 * 60))
        #expect(plan.stops[1].arrivalBatteryPercent == 42 && plan.stops[1].departureBatteryPercent == 80)
        #expect(plan.stops[2].arrivalBatteryPercent == 30 && plan.stops[3].arrivalBatteryPercent == 10)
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

    @Test("Alternatifler kendi plan kimliğiyle gelir; en çok iki tanesi alınır")
    func alternatives() throws {
        let alternatives = (2...4).map { PlanJSON.result(planID: "plan_\($0)", label: "fastest") }
        let plans = try Self.plans(PlanJSON.plan(alternatives: alternatives))
        #expect(plans.map(\.id.rawValue) == ["plan_1", "plan_2", "plan_3"])
        #expect(plans[1].label == .fastest && plans[1].stops[0].id.rawValue == "plan_2_0")
        #expect(throws: RoutePlanError.unavailable) {
            try Self.plans(PlanJSON.plan(alternatives: [PlanJSON.result(planID: "")]))
        }
    }

    @Test("İstasyon özeti yoksa durak kendi alanlarından kurulur, ünite sayısı bilinmez")
    func missingStationSummary() throws {
        let result = PlanJSON.result(chargeStops: PlanJSON.chargeStops(station: "null"))
        let plan = try #require(try Self.plans(PlanJSON.plan(result: result)).first)
        let station = try #require(plan.stops[1].station)
        #expect(station.id == Station.ID("st_050") && station.name == "ZES Manavgat Otogar")
        #expect(station.availability == .unknown && plan.stops[1].charging?.totalCount == 0)
    }

    @Test("Tanınmayan etiket ve avantaj nil olur")
    func unknownValues() throws {
        let result = PlanJSON.result(label: "cheapest", advantage: "scenic")
        let plan = try #require(try Self.plans(PlanJSON.plan(result: result)).first)
        #expect(plan.label == nil && plan.advantage == nil)
        #expect(RoutePlanMapper.label(from: "fewest_stops") == .fewestStops)
        #expect(RoutePlanMapper.label(from: "fastest") == .fastest)
        #expect(RoutePlanMapper.advantage(from: "fewer_stops") == .fewerStops)
        #expect(RoutePlanMapper.advantage(from: "faster") == .faster)
        #expect(RoutePlanMapper.advantage(from: nil) == nil)
    }

    @Test("Plan çıkmayan iş: yol yok noRoute, menzil unreachable, bütçe yeniden denenir, diğeri unavailable")
    func infeasible() {
        #expect(throws: RoutePlanError.noRoute(NoRoadRoute())) {
            try Self.plans(PlanJSON.infeasible("no_feasible_plan_found", warning: "no_road_route"))
        }
        #expect(throws: RoutePlanError.unreachable) {
            try Self.plans(PlanJSON.infeasible("no_feasible_plan_found", warning: "no_reachable_charger"))
        }
        #expect(throws: RoutePlanError.unreachable) {
            try Self.plans(PlanJSON.infeasible("no_feasible_plan_found", warning: nil))
        }
        #expect(throws: RoutePlanError.failed(retryable: true)) {
            try Self.plans(PlanJSON.infeasible("search_budget_exhausted", warning: nil))
        }
        #expect(throws: RoutePlanError.failed(retryable: true)) {
            try Self.plans(PlanJSON.infeasible("search_budget_exhausted", warning: "no_road_route"))
        }
        #expect(throws: RoutePlanError.unavailable) {
            try Self.plans(PlanJSON.infeasible("invalid_input", warning: nil))
        }
        #expect(throws: RoutePlanError.unavailable) { try Self.plans(PlanJSON.plan(status: "failed")) }
    }

    @Test("Karayolu yok: neden ve sorunlu nokta okunur; tanınmayan neden ve negatif sıra bilinmiyor sayılır")
    func noRoadRouteDetail() {
        let detail = PlanWarningDTO(code: "no_road_route", reason: "outside_service_area", waypointIndex: 2)
        #expect(
            RoutePlanMapper.noRoadRoute(from: [PlanWarningDTO(code: "slow_chargers_used"), detail])
                == NoRoadRoute(reason: .outsideServiceArea, pointIndex: 2))
        let unknown = PlanWarningDTO(code: "no_road_route", reason: "ferry_only", waypointIndex: -1)
        #expect(RoutePlanMapper.noRoadRoute(from: [unknown]) == NoRoadRoute())
        #expect(RoutePlanMapper.noRoadRoute(from: [PlanWarningDTO(code: "no_reachable_charger")]) == nil)
        #expect(RoutePlanMapper.noRoadRoute(from: nil) == nil)
    }

    @Test("Plan çıkmayan işin günlük satırı: kimlik, feasibility ve uyarı kodları; nokta ve konum yok")
    func infeasibilitySummary() throws {
        let dto = try JSONDecoder()
            .decode(
                PlanDTO.self, from: PlanJSON.infeasible("no_feasible_plan_found", warning: "no_road_route"))
        #expect(
            RoutePlanMapper.infeasibilitySummary(of: dto)
                == "Plan çıkmadı: plan_9 · no_feasible_plan_found · uyarılar: no_road_route")
        let empty = try JSONDecoder()
            .decode(
                PlanDTO.self, from: PlanJSON.infeasible("search_budget_exhausted", warning: nil))
        #expect(
            RoutePlanMapper.infeasibilitySummary(of: empty)
                == "Plan çıkmadı: plan_9 · search_budget_exhausted · uyarılar: yok")
    }

    @Test("Geçersiz yanıt kullanılmaz: kesir aralık dışı, şarjsız şarj durağı, tutarsız nokta türü, eksik bacak")
    func invalidResponses() {
        let outOfRange = PlanJSON.result(chargeStops: PlanJSON.chargeStops(arriveFraction: 1.2))
        let withoutCharge = PlanJSON.result(chargeStops: "[]")
        let wrongKind = PlanJSON.result(waypoints: PlanJSON.waypoints(viaKind: "charge_stop"))
        let missingLeg = PlanJSON.result(legs: "[]")
        for result in [outOfRange, withoutCharge, wrongKind, missingLeg] {
            #expect(throws: RoutePlanError.unavailable) { try Self.plans(PlanJSON.plan(result: result)) }
        }
    }
}
