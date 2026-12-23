import Foundation
import OnsarjDomain
import Testing

@testable import HomeMapFeature
@testable import PlaceDetailFeature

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
@Suite("Yakındaki yerler listesi")
struct CategoryPlacesModelTests {
    private let center = GeoCoordinate(latitude: 36.9, longitude: 30.7)

    private func model(_ result: Result<[NearbyPlace], PlaceSearchError>) -> CategoryPlacesModel {
        CategoryPlacesModel(category: .restaurant, center: center, source: StubCategorySearch(result: result))
    }

    @Test("Yerler listelenir; boş yanıt boş durum; bağlantı yoksa bağlantı mesajı, diğer hatada genel mesaj")
    func states() async {
        let place = NearbyPlace(id: "1", name: "Lokanta", address: nil, coordinate: center, distanceKm: 0.3)
        let loaded = model(.success([place]))
        await loaded.load()
        #expect(loaded.state == .loaded([place]))

        let empty = model(.success([]))
        await empty.load()
        #expect(empty.state == .empty)

        let offline = model(.failure(.offline))
        await offline.load()
        #expect(offline.state == .failed(isOffline: true))

        let failed = model(.failure(.unavailable))
        await failed.load()
        #expect(failed.state == .failed(isOffline: false))
    }
}
