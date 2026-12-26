import Foundation
import OnsarjDomain
import Testing

@testable import HomeMapFeature

private actor StubSavedPlaces: SavedPlaces {
    var places: [SavedPlace]
    var error: SavedPlaceError?
    private(set) var calls = 0

    init(_ places: [SavedPlace]) {
        self.places = places
    }

    func set(places: [SavedPlace]? = nil, error: SavedPlaceError?) {
        if let places { self.places = places }
        self.error = error
    }

    func savedPlaces() async throws -> [SavedPlace] {
        calls += 1
        if let error { throw error }
        return places
    }

    func save(
        _ kind: SavedPlace.Kind, name: String, address: String?, coordinate: GeoCoordinate
    ) async throws
        -> SavedPlace
    {
        throw SavedPlaceError.offline
    }

    func rename(_ id: SavedPlace.ID, to name: String) async throws -> SavedPlace { throw SavedPlaceError.offline }

    func delete(_ id: SavedPlace.ID) async throws {}
}

private struct StubCategorySearch: PlaceCategorySearching {
    let result: Result<[NearbyPlace], PlaceSearchError>

    func places(in category: PlaceCategory, near center: GeoCoordinate) async throws -> [NearbyPlace] {
        try result.get()
    }
}

@MainActor
@Suite("Ana sayfa: Ev kısayolu")
struct HomeShortcutModelTests {
    private let home = SavedPlaceSamples.place("h", .home, name: "Evim")
    private let gym = SavedPlaceSamples.place("g", .other, name: "Spor salonu")

    @Test("Kayıtlı ev varsa kısayol odur; ev yoksa kısayol yok")
    func home() async {
        let source = StubSavedPlaces([gym, home])
        let model = HomeShortcutModel(savedPlaces: source)
        await model.load(isEnabled: true)
        #expect(model.home?.id == home.id)

        await source.set(places: [gym], error: nil)
        await model.load(isEnabled: true)
        #expect(model.home == nil)
    }

    @Test("Misafirde istek gitmez ve kısayol kalkar; hata son bilinen evi korur")
    func guestAndFailure() async {
        let source = StubSavedPlaces([home])
        let model = HomeShortcutModel(savedPlaces: source)
        await model.load(isEnabled: true)

        await source.set(error: .offline)
        await model.load(isEnabled: true)
        #expect(model.home?.id == home.id)

        await model.load(isEnabled: false)
        #expect(model.home == nil)
        #expect(await source.calls == 2)
    }
}

@MainActor
@Suite("Ana sayfa: haritada yer türü araması")
struct HomePlaceSearchTests {
    private let center = GeoCoordinate(latitude: 36.9, longitude: 30.7)

    private func search(_ result: Result<[NearbyPlace], PlaceSearchError>) -> HomePlaceSearch {
        HomePlaceSearch(source: StubCategorySearch(result: result))
    }

    @Test("Sonuçlar haritaya gelir; boş yanıt boş durum; bağlantı yoksa bağlantı, diğer hatada genel durum")
    func phases() async {
        let place = NearbyPlace(id: "1", name: "Lokanta", address: "Muratpaşa", coordinate: center, distanceKm: 0.3)
        let loaded = search(.success([place]))
        await loaded.search(.restaurant, near: center)
        #expect(loaded.phase == .loaded)
        #expect(loaded.results == [place])
        let point = loaded.point(forPlaceID: "1")
        #expect(point?.displayName == "Lokanta")
        #expect(point?.coordinate == center)
        #expect(loaded.point(forPlaceID: "2") == nil)

        let empty = search(.success([]))
        await empty.search(.restaurant, near: center)
        #expect(empty.phase == .empty)

        let offline = search(.failure(.offline))
        await offline.search(.restaurant, near: center)
        #expect(offline.phase == .failed(isOffline: true))

        let failed = search(.failure(.unavailable))
        await failed.search(.restaurant, near: center)
        #expect(failed.phase == .failed(isOffline: false))
    }

    @Test("Kaldırınca pinler ve tür gider; yeniden dene aynı türü yeniden arar")
    func clearAndRetry() async {
        let place = NearbyPlace(id: "1", name: "Cami", address: nil, coordinate: center, distanceKm: nil)
        let model = search(.success([place]))
        await model.search(.mosque, near: center)
        #expect(model.isActive)
        model.clear()
        #expect(!model.isActive)
        #expect(model.results.isEmpty)
        #expect(model.phase == .idle)
        await model.retry()
        #expect(!model.isActive, "Kaldırılmış arama yeniden denenmez")
        await model.search(.mosque, near: center)
        await model.retry()
        #expect(model.category == .mosque)
        #expect(model.phase == .loaded)
    }
}
