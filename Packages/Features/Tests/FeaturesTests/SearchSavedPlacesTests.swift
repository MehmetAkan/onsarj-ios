import Foundation
import OnsarjDomain
import Testing

@testable import SearchFeature

@MainActor
@Suite("Arama: kayıtlı yer çipleri")
struct SearchSavedPlacesTests {
    private let home = SavedPlaceSamples.place("h", .home, name: "Konyaaltı", address: "Antalya")
    private let gym = SavedPlaceSamples.place("g", .other, name: "Spor salonu")

    private final class Selected {
        var points: [RoutePoint] = []
    }

    private func makeModel(
        _ store: ScriptedSavedPlaces, mode: SearchMode = .browse, selected: Selected = Selected()
    ) -> SearchModel {
        let fake = FakeSearch()
        return SearchModel(
            mode: mode,
            sources: SearchSources(
                places: fake, stations: fake, history: fake, savedPlaces: store,
                locationUpdates: { AsyncStream { $0.finish() } }),
            debounce: .zero,
            onSubmit: { _ in },
            onSelect: { selected.points.append($0) }
        )
    }

    @Test("Sayfa açılınca kayıtlı yerler yüklenir; kayıt kipinde yüklenmez")
    func loadsOnStart() async {
        let store = ScriptedSavedPlaces([home, gym])
        let browse = makeModel(store)
        await browse.start()
        #expect(browse.savedPlaces.map(\.id) == [home.id, gym.id])

        let saving = makeModel(store, mode: .save(.work))
        await saving.start()
        #expect(saving.savedPlaces.isEmpty)
    }

    @Test("Kayıtlı yer çipi yeri doğrudan seçer; evde ad türün adı, alt satır adres")
    func selectsSavedPlace() async {
        let selected = Selected()
        let model = makeModel(ScriptedSavedPlaces([home]), selected: selected)
        await model.start()
        model.select(home)
        let point = selected.points.first
        #expect(point?.displayName == SearchSavedPlaceText.name(of: home))
        #expect(point?.subtitle == "Antalya")
        #expect(point?.coordinate == home.coordinate)
    }

    @Test("Yeni ev kaydı eskisinin yerini alır ve \"Kaydedildi\" gösterilir")
    func replacesHome() async {
        let store = ScriptedSavedPlaces([home])
        let model = makeModel(store)
        await model.start()
        let newHome = SavedPlaceSamples.place("h2", .home, name: "Lara")
        await model.placeSaved(newHome)
        #expect(model.savedNotice != nil)
        #expect(model.savedPlaces.filter { $0.kind == .home }.count == 1)
    }

    @Test("Silinemeyen kayıtlı yer geri gelir ve hata bildirimi çıkar")
    func deleteFailureRestores() async {
        let store = ScriptedSavedPlaces([home, gym])
        await store.set(delete: .failure(.offline))
        let model = makeModel(store)
        await model.start()
        await model.deleteSaved(gym)
        #expect(model.savedPlaces.map(\.id) == [home.id, gym.id])
        #expect(model.saveFailure?.error == .offline)
    }

    @Test("Silinen kayıtlı yer çiplerden ve depodan kalkar")
    func deletes() async {
        let store = ScriptedSavedPlaces([home, gym])
        let model = makeModel(store)
        await model.start()
        await model.deleteSaved(gym)
        #expect(model.savedPlaces.map(\.id) == [home.id])
        #expect(await store.all().map(\.id) == [home.id])
    }
}
