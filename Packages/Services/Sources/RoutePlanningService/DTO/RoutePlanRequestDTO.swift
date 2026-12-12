import Foundation
import OnsarjDomain

/// Plan isteği: `POST /routes/plan` gövdesi. Alanlar isteğe bağlı çözülür; eksik alan backend'in (ve
/// fixture'ın) doğrulamasında yakalanır.
struct RoutePlanRequestDTO: Codable, Equatable {
    static let path = "/routes/plan"

    /// Bir rota noktası. `type`: `currentLocation`, `place` veya `station`.
    struct Point: Codable, Equatable {
        static let currentLocationType = "currentLocation"
        static let placeType = "place"
        static let stationType = "station"

        let type: String?
        /// Yerin veya istasyonun adı; konumda `null`.
        let name: String?
        /// İstasyon noktasında istasyonun kimliği; diğerlerinde `null`.
        let stationId: String?
        let latitude: Double?
        let longitude: Double?
    }

    let points: [Point]
    let vehicleId: String?
    let drivingProfileId: String?
    let startBatteryPercent: Int?
    /// ISO 8601, saat dilimi farkıyla: `2026-12-09T15:00:00+03:00`.
    let departureTime: String?
    let preferences: RoutePreferencesDTO?
    /// Durak kısıtları; kısıt yoksa da gönderilir (boş listeler, `sameSideOnly: false`).
    let constraints: RoutePlanConstraintsDTO?

    init(
        points: [Point],
        vehicleId: String?,
        drivingProfileId: String?,
        startBatteryPercent: Int?,
        departureTime: String?,
        preferences: RoutePreferencesDTO?,
        constraints: RoutePlanConstraintsDTO?
    ) {
        self.points = points
        self.vehicleId = vehicleId
        self.drivingProfileId = drivingProfileId
        self.startBatteryPercent = startBatteryPercent
        self.departureTime = departureTime
        self.preferences = preferences
        self.constraints = constraints
    }

    /// Domain isteğinden gövde. "Benim konumum" koordinatı çözülemiyorsa `nil`: istek gönderilmez.
    init?(_ request: RoutePlanRequest, timeZone: TimeZone) {
        guard let coordinates = request.resolvedCoordinates else { return nil }
        self.init(
            points: zip(request.points, coordinates).map(Self.point),
            vehicleId: request.vehicleID.rawValue,
            drivingProfileId: request.drivingProfileID.rawValue,
            startBatteryPercent: request.startBatteryPercent,
            departureTime: RoutePlanTime.string(from: request.departureTime, timeZone: timeZone),
            preferences: RoutePreferencesDTO(request.preferences),
            constraints: RoutePlanConstraintsDTO(request.constraints)
        )
    }

    private static func point(_ point: RoutePoint, at coordinate: GeoCoordinate) -> Point {
        let make = { (type: String, name: String?, stationID: String?) in
            Point(
                type: type, name: name, stationId: stationID, latitude: coordinate.latitude,
                longitude: coordinate.longitude)
        }
        return switch point.kind {
        case .currentLocation: make(Point.currentLocationType, nil, nil)
        case .place(let name, _, _): make(Point.placeType, name, nil)
        case .station(let station): make(Point.stationType, station.name, station.id.rawValue)
        }
    }
}

/// Plan isteği ve yanıtındaki zamanların biçimi: ISO 8601, saniye hassasiyeti, saat dilimi farkıyla.
enum RoutePlanTime {
    static func string(from date: Date, timeZone: TimeZone) -> String {
        date.formatted(Date.ISO8601FormatStyle(timeZoneSeparator: .colon, timeZone: timeZone))
    }

    /// `Z` veya `+03:00` biçimli farkı kabul eder; çözülemezse `nil`.
    static func date(from string: String) -> Date? {
        try? Date(string, strategy: .iso8601)
    }
}
