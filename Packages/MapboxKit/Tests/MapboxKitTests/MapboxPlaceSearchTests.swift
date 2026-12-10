import Foundation
import OnsarjDomain
import Testing

@testable import SearchEngine

/// Artan sayaçla belirteç üretir ve saati elle ilerletir.
private final class Controls: @unchecked Sendable {
    private let lock = NSLock()
    private var counter = 0
    private var current = Date(timeIntervalSince1970: 1_000_000)

    func token() -> String {
        lock.withLock {
            counter += 1
            return "session-\(counter)"
        }
    }

    func now() -> Date { lock.withLock { current } }

    func advance(_ seconds: TimeInterval) {
        lock.withLock { current = current.addingTimeInterval(seconds) }
    }
}

@Suite("Mapbox Search Box: istek, eşleme, oturum ve hatalar")
struct MapboxPlaceSearchTests {
    /// `/suggest` yanıtının biçimi; değerler örnektir. Kategori önerisi ve kimliksiz öneri atlanmalı.
    static let suggestBody = Data(
        """
        {"suggestions": [
          {"name": "Migros", "mapbox_id": "poi.1", "feature_type": "poi",
           "full_address": "Konyaaltı Cd. 12, Konyaaltı, Antalya", "place_formatted": "Konyaaltı, Antalya, Türkiye",
           "poi_category": ["supermarket", "grocery"], "distance": 1520.0},
          {"name": "Gaziantep", "name_preferred": "Gaziantep", "mapbox_id": "place.2", "feature_type": "place",
           "place_formatted": "Türkiye"},
          {"name": "Kafe", "mapbox_id": "cat.3", "feature_type": "category"},
          {"name": "Kimliksiz", "feature_type": "poi"}
        ], "attribution": "© Mapbox", "response_id": "r"}
        """
        .utf8)

    /// `/retrieve` yanıtının biçimi (GeoJSON).
    static let retrieveBody = Data(
        """
        {"type": "FeatureCollection", "features": [
          {"type": "Feature", "geometry": {"type": "Point", "coordinates": [37.3833, 37.0662]},
           "properties": {"name": "Gaziantep", "mapbox_id": "place.2", "feature_type": "place",
                          "place_formatted": "Türkiye",
                          "coordinates": {"latitude": 37.0662, "longitude": 37.3833}}}
        ], "attribution": "© Mapbox"}
        """
        .utf8)

    private static let antalya = GeoCoordinate(latitude: 36.8849, longitude: 30.7046)

    private func makeSearch(
        suggest: StubURLProtocol.Stub = .init(status: 200, body: suggestBody, error: nil),
        retrieve: StubURLProtocol.Stub = .init(status: 200, body: retrieveBody, error: nil),
        controls: Controls = Controls()
    ) -> (MapboxPlaceSearch, String) {
        let token = UUID().uuidString
        StubURLProtocol.register(suggest, token: token, path: "/suggest")
        StubURLProtocol.register(retrieve, token: token, path: "/retrieve/")
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let search = MapboxPlaceSearch(
            accessToken: token, locale: Locale(identifier: "tr_TR"), session: URLSession(configuration: configuration),
            makeToken: controls.token, now: controls.now)
        return (search, token)
    }

    private static func item(_ name: String, in url: URL?) -> String? {
        url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }?
            .queryItems?
            .first { $0.name == name }?
            .value
    }

    @Test("Öneriler: ad, alt başlık (işletmede tam adres), tür, uzaklık; kategori ve kimliksiz öneri atlanır")
    func suggestionMapping() async throws {
        let (search, _) = makeSearch()
        let suggestions = try await search.suggestions(for: " Migros ", near: Self.antalya)
        #expect(suggestions.map(\.id.rawValue) == ["poi.1", "place.2"])
        #expect(suggestions[0].title == "Migros")
        #expect(suggestions[0].subtitle == "Konyaaltı Cd. 12, Konyaaltı, Antalya")
        #expect(suggestions[0].category == "supermarket")
        #expect(suggestions[0].distanceKm == 1.52)
        #expect(suggestions[1].subtitle == "Türkiye")
        #expect(suggestions[1].distanceKm == nil)
    }

    @Test("Öneri isteği: sorgu, dil, sınır, türler, konum ve oturum belirteci; ülke sınırı yok")
    func suggestRequest() async throws {
        let (search, token) = makeSearch()
        _ = try await search.suggestions(for: "Migros", near: Self.antalya)
        let url = try #require(StubURLProtocol.requests(token: token).last)
        #expect(url.path == "/search/searchbox/v1/suggest")
        #expect(Self.item("q", in: url) == "Migros")
        #expect(Self.item("language", in: url) == "tr")
        #expect(Self.item("limit", in: url) == String(MapboxPlaceSearch.suggestionLimit))
        #expect(Self.item("types", in: url)?.contains("category") == false)
        #expect(Self.item("proximity", in: url) == "30.7046,36.8849")
        #expect(Self.item("session_token", in: url) == "session-1")
        #expect(Self.item("country", in: url) == nil)
    }

    @Test("Konum yoksa proximity gönderilmez; boş sorguda istek atılmaz")
    func noLocationAndBlankQuery() async throws {
        let (search, token) = makeSearch()
        #expect(try await search.suggestions(for: "   ", near: nil).isEmpty)
        #expect(StubURLProtocol.requests(token: token).isEmpty)
        _ = try await search.suggestions(for: "Gazi", near: nil)
        #expect(Self.item("proximity", in: StubURLProtocol.requests(token: token).last) == nil)
    }

    @Test("Çözme: koordinatlı yer; istek aynı oturum belirteciyle /retrieve/{id}")
    func resolve() async throws {
        let (search, token) = makeSearch()
        _ = try await search.suggestions(for: "Gazi", near: nil)
        let point = try await search.resolve(PlaceSuggestion.ID("place.2"))
        #expect(
            point.kind
                == .place(
                    name: "Gaziantep", subtitle: "Türkiye",
                    coordinate: GeoCoordinate(latitude: 37.0662, longitude: 37.3833)))
        let url = try #require(StubURLProtocol.requests(token: token).last)
        #expect(url.path == "/search/searchbox/v1/retrieve/place.2")
        #expect(Self.item("session_token", in: url) == "session-1")
    }

    @Test("Oturum: sayfa açılınca, çözmeden sonra, 180 sn sessizlikte ve 50 öneriden sonra yenilenir")
    func sessionRenewal() async throws {
        let controls = Controls()
        let (search, token) = makeSearch(controls: controls)
        let lastToken = { Self.item("session_token", in: StubURLProtocol.requests(token: token).last) }

        await search.beginSession()
        _ = try await search.suggestions(for: "G", near: nil)
        #expect(lastToken() == "session-2")
        _ = try await search.suggestions(for: "Ga", near: nil)
        #expect(lastToken() == "session-2")

        _ = try await search.resolve(PlaceSuggestion.ID("place.2"))
        _ = try await search.suggestions(for: "A", near: nil)
        #expect(lastToken() == "session-3")

        controls.advance(MapboxPlaceSearch.sessionTimeout)
        _ = try await search.suggestions(for: "An", near: nil)
        #expect(lastToken() == "session-4")

        for _ in 1..<MapboxPlaceSearch.suggestionsPerSession {
            _ = try await search.suggestions(for: "Ank", near: nil)
        }
        #expect(lastToken() == "session-4")
        _ = try await search.suggestions(for: "Anka", near: nil)
        #expect(lastToken() == "session-5")
    }

    @Test(
        "Durum kodları ayrı hatalara çevrilir",
        arguments: [
            (401, PlaceSearchError.unauthorized), (403, .unauthorized), (429, .rateLimited), (400, .invalidRequest),
            (404, .notFound), (500, .unavailable),
        ])
    func statusErrors(status: Int, expected: PlaceSearchError) async {
        let (search, _) = makeSearch(suggest: .init(status: status, body: Data("{}".utf8), error: nil))
        await #expect(throws: expected) { try await search.suggestions(for: "Gazi", near: nil) }
    }

    @Test("Çözülemeyen gövde, boş çözme ve bağlantı hatası")
    func otherErrors() async {
        let (garbled, _) = makeSearch(suggest: .init(status: 200, body: Data("x".utf8), error: nil))
        await #expect(throws: PlaceSearchError.invalidResponse) { try await garbled.suggestions(for: "G", near: nil) }

        let empty = Data(#"{"type": "FeatureCollection", "features": []}"#.utf8)
        let (missing, _) = makeSearch(retrieve: .init(status: 200, body: empty, error: nil))
        await #expect(throws: PlaceSearchError.notFound) { try await missing.resolve(PlaceSuggestion.ID("x")) }

        let (offline, _) = makeSearch(suggest: .init(status: 0, body: Data(), error: URLError(.notConnectedToInternet)))
        await #expect(throws: PlaceSearchError.offline) { try await offline.suggestions(for: "G", near: nil) }
    }

    @Test("Belirteç yoksa istek atılmaz")
    func missingToken() async {
        let search = MapboxPlaceSearch(accessToken: "")
        await #expect(throws: PlaceSearchError.unauthorized) { try await search.suggestions(for: "G", near: nil) }
    }
}
