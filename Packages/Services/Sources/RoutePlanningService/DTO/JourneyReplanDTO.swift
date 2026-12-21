import Foundation
import OnsarjDomain

/// `POST /journeys/{id}/replans` gövdesi (`Docs/Backend/journeys.md`).
struct JourneyReplanDTO: Codable, Equatable {
    static let path = "/journeys/{id}/replans"
    /// Sözleşmedeki ara nokta sınırı.
    static let maximumViaCount = 5

    let longitude: Double
    let latitude: Double
    /// Güncel batarya, 0…1.
    let socFraction: Double
    /// Henüz geçilmemiş zorunlu ara noktalar.
    let via: [WaypointDTO]?

    enum CodingKeys: String, CodingKey {
        case longitude, latitude, via
        case socFraction = "soc_fraction"
    }

    init(longitude: Double, latitude: Double, socFraction: Double, via: [WaypointDTO]?) {
        self.longitude = longitude
        self.latitude = latitude
        self.socFraction = socFraction
        self.via = via
    }

    init(_ request: JourneyReplanRequest) {
        let via = request.via.prefix(Self.maximumViaCount).map(Self.waypoint(_:))
        self.init(
            longitude: request.position.longitude, latitude: request.position.latitude,
            socFraction: Double(request.battery.percent) / 100, via: via.isEmpty ? nil : Array(via))
    }

    private static func waypoint(_ point: JourneyReplanRequest.Waypoint) -> WaypointDTO {
        WaypointDTO(longitude: point.coordinate.longitude, latitude: point.coordinate.latitude, name: point.name)
    }
}
