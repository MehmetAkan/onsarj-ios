import DesignSystem
import Foundation
import OnsarjDomain
import Testing

@testable import SavedPlacesFeature

/// Kayıtlı yerlerin sahte kaynağı: liste sabit, silme sonucu ayarlanır.
actor ScriptedSavedPlaces: SavedPlaces {
    private var places: [SavedPlace]
    var deleteResult: Result<Void, SavedPlaceError> = .success(())
    var saveResult: Result<Void, SavedPlaceError> = .success(())

    init(_ places: [SavedPlace]) {
        self.places = places
    }

    func set(delete: Result<Void, SavedPlaceError>) {
        deleteResult = delete
    }

    func set(save: Result<Void, SavedPlaceError>) {
        saveResult = save
    }

    func all() -> [SavedPlace] {
        places
    }

    func savedPlaces() async throws -> [SavedPlace] {
        places
    }

    func save(
        _ kind: SavedPlace.Kind, name: String, address: String?, coordinate: GeoCoordinate
    ) async throws -> SavedPlace {
        try saveResult.get()
        let place = SavedPlace(
            id: SavedPlace.ID("saved-\(places.count)"), kind: kind, name: name, address: address,
            coordinate: coordinate, createdAt: Date(timeIntervalSince1970: 0))
        places.append(place)
        return place
    }

    func rename(_ id: SavedPlace.ID, to name: String) async throws -> SavedPlace {
        guard let place = places.first(where: { $0.id == id }) else { throw SavedPlaceError.notFound }
        return SavedPlace(
            id: id, kind: place.kind, name: name, address: place.address, coordinate: place.coordinate,
            createdAt: place.createdAt)
    }

    func delete(_ id: SavedPlace.ID) async throws {
        try deleteResult.get()
        places.removeAll { $0.id == id }
    }
}

enum SavedPlaceSamples {
    static func place(_ id: String, _ kind: SavedPlace.Kind, name: String, address: String? = nil) -> SavedPlace {
        SavedPlace(
            id: SavedPlace.ID(id), kind: kind, name: name, address: address,
            coordinate: GeoCoordinate(latitude: 41, longitude: 29), createdAt: Date(timeIntervalSince1970: 0))
    }
}

@MainActor
@Suite("Kaydedilenler: yerler")
struct SavedPlacesSectionTests {
    private let work = SavedPlaceSamples.place("w", .work, name: "Ofis", address: "Levent")
    private let gym = SavedPlaceSamples.place("g", .other, name: "Spor salonu")

    @Test("Kart sırası: ev, iş, diğerleri; Yer ekle kart değil başlık düğmesidir; kayıtlı olmayan ev Ev ekle kartıdır")
    func tileOrder() {
        let ids = SavedPlacesSection.contents(of: [gym, work]).map(\.id)
        #expect(ids == ["add-home", "place-w", "place-g"])
    }

    @Test("Ev ve işte ad türden, alt satır kayıt adından; diğerinde ad kayıttan, alt satır adresten")
    func names() {
        #expect(SavedText.name(of: work) == SavedText.localized("saved.places.work"))
        #expect(SavedText.detail(of: work) == "Ofis")
        #expect(SavedText.name(of: gym) == "Spor salonu")
        #expect(SavedText.detail(of: gym) == nil)
    }

    @Test("Menü: ev ve işte Konumu değiştir, diğerinde Adı düzenle; silme ayrı grupta ve kırmızı")
    func menus() {
        let workMenu = SavedItemMenus.place(work, route: {}, rename: {}, changeLocation: {}, delete: {})
        let expected = [["savedPlaces.menu.route", "savedPlaces.menu.changeLocation"], ["savedPlaces.menu.delete"]]
        #expect(workMenu.groups.map { $0.map(\.id) } == expected)
        #expect(workMenu.groups.last?.first?.role == .destructive)
        let gymMenu = SavedItemMenus.place(gym, route: {}, rename: {}, changeLocation: {}, delete: {})
        #expect(gymMenu.groups.first?.map(\.id) == ["savedPlaces.menu.route", "savedPlaces.menu.rename"])
    }

    @Test("Yer silme iyimser; başarısızsa kart yerine döner")
    func deleting() async {
        let source = ScriptedSavedPlaces([work, gym])
        let model = SavedPlacesModel(source: SavedListSource(source))
        await model.load()
        await source.set(delete: .failure(.offline))
        await model.delete(gym)
        #expect(model.items == [work, gym])
        #expect(model.toast?.kind == .error)
        await source.set(delete: .success(()))
        await model.delete(gym)
        #expect(model.items == [work])
    }

    @Test("Yer adı değişir ve yeşil bildirim çıkar")
    func renaming() async {
        let model = SavedPlacesModel(source: SavedListSource(ScriptedSavedPlaces([gym])))
        await model.load()
        #expect(await model.rename(gym, to: "Salon") == nil)
        #expect(model.items.map(\.name) == ["Salon"])
        #expect(model.toast?.kind == .success)
    }
}
