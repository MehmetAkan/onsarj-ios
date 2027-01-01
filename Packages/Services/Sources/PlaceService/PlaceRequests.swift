import Foundation
import Networking
import OnsarjDomain

/// Yer araması uç noktaları (`Docs/Backend/onsarj-api.json`, "Yerler"). Oturumun token'ıyla gider; dil
/// `Accept-Language` ile (`APIClient`).
enum PlaceRequests {
    /// `GET /places/suggest?q=&session_token=&longitude=&latitude=` → `200 { places }`, koordinatsız.
    static func suggest(_ query: String, sessionToken: UUID, near: GeoCoordinate?) -> APIRequest<PlaceListDTO> {
        var items = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "session_token", value: sessionToken.uuidString.lowercased()),
        ]
        if let near {
            items.append(URLQueryItem(name: "longitude", value: number(near.longitude)))
            items.append(URLQueryItem(name: "latitude", value: number(near.latitude)))
        }
        return APIRequest(method: .get, path: "/places/suggest", query: items)
    }

    /// `GET /places/retrieve/{id}?session_token=` → `200 Place`, koordinatlı.
    static func retrieve(_ id: PlaceSuggestion.ID, sessionToken: UUID) -> APIRequest<PlaceDTO> {
        APIRequest(
            method: .get, path: "/places/retrieve/{id}", pathParameters: ["id": id.rawValue],
            query: [URLQueryItem(name: "session_token", value: sessionToken.uuidString.lowercased())])
    }

    /// `GET /places/categories/{category}?longitude=&latitude=&limit=` → `200 { places }`, koordinatlı ve mesafeli.
    /// Oturum belirteci yok.
    static func category(_ category: PlaceCategory, near center: GeoCoordinate) -> APIRequest<PlaceListDTO> {
        APIRequest(
            method: .get, path: "/places/categories/{category}", pathParameters: ["category": category.id],
            query: [
                URLQueryItem(name: "longitude", value: number(center.longitude)),
                URLQueryItem(name: "latitude", value: number(center.latitude)),
                URLQueryItem(name: "limit", value: String(categoryLimit)),
            ])
    }

    /// Kategori listesinde istenen en çok yer (sözleşme sınırı 25).
    static let categoryLimit = 25

    static let placesAheadPath = "/journeys/{id}/places-ahead"

    /// `GET /journeys/{id}/places-ahead?category=&longitude=&latitude=&limit=` → `200 PlacesAhead`. Mesafe ve sapma
    /// sınırı sözleşmedeki varsayılanlarla (100 km, 5 dk) gönderilmez.
    static func placesAhead(
        _ category: PlaceCategory, aheadOf location: GeoCoordinate, on journey: Journey.ID
    ) -> APIRequest<PlacesAheadDTO> {
        APIRequest(
            method: .get, path: placesAheadPath, pathParameters: ["id": journey.rawValue],
            query: [
                URLQueryItem(name: "category", value: category.id),
                URLQueryItem(name: "longitude", value: number(location.longitude)),
                URLQueryItem(name: "latitude", value: number(location.latitude)),
                URLQueryItem(name: "limit", value: String(categoryLimit)),
            ])
    }

    /// `GET /places/reverse?longitude=&latitude=` → `200 Place`: koordinata en yakın adres. Oturum belirteci yok.
    static func reverse(_ coordinate: GeoCoordinate) -> APIRequest<PlaceDTO> {
        APIRequest(
            method: .get, path: "/places/reverse",
            query: [
                URLQueryItem(name: "longitude", value: number(coordinate.longitude)),
                URLQueryItem(name: "latitude", value: number(coordinate.latitude)),
            ])
    }

    /// `GET /places/details?longitude=&latitude=&name=` → `200 PlaceDetails`; eşleşme yoksa `404`. Ad en çok 200
    /// karakter gönderilir (sözleşme sınırı).
    static func details(name: String, coordinate: GeoCoordinate) -> APIRequest<PlaceDetailsDTO> {
        APIRequest(
            method: .get, path: "/places/details",
            query: [
                URLQueryItem(name: "longitude", value: number(coordinate.longitude)),
                URLQueryItem(name: "latitude", value: number(coordinate.latitude)),
                URLQueryItem(name: "name", value: String(name.prefix(200))),
            ])
    }

    /// Yerelden bağımsız, en çok 6 ondalık (~10 cm).
    static func number(_ value: Double) -> String {
        value.formatted(
            .number.precision(.fractionLength(0...6)).grouping(.never).locale(Locale(identifier: "en_US_POSIX")))
    }
}
