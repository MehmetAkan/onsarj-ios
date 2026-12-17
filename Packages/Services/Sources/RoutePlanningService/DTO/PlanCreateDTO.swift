// Şemalar: `PlanCreate`, `Waypoint` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import Foundation
import OnsarjDomain

/// `POST /plans` gövdesi. Alanlar isteğe bağlı çözülür; eksik alan backend'in (ve fixture'ın) doğrulamasında
/// yakalanır. Rezerv, varış ve şarj tavanı gönderilmez: backend'in varsayılanları geçerlidir.
struct PlanCreateDTO: Codable, Equatable {
    static let path = "/plans"

    let origin: WaypointDTO?
    let destination: WaypointDTO?
    /// Sırası korunan ara noktalar.
    let via: [WaypointDTO]
    /// Garajdaki araç; backend aracın etkin sürüş profilini kullanır.
    let userVehicleID: String?
    /// Yola çıkıştaki batarya, 0…1.
    let startSocFraction: Double?
    /// UTC, saniye hassasiyeti.
    let departureTime: String?
    /// Kalıcı kaçınılan istasyonlar dahil; plan, kayıtlı tercihler yerine bunlarla yapılır.
    let preferences: UserRoutePreferencesDTO?
    let constraints: PlanConstraintsDTO?

    enum CodingKeys: String, CodingKey {
        case origin, destination, via, preferences, constraints
        case userVehicleID = "user_vehicle_id"
        case startSocFraction = "start_soc_fraction"
        case departureTime = "departure_time"
    }

    init(
        origin: WaypointDTO?,
        destination: WaypointDTO?,
        via: [WaypointDTO],
        userVehicleID: String?,
        startSocFraction: Double?,
        departureTime: String?,
        preferences: UserRoutePreferencesDTO?,
        constraints: PlanConstraintsDTO?
    ) {
        self.origin = origin
        self.destination = destination
        self.via = via
        self.userVehicleID = userVehicleID
        self.startSocFraction = startSocFraction
        self.departureTime = departureTime
        self.preferences = preferences
        self.constraints = constraints
    }

    /// Domain isteğinden gövde. "Benim konumum" koordinatı çözülemiyorsa ya da noktalar ikiden azsa `nil`: istek
    /// gönderilmez. Konum dışındaki noktalar adıyla gider; yanıtta ad yoksa istekteki ad kullanılır.
    init?(_ request: RoutePlanRequest) {
        guard let coordinates = request.resolvedCoordinates, coordinates.count >= 2 else { return nil }
        let waypoints = zip(request.points, coordinates)
            .map { point, coordinate in
                WaypointDTO(longitude: coordinate.longitude, latitude: coordinate.latitude, name: point.displayName)
            }
        self.init(
            origin: waypoints.first, destination: waypoints.last, via: Array(waypoints.dropFirst().dropLast()),
            userVehicleID: request.vehicleID.rawValue,
            startSocFraction: Double(request.startBatteryPercent) / 100,
            departureTime: PlanTime.string(from: request.departureTime),
            preferences: UserRoutePreferencesDTO(request.preferences, includingStations: true),
            constraints: PlanConstraintsDTO(request.constraints))
    }

    /// Noktalar sırayla: başlangıç, ara noktalar, hedef.
    var waypoints: [WaypointDTO?] {
        [origin] + via.map(Optional.some) + [destination]
    }
}

/// `Waypoint`: plan noktası. Ad yalnızca gösterim içindir, hesabı etkilemez.
struct WaypointDTO: Codable, Equatable {
    let longitude: Double?
    let latitude: Double?
    let name: String?

    /// Geçerli konum; eksik ya da aralık dışıysa `nil`.
    var coordinate: GeoCoordinate? {
        guard let latitude, let longitude else { return nil }
        let coordinate = GeoCoordinate(latitude: latitude, longitude: longitude)
        return coordinate.isValid ? coordinate : nil
    }
}

/// Plan isteği ve yanıtındaki zamanların biçimi: RFC 3339, saniye hassasiyeti.
enum PlanTime {
    /// UTC: `2026-12-09T12:00:00Z`.
    static func string(from date: Date) -> String {
        date.formatted(.iso8601)
    }

    /// `Z` veya `+03:00` biçimli farkı kabul eder; çözülemezse `nil`.
    static func date(from string: String) -> Date? {
        try? Date(string, strategy: .iso8601)
    }
}
