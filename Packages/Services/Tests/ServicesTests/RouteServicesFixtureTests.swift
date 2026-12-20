import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import PlaceService
@testable import RoutePlanningService

@Suite("Fixture backend: rota tercihleri ve yer araması")
struct RouteServicesFixtureTests {
    private static func client(_ routes: [FixtureTransport.Route]) -> APIClient {
        APIClient(configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: routes))
    }

    @Test("Tercihler: kayıt yoksa varsayılan; PUT düzeltir ve istasyonlarla saklar; sıfırlanır")
    func routePreferences() async throws {
        let suite = "onsarj.tests.fixturePreferences.\(UUID())"
        let backend = FixtureRoutePreferencesBackend(suiteName: suite)
        let local = UserDefaultsRoutePreferencesStore(suiteName: "\(suite).local")
        let store = RemoteRoutePreferencesStore(client: Self.client(backend.routes), local: local)
        let zes = ChargingNetwork.ID("22222222-2222-4222-8222-222222222222")

        #expect(try await store.load() == .default)
        let client = Self.client(backend.routes)
        #expect(try await client.send(RoutePreferencesRequests.get()).isStored == false)
        var preferences = RoutePreferences(
            chargeStops: .fewer, avoid: [.ferries, .tolls], preferredNetworks: [zes],
            avoidedStationIDs: [Station.ID("st_001")])
        preferences.chargeStops = .fewest
        let saved = try await store.save(preferences)
        #expect(saved == preferences)

        let reopened = RemoteRoutePreferencesStore(client: Self.client(backend.routes), local: local)
        #expect(try await reopened.load() == preferences)
        #expect(try await client.send(RoutePreferencesRequests.get()).isStored)

        let record = UserRoutePreferencesDTO(
            chargeStops: "fewer", avoid: ["tolls", "tolls"], preferredNetworkIDs: [zes.rawValue, zes.rawValue],
            avoidedNetworkIDs: [zes.rawValue])
        #expect(
            FixtureRoutePreferencesBackend.corrected(record)
                == UserRoutePreferencesDTO(
                    chargeStops: "fewer", avoid: ["tolls"], preferredNetworkIDs: [zes.rawValue], avoidedNetworkIDs: []))

        backend.reset()
        let afterReset = RemoteRoutePreferencesStore(client: Self.client(backend.routes), local: local)
        #expect(try await afterReset.load() == .default)
    }

    @Test("Tercihler: sözleşme dışı değer ve 50'den çok istasyon 422")
    func routePreferencesValidation() async throws {
        let backend = FixtureRoutePreferencesBackend(suiteName: "onsarj.tests.fixturePreferences.\(UUID())")
        let client = Self.client(backend.routes)
        let invalid = UserRoutePreferencesDTO(
            chargeStops: "fewer", avoid: [], preferredNetworkIDs: ["net_zes"], avoidedNetworkIDs: [])
        await #expect(throws: APIError.self) { try await client.send(RoutePreferencesRequests.put(invalid)) }
        #expect(!FixtureRoutePreferencesBackend.isValid(invalid))
        let tooManyStations = UserRoutePreferencesDTO(
            chargeStops: "fewer", avoid: [], preferredNetworkIDs: [], avoidedNetworkIDs: [],
            avoidedStationIDs: (0...50).map { "st_\($0)" })
        #expect(!FixtureRoutePreferencesBackend.isValid(tooManyStations))
    }

    @Test("Yerler: öneri koordinatsız, uzaklık konumla; çözünce koordinatlı; bilinmeyen 404; kısa sorgu 422")
    func places() async throws {
        let search = RemotePlaceSearch(client: Self.client(FixturePlaceBackend().routes))
        await search.beginSession()

        let suggestions = try await search.suggestions(
            for: "gazi", near: GeoCoordinate(latitude: 37.0662, longitude: 37.3833))
        #expect(suggestions.map(\.title) == ["Gaziantep"])
        #expect(suggestions.first?.distanceKm == 0)
        let point = try await search.resolve(try #require(suggestions.first).id)
        #expect(point.displayName == "Gaziantep" && point.coordinate != nil)

        await #expect(throws: PlaceSearchError.notFound) { try await search.resolve(PlaceSuggestion.ID("unknown")) }
        await #expect(throws: PlaceSearchError.invalidRequest) { try await search.suggestions(for: "g", near: nil) }
    }

    @Test("Yerler: ters geocoding en yakın adresi verir, koordinat iğnenin; yakında adres yoksa 404")
    func reverse() async throws {
        let search = RemotePlaceSearch(client: Self.client(FixturePlaceBackend().routes))
        let pin = GeoCoordinate(latitude: 37.0300, longitude: 30.6150)

        let point = try await search.address(at: pin)
        #expect(point.displayName == "Yeniköy Mahallesi" && point.subtitle == "Döşemealtı, Antalya, Türkiye")
        #expect(point.coordinate == pin)

        await #expect(throws: PlaceSearchError.notFound) {
            try await search.address(at: GeoCoordinate(latitude: 0, longitude: 0))
        }
    }
}
