// Şemalar: `Plan`, `PlanRequest`, `PlanFailure`, `PlanResult`, `PlanAlternative`, `PlanSummary`, `PlanComparison`,
// `RoutePoint`, `PlanLeg`, `ChargeStop`, `PlanWarning` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import StationDTO

/// `Plan`: `POST /plans` (`202`) ve `GET /plans/{id}` yanıtı. Alanlar isteğe bağlı çözülür; eksik alan eşlemede
/// (`RoutePlanMapper`) yakalanır. `request`'in yalnızca aracı, tercihleri ve kısıtları çözülür; `journey_id` ve zaman
/// damgaları iOS'ta kullanılmaz.
struct PlanDTO: Codable {
    let id: String?
    /// `PlanStatus`: `queued | running | succeeded | failed | cancelled`.
    let status: String?
    /// `Feasibility`; iş bitmeden `null`.
    let feasibility: String?
    /// Yalnızca `status: failed` olduğunda dolu.
    let failure: PlanFailureDTO?
    /// Önerilen plan (`label: recommended`); iş bitmeden `null`.
    let result: PlanResultDTO?
    /// Gerçek bir avantajı olan en çok iki alternatif; her biri kendi `plan_id`'siyle.
    let alternatives: [PlanResultDTO]?
    /// Alternatif planda önerilen planın kimliği; önerilende `null`.
    let parentPlanID: String?
    /// Planın çözümlenmiş girdisi; alternatifler de aynı girdiyle hesaplanmıştır.
    let request: PlanRequestDTO?

    enum CodingKeys: String, CodingKey {
        case id, status, feasibility, failure, result, alternatives, request
        case parentPlanID = "parent_plan_id"
    }

    init(
        id: String?,
        status: String?,
        feasibility: String?,
        failure: PlanFailureDTO?,
        result: PlanResultDTO?,
        alternatives: [PlanResultDTO]?,
        parentPlanID: String?,
        request: PlanRequestDTO? = nil
    ) {
        self.id = id
        self.status = status
        self.feasibility = feasibility
        self.failure = failure
        self.result = result
        self.alternatives = alternatives
        self.parentPlanID = parentPlanID
        self.request = request
    }

    static let queued = "queued"
    static let running = "running"
    static let succeeded = "succeeded"
    static let failed = "failed"
    static let cancelled = "cancelled"
    static let feasible = "feasible"
}

/// `PlanRequest`: planın çözümlenmiş girdisi. Yalnızca yolda yeniden kullanılan alanlar (araç, tercihler, kısıtlar)
/// çözülür.
struct PlanRequestDTO: Codable {
    /// Garajdaki araç; plan katalog aracıyla yapıldıysa yok.
    let userVehicleID: String?
    let preferences: UserRoutePreferencesDTO?
    let constraints: PlanConstraintsDTO?

    enum CodingKeys: String, CodingKey {
        case preferences, constraints
        case userVehicleID = "user_vehicle_id"
    }

    init(userVehicleID: String?, preferences: UserRoutePreferencesDTO?, constraints: PlanConstraintsDTO? = nil) {
        self.userVehicleID = userVehicleID
        self.preferences = preferences
        self.constraints = constraints
    }
}

/// `PlanFailure`: başarısız işin sebebi.
struct PlanFailureDTO: Codable {
    /// `timeout | internal_error | provider_unavailable`.
    let reason: String?
    /// `true` ise aynı istekle yeniden denemek sonuç verebilir.
    let retryable: Bool?
}

/// `PlanResult` ve `PlanAlternative`: planın sonucu. Alternatifte `planID` (`plan_id`) dolu, önerilende `nil`.
struct PlanResultDTO: Codable {
    let planID: String?
    /// `recommended | fastest | fewest_stops`; tanınmayan değer istemcide etiketsizdir.
    let label: String?
    /// Yalnızca alternatiflerde dolu.
    let comparison: PlanComparisonDTO?
    let summary: PlanSummaryDTO?
    /// Nihai rotanın sıralı noktaları; şarj durakları dahil.
    let waypoints: [RoutePointDTO]?
    /// `legs[i]`, `waypoints[i]` → `waypoints[i+1]`.
    let legs: [PlanLegDTO]?
    let chargeStops: [ChargeStopDTO]?
    /// `?geometry=none` ile `null`.
    let geometry: LineStringDTO?
    let warnings: [PlanWarningDTO]?

    enum CodingKeys: String, CodingKey {
        case label, comparison, summary, waypoints, legs, geometry, warnings
        case planID = "plan_id"
        case chargeStops = "charge_stops"
    }
}

/// `PlanSummary`: süreler saniye, mesafe metre, enerji Wh.
struct PlanSummaryDTO: Codable {
    let distanceM: Double?
    let driveDurationS: Double?
    let chargeDurationS: Double?
    let totalDurationS: Double?
    let driveEnergyWh: Double?

    enum CodingKeys: String, CodingKey {
        case distanceM = "distance_m"
        case driveDurationS = "drive_duration_s"
        case chargeDurationS = "charge_duration_s"
        case totalDurationS = "total_duration_s"
        case driveEnergyWh = "drive_energy_wh"
    }
}

/// `PlanComparison`: önerilen plana göre farklar.
struct PlanComparisonDTO: Codable {
    let deltaDurationS: Double?
    /// `faster | fewer_stops | energy_saving`; yoksa veya tanınmıyorsa istemcide `nil`.
    let advantage: String?

    enum CodingKeys: String, CodingKey {
        case advantage
        case deltaDurationS = "delta_duration_s"
    }
}

/// `RoutePoint`: planın bir noktası.
struct RoutePointDTO: Codable {
    static let origin = "origin"
    static let via = "via"
    static let chargeStop = "charge_stop"
    static let destination = "destination"

    /// `origin | via | charge_stop | destination`.
    let kind: String?
    let longitude: Double?
    let latitude: Double?
    /// İstekteki ad ya da istasyon adı; verilmediyse `null`.
    let name: String?
    let stationID: String?
    /// Varış (UTC); başlangıçta `null`.
    let eta: String?
    /// Ayrılış (UTC); hedefte `null`.
    let etd: String?

    enum CodingKeys: String, CodingKey {
        case kind, longitude, latitude, name, eta, etd
        case stationID = "station_id"
    }
}

/// `PlanLeg`: ardışık iki nokta arasındaki sürüş.
struct PlanLegDTO: Codable {
    let fromIndex: Int?
    let toIndex: Int?
    let distanceM: Double?
    let durationS: Double?
    let startSocFraction: Double?
    let endSocFraction: Double?

    enum CodingKeys: String, CodingKey {
        case fromIndex = "from_index"
        case toIndex = "to_index"
        case distanceM = "distance_m"
        case durationS = "duration_s"
        case startSocFraction = "start_soc_fraction"
        case endSocFraction = "end_soc_fraction"
    }
}

/// `ChargeStop`: şarj durağı. `station` istasyon yayından kalktıysa `null`; o zaman istasyon durağın kendi
/// alanlarından kurulur.
struct ChargeStopDTO: Codable {
    let waypointIndex: Int?
    let stationID: String?
    let stationName: String?
    let networkID: String?
    let networkName: String?
    let longitude: Double?
    let latitude: Double?
    /// Bu araç için azami şarj gücü.
    let powerKw: Double?
    let arriveSocFraction: Double?
    let departSocFraction: Double?
    let chargeDurationS: Double?
    let station: StationSummaryDTO?

    enum CodingKeys: String, CodingKey {
        case longitude, latitude, station
        case waypointIndex = "waypoint_index"
        case stationID = "station_id"
        case stationName = "station_name"
        case networkID = "network_id"
        case networkName = "network_name"
        case powerKw = "power_kw"
        case arriveSocFraction = "arrive_soc_fraction"
        case departSocFraction = "depart_soc_fraction"
        case chargeDurationS = "charge_duration_s"
    }
}

/// `PlanWarning`: sonucun varsayımları ve sınırları; istemci metni `code` ile seçer, `message` kullanılmaz.
/// `reason` ve `waypoint_index` yalnızca `no_road_route` uyarısında doludur.
struct PlanWarningDTO: Codable {
    let code: String?
    /// `too_far_from_road | outside_service_area | no_road_connection`; yeni değer eklenebilir.
    let reason: String?
    /// Sorunlu noktanın sırası (0 başlangıç, ardından `via`, en sonda hedef).
    let waypointIndex: Int?

    enum CodingKeys: String, CodingKey {
        case code, reason
        case waypointIndex = "waypoint_index"
    }

    init(code: String?, reason: String? = nil, waypointIndex: Int? = nil) {
        self.code = code
        self.reason = reason
        self.waypointIndex = waypointIndex
    }
}
