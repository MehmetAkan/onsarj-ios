// Şemalar: `PlacesAhead`, `PlaceAhead` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import Foundation

/// `GET /journeys/{id}/places-ahead` yanıtı.
struct PlacesAheadDTO: Codable {
    struct RouteBasis: Codable {
        let planID: String?
        /// Konumdan itibaren aranan mesafe (m).
        let searchedUntilMeters: Double?

        enum CodingKeys: String, CodingKey {
            case planID = "plan_id"
            case searchedUntilMeters = "searched_until_m"
        }
    }

    let places: [PlaceAheadDTO]
    let routeBasis: RouteBasis?

    enum CodingKeys: String, CodingKey {
        case places
        case routeBasis = "route_basis"
    }
}

/// Rotadaki yer. `brand` ve `category` okunur ama Domain'e taşınmaz (ekran kullanmıyor).
struct PlaceAheadDTO: Codable {
    let id: String?
    let name: String?
    let address: String?
    let category: String?
    let brand: String?
    let longitude: Double?
    let latitude: Double?
    let distanceAlongRouteMeters: Double?
    let routeOffsetMeters: Double?

    enum CodingKeys: String, CodingKey {
        case id, name, address, category, brand, longitude, latitude
        case distanceAlongRouteMeters = "distance_along_route_m"
        case routeOffsetMeters = "route_offset_m"
    }
}
