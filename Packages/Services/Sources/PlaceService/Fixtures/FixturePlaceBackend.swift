#if DEBUG
import Foundation
import Networking
import OnsarjDomain

/// `-onsarjBackend fixture` için `GET /places/suggest`, `GET /places/retrieve/{id}`, `GET /places/reverse`,
/// `GET /places/details` (`FixturePlaceDetails`) ve `GET /places/categories/{category}` (`FixtureCategoryPlaces`;
/// K-23, K-26): bir backend gibi davranır, yanıtlar sözleşmedeki `Place` şemasındadır. Gerçek depo
/// (`RemotePlaceSearch`) ve eşleme kodu böylece UI testlerinde de çalışır; internete çıkılmaz.
///
/// Doğrulama sözleşmedeki gibidir (`422 validation_failed`): `q` 2–200 karakter, `session_token` UUID. Öneriler adı
/// veya adresi sorguyu içeren yerlerdir (büyük-küçük harf ve aksan duyarsız); koordinat taşımaz, konum verildiyse kuş
/// uçuşu `distance_m` taşır. Bilinmeyen kimlik `404`. Ters geocoding, `reverseRadiusKm` içindeki en yakın adresi
/// (örnek mahalleler ve yerler) döner; yakında adres yoksa `404`, koordinat sınır dışıysa `422`. Adlar ve
/// koordinatlar ÖRNEKTİR (şehir merkezlerinin ve mahallelerin yaklaşık konumu).
public struct FixturePlaceBackend: Sendable {
    struct Entry: Sendable {
        let id: String
        let name: String
        let address: String
        let category: String
        let coordinate: GeoCoordinate
    }

    static let queryLength = 2...200

    static let entries = [
        Entry(
            id: "fixture-place-gaziantep", name: "Gaziantep", address: "Türkiye", category: "place",
            coordinate: GeoCoordinate(latitude: 37.0662, longitude: 37.3833)),
        Entry(
            id: "fixture-place-karaman", name: "Karaman", address: "Türkiye", category: "place",
            coordinate: GeoCoordinate(latitude: 37.1811, longitude: 33.2150)),
        Entry(
            id: "fixture-place-ankara", name: "Ankara", address: "Türkiye", category: "place",
            coordinate: GeoCoordinate(latitude: 39.9334, longitude: 32.8597)),
        Entry(
            id: "fixture-place-izmir", name: "İzmir", address: "Türkiye", category: "place",
            coordinate: GeoCoordinate(latitude: 38.4237, longitude: 27.1428)),
        Entry(
            id: "fixture-place-raw-coffe", name: "Raw Coffe", address: "Konyaaltı, Antalya, Türkiye",
            category: "cafe", coordinate: GeoCoordinate(latitude: 36.8735, longitude: 30.6390)),
    ]

    /// Ters geocoding için yalnızca adres olan örnek mahalleler; aramada önerilmezler.
    static let addresses = [
        Entry(
            id: "fixture-address-yenikoy", name: "Yeniköy Mahallesi", address: "Döşemealtı, Antalya, Türkiye",
            category: "address", coordinate: GeoCoordinate(latitude: 37.0345, longitude: 30.6104)),
        Entry(
            id: "fixture-address-meltem", name: "Meltem Mahallesi", address: "Muratpaşa, Antalya, Türkiye",
            category: "address", coordinate: GeoCoordinate(latitude: 36.8890, longitude: 30.6620)),
        Entry(
            id: "fixture-address-altinova", name: "Altınova Mahallesi", address: "Kepez, Antalya, Türkiye",
            category: "address", coordinate: GeoCoordinate(latitude: 36.9330, longitude: 30.8300)),
    ]

    /// Ters geocoding'in adres aradığı en büyük uzaklık.
    static let reverseRadiusKm = 25.0

    public init() {}

    public var routes: [FixtureTransport.Route] {
        [
            .init(.get, "/places/suggest") { self.suggest($0) },
            .init(.get, "/places/retrieve/{id}") { self.retrieve($0) },
            .init(.get, "/places/reverse") { self.reverse($0) },
            .init(.get, "/places/details") { FixturePlaceDetails.respond(to: Self.query(of: $0)) },
            .init(.get, "/places/categories/{category}") {
                FixtureCategoryPlaces.respond(to: $0, query: Self.query(of: $0))
            },
        ]
    }

    private func suggest(_ request: URLRequest) -> FixtureTransport.Response {
        let query = Self.query(of: request)
        guard let text = query["q"], Self.queryLength.contains(text.count), Self.hasSessionToken(query) else {
            return .error(422, code: "validation_failed")
        }
        let near = Self.coordinate(query)
        let places = Self.entries
            .filter { $0.name.localizedStandardContains(text) || $0.address.localizedStandardContains(text) }
            .map { entry in
                PlaceDTO(
                    id: entry.id, name: entry.name, address: entry.address, category: entry.category,
                    longitude: nil, latitude: nil,
                    distanceMeters: near.map { GeoDistance.kilometers(from: $0, to: entry.coordinate) * 1_000 })
            }
        return Self.encoded(PlaceListDTO(places: places))
    }

    private func retrieve(_ request: URLRequest) -> FixtureTransport.Response {
        guard Self.hasSessionToken(Self.query(of: request)) else { return .error(422, code: "validation_failed") }
        let id = FixtureTransport.pathSegments(of: request).last?.removingPercentEncoding
        guard let entry = Self.entries.first(where: { $0.id == id }) else { return .error(404, code: "not_found") }
        let place = PlaceDTO(
            id: entry.id, name: entry.name, address: entry.address, category: entry.category,
            longitude: entry.coordinate.longitude, latitude: entry.coordinate.latitude, distanceMeters: nil)
        return Self.encoded(place)
    }

    private func reverse(_ request: URLRequest) -> FixtureTransport.Response {
        guard let point = Self.coordinate(Self.query(of: request)),
            (-90...90).contains(point.latitude), (-180...180).contains(point.longitude)
        else { return .error(422, code: "validation_failed") }
        let nearest = (Self.addresses + Self.entries)
            .map { (entry: $0, km: GeoDistance.kilometers(from: point, to: $0.coordinate)) }
            .filter { $0.km <= Self.reverseRadiusKm }
            .min { $0.km < $1.km }
        guard let entry = nearest?.entry else { return .error(404, code: "not_found") }
        let place = PlaceDTO(
            id: entry.id, name: entry.name, address: entry.address, category: entry.category,
            longitude: entry.coordinate.longitude, latitude: entry.coordinate.latitude, distanceMeters: nil)
        return Self.encoded(place)
    }

    private static func hasSessionToken(_ query: [String: String]) -> Bool {
        query["session_token"].flatMap(UUID.init(uuidString:)) != nil
    }

    private static func coordinate(_ query: [String: String]) -> GeoCoordinate? {
        guard let longitude = query["longitude"].flatMap(Double.init),
            let latitude = query["latitude"].flatMap(Double.init)
        else { return nil }
        return GeoCoordinate(latitude: latitude, longitude: longitude)
    }

    private static func query(of request: URLRequest) -> [String: String] {
        guard let url = request.url, let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        else { return [:] }
        return Dictionary(items.map { ($0.name, $0.value ?? "") }) { _, last in last }
    }

    private static func encoded(_ value: some Encodable) -> FixtureTransport.Response {
        guard let data = try? APIJSON.encoder().encode(value) else { return .error(500, code: "internal_error") }
        return FixtureTransport.Response(status: 200, body: data)
    }
}
#endif
