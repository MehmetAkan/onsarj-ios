import Foundation
import OnsarjDomain
import Testing

@testable import SearchFeature

@MainActor
@Suite("Haritada iğneyle seçim")
struct MapPinPickerModelTests {
    private static let box = GeoBoundingBox(
        southWest: GeoCoordinate(latitude: 37.03, longitude: 30.60),
        northEast: GeoCoordinate(latitude: 37.04, longitude: 30.62))

    private func makeModel(_ fake: FakeSearch) -> MapPinPickerModel {
        MapPinPickerModel(
            kind: .home, start: GeoCoordinate(latitude: 37.0345, longitude: 30.6104), places: fake,
            locationUpdates: { AsyncStream { $0.finish() } }, debounce: .zero)
    }

    @Test("Bölgenin ortası Mercator'a göre: boylam ortalama, enlem düz ortalamadan kuzeyde")
    func mercatorCenter() {
        let center = MapPinPickerModel.center(of: Self.box)
        #expect(abs(center.longitude - 30.61) < 1e-9)
        #expect(center.latitude > 37.035 && center.latitude < 37.0351)

        let wide = MapPinPickerModel.center(
            of: GeoBoundingBox(
                southWest: GeoCoordinate(latitude: 0, longitude: 0),
                northEast: GeoCoordinate(latitude: 60, longitude: 10)))
        #expect(wide.latitude > 35)
    }

    @Test("Kamera durunca iğnenin adresi alınır; adres gelene kadar seçilecek nokta yok")
    func resolvesAddress() async {
        let fake = FakeSearch()
        let model = makeModel(fake)
        #expect(model.pickedPoint(fallbackName: "Seçilen") == nil)

        model.cameraDidIdle(Self.box)
        #expect(model.address == .resolving && model.pickedPoint(fallbackName: "Seçilen") == nil)
        await model.resolveAddress()

        let center = MapPinPickerModel.center(of: Self.box)
        #expect(await fake.addressLookups == [center])
        let point = model.pickedPoint(fallbackName: "Seçilen")
        #expect(point?.displayName == "Yeniköy Mahallesi" && point?.coordinate == center)
    }

    @Test("Adres bulunamazsa nokta yine seçilir; adı yedek ad, alt satır yok")
    func fallbackName() async {
        let fake = FakeSearch()
        await fake.failAddress()
        let model = makeModel(fake)
        model.cameraDidIdle(Self.box)
        await model.resolveAddress()

        #expect(model.address == .unavailable)
        let point = model.pickedPoint(fallbackName: "Seçilen konum")
        #expect(point?.displayName == "Seçilen konum" && point?.subtitle == nil)
        #expect(point?.coordinate == MapPinPickerModel.center(of: Self.box))
    }

    @Test("Kayıt kipi: iğneyle seçilen nokta bu türde kaydedilir; \"Haritada seç\" yalnızca kayıt kipinde")
    func savesPickedPoint() async {
        let fake = FakeSearch()
        let store = ScriptedSavedPlaces([])
        final class Saved { var places: [SavedPlace] = [] }
        let saved = Saved()
        let model = SearchModel(
            mode: .save(.home),
            sources: SearchSources(
                places: fake, stations: fake, history: fake, savedPlaces: store,
                locationUpdates: { AsyncStream { $0.finish() } }),
            debounce: .zero, onSubmit: { _ in }, onSelect: { _ in }, onPlaceSaved: { saved.places.append($0) })
        #expect(model.showsChooseOnMap)

        let pin = GeoCoordinate(latitude: 37.0345, longitude: 30.6104)
        await model.savePicked(RoutePoint(kind: .place(name: "Seçilen konum", subtitle: nil, coordinate: pin)))

        #expect(saved.places.map(\.kind) == [.home])
        #expect(saved.places.first?.coordinate == pin && saved.places.first?.name == "Seçilen konum")

        let browse = SearchModel(
            sources: model.sources, debounce: .zero, onSubmit: { _ in }, onSelect: { _ in })
        #expect(!browse.showsChooseOnMap)
    }
}
