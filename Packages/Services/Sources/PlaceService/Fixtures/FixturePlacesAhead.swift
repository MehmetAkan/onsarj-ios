// Geçici veri (K-23, K-26): UI testleri ve `-onsarjBackend fixture` için. Yanıtlar sözleşmedeki `PlacesAhead`
// şemasındadır; adlar ve mesafeler ÖRNEKTİR.
#if DEBUG
import Foundation
import Networking
import OnsarjDomain

/// `GET /journeys/{id}/places-ahead` fixture'ı. Fixture rotanın çizgisini bilmez: örnek yerler konumun çevresinde
/// (`FixtureCategoryPlaces.samples`) döner, rota boyunca mesafe kuş uçuşunun 1,2 katı, rotaya uzaklık örnek
/// değerlerdir (biri 300 m'nin dışında, haritada soluk gösterilir). `route_basis.plan_id` yolculuğun etkin planıdır.
/// Bilinmeyen yolculuk `404`; `category` yoksa ya da tanınmıyorsa, koordinat eksik veya sınır dışıysa
/// `422 validation_failed`. Bitmiş yolculuk, `off_route` ve `plan_unavailable` taklit edilmez. `pharmacy` boş döner.
public enum FixturePlacesAhead {
    private static let offsets: [Double] = [40, 160, 900]
    private static let alongFactor = 1.2

    /// - Parameter activePlan: Yolculuğun etkin plan kimliği; yolculuk yoksa ya da bittiyse `nil`.
    public static func routes(
        activePlan: @escaping @Sendable (String) async -> String?
    ) -> [FixtureTransport.Route] {
        [
            FixtureTransport.Route(.get, PlaceRequests.placesAheadPath) { request in
                await respond(to: request, activePlan: activePlan)
            }
        ]
    }

    static func respond(
        to request: URLRequest, activePlan: @Sendable (String) async -> String?
    ) async -> FixtureTransport.Response {
        let segments = FixtureTransport.pathSegments(of: request)
        guard segments.count >= 2, let planID = await activePlan(segments[segments.count - 2]) else {
            return .error(404, code: "not_found")
        }
        let query = FixturePlaceBackend.query(of: request)
        guard let category = query["category"].flatMap(PlaceCategory.init(rawValue:)),
            let longitude = query["longitude"].flatMap(Double.init),
            let latitude = query["latitude"].flatMap(Double.init),
            (-90...90).contains(latitude), (-180...180).contains(longitude)
        else { return .error(422, code: "validation_failed") }
        let location = GeoCoordinate(latitude: latitude, longitude: longitude)
        let places = zip(FixtureCategoryPlaces.samples(of: category, around: location), offsets)
            .map { sample, offset in
                PlaceAheadDTO(
                    id: sample.id, name: sample.name, address: sample.address, category: category.id, brand: nil,
                    longitude: sample.coordinate.longitude, latitude: sample.coordinate.latitude,
                    distanceAlongRouteMeters: GeoDistance.kilometers(from: location, to: sample.coordinate) * 1_000
                        * alongFactor,
                    routeOffsetMeters: offset)
            }
        let body = PlacesAheadDTO(
            places: places.sorted { ($0.distanceAlongRouteMeters ?? 0) < ($1.distanceAlongRouteMeters ?? 0) },
            routeBasis: PlacesAheadDTO.RouteBasis(planID: planID, searchedUntilMeters: 100_000))
        guard let data = try? APIJSON.encoder().encode(body) else { return .error(500, code: "internal_error") }
        return FixtureTransport.Response(status: 200, body: data)
    }
}
#endif
