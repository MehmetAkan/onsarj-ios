import Foundation
import OnsarjDomain
import Testing

@testable import SearchFeature

/// Kaydeden sahte kaynaklar: yer araması verilen hatayla başarısız olabilir; istasyon detayı yalnızca bilinen
/// istasyonlar için döner.
private actor FakeSearch: PlaceSearching, StationRepository, SearchHistoryStoring {
    static let gaziantep = GeoCoordinate(latitude: 37.0662, longitude: 37.3833)

    var stations: [Station] = []
    var places: [PlaceSuggestion] = []
    var placesError: PlaceSearchError?
    var resolveFails = false
    private(set) var queries: [String] = []
    private(set) var history: [SearchHistoryEntry] = []
    private(set) var sessions = 0
    private(set) var resolved: [PlaceSuggestion.ID] = []

    func set(
        stations: [Station] = [],
        places: [PlaceSuggestion] = [],
        placesError: PlaceSearchError? = nil,
        resolveFails: Bool = false,
        history: [SearchHistoryEntry] = []
    ) {
        self.stations = stations
        self.places = places
        self.placesError = placesError
        self.resolveFails = resolveFails
        self.history = history
    }

    func beginSession() { sessions += 1 }

    func suggestions(for query: String, near: GeoCoordinate?) throws -> [PlaceSuggestion] {
        queries.append(query)
        if let placesError { throw placesError }
        return places
    }

    func resolve(_ id: PlaceSuggestion.ID) throws -> RoutePoint {
        resolved.append(id)
        if resolveFails { throw PlaceSearchError.unavailable }
        return RoutePoint(kind: .place(name: "Gaziantep", subtitle: "Türkiye", coordinate: Self.gaziantep))
    }

    func stationMap(in box: GeoBoundingBox, zoom: Double) -> StationMapContent { .stations(stations) }

    func stationDetail(_ id: Station.ID) throws -> StationDetail {
        guard let station = stations.first(where: { $0.id == id }) else {
            throw StationRepositoryError.stationNotFound
        }
        return .minimal(station)
    }

    func nearbyStations(_ query: StationQuery) -> [StationListItem] { [] }

    func entries() -> [SearchHistoryEntry] { history }

    func record(_ entry: SearchHistoryEntry) {
        history.removeAll { $0.target == entry.target }
        history.insert(entry, at: 0)
    }

    func remove(_ target: SearchHistoryEntry.Target) {
        history.removeAll { $0.target == target }
    }
}

@MainActor
@Suite("SearchModel")
struct SearchModelTests {
    private static func station(_ id: String, network: String = "Trugo") -> Station {
        Station(
            id: Station.ID(id), name: "\(network) İstasyon \(id)",
            network: ChargingNetwork(id: ChargingNetwork.ID("network-\(network)"), name: network),
            coordinate: GeoCoordinate(latitude: 36.88, longitude: 30.70), availability: .available)
    }

    private static func place(_ id: String) -> PlaceSuggestion {
        PlaceSuggestion(
            id: PlaceSuggestion.ID(id), title: "Gaziantep", subtitle: "Türkiye", category: nil, distanceKm: nil)
    }

    private final class Calls {
        var submitted: [String] = []
        var selected: [RoutePoint.Kind] = []
    }

    private func makeModel(_ fake: FakeSearch, _ calls: Calls = Calls()) -> SearchModel {
        SearchModel(
            sources: SearchSources(
                places: fake, stations: fake, history: fake, savedPlaces: ScriptedSavedPlaces([]),
                locationUpdates: { AsyncStream { $0.finish() } }),
            debounce: .zero,
            onSubmit: { calls.submitted.append($0) },
            onSelect: { calls.selected.append($0.kind) }
        )
    }

    @Test("Boş sorgu başlangıç halidir; metin girilince yazma; temizleyince geri döner")
    func phases() async {
        let fake = FakeSearch()
        await fake.set(places: [Self.place("p1")])
        let model = makeModel(fake)
        #expect(model.phase == .initial)

        model.query = "Gazi"
        await model.refreshSuggestions()
        #expect(model.phase == .typing)
        #expect(model.suggestions.map(\.id) == ["place:p1"])
        #expect(model.suggestions.first?.row.title == "Gaziantep, Türkiye")

        model.clear()
        #expect(model.phase == .initial)
        #expect(model.query.isEmpty)
        #expect(model.suggestions.isEmpty)
    }

    @Test("Yazarken yalnızca yer önerileri gelir; istasyonlar aranmaz")
    func onlyPlaces() async {
        let fake = FakeSearch()
        await fake.set(stations: [Self.station("st_1")], places: [Self.place("p1"), Self.place("p2")])
        let model = makeModel(fake)
        model.query = "Trugo"
        await model.refreshSuggestions()
        #expect(model.suggestions.map(\.id) == ["place:p1", "place:p2"])
    }

    @Test(
        "Yer araması bağlantı yok ya da geçersiz sorgu (422) hatası verirse liste sessizce boş kalır",
        arguments: [PlaceSearchError.offline, .invalidRequest])
    func placesFailSilently(error: PlaceSearchError) async {
        let fake = FakeSearch()
        await fake.set(places: [Self.place("p1")], placesError: error)
        let model = makeModel(fake)
        model.query = "Gazi"
        await model.refreshSuggestions()
        #expect(model.suggestions.isEmpty)
        #expect(!model.isSearchUnavailable)
    }

    @Test("2 karakterden kısa sorgu istek atmaz ve başlangıç halidir; boşluklar sayılmaz")
    func minimumQueryLength() async {
        let fake = FakeSearch()
        await fake.set(places: [Self.place("p1")])
        let model = makeModel(fake)

        model.query = " G "
        await model.refreshSuggestions()
        #expect(model.phase == .initial)
        #expect(model.hasQuery)
        #expect(await fake.queries.isEmpty)

        model.query = " Ga "
        await model.refreshSuggestions()
        #expect(model.phase == .typing)
        #expect(await fake.queries == ["Ga"])
    }

    @Test(
        "İstek sınırı (429) ve servis kapalı (503): uyarı; Tekrar dene yeniden ister, düzelince öneriler gelir",
        arguments: [PlaceSearchError.rateLimited, .unavailable])
    func unavailableThenRetry(error: PlaceSearchError) async {
        let fake = FakeSearch()
        await fake.set(places: [Self.place("p1")], placesError: error)
        let model = makeModel(fake)
        model.query = "Gazi"
        await model.refreshSuggestions()
        #expect(model.isSearchUnavailable)
        #expect(model.suggestions.isEmpty)

        await fake.set(places: [Self.place("p1")])
        let before = model.suggestionRequest
        model.retrySuggestions()
        #expect(model.suggestionRequest != before)
        await model.refreshSuggestions()
        #expect(!model.isSearchUnavailable)
        #expect(model.suggestions.map(\.id) == ["place:p1"])
        #expect(await fake.queries == ["Gazi", "Gazi"])
    }

    @Test("Sayfa açılınca yeni arama oturumu başlar ve geçmiş yüklenir")
    func start() async {
        let fake = FakeSearch()
        await fake.set(history: [SearchResults.entry(for: Self.station("st_1"))])
        let model = makeModel(fake)
        await model.start()
        #expect(await fake.sessions == 1)
        #expect(model.history.map(\.row.kind) == [.history])
    }

    @Test("Yer seçilince çözülür ve bildirilir; geçmişe yazılmaz")
    func selectPlace() async throws {
        let fake = FakeSearch()
        await fake.set(places: [Self.place("p1")])
        let calls = Calls()
        let model = makeModel(fake, calls)
        model.query = "Gazi"
        await model.refreshSuggestions()

        await model.select(try #require(model.suggestions.first))

        #expect(await fake.resolved == [PlaceSuggestion.ID("p1")])
        #expect(calls.selected.count == 1)
        #expect(await fake.history.isEmpty)
        #expect(model.resolvingRowID == nil && model.resolveFailure == nil)
    }

    @Test("Yer çözülemezse uyarı gösterilir, seçim bildirilmez")
    func resolveFailure() async throws {
        let fake = FakeSearch()
        await fake.set(places: [Self.place("p1")], resolveFails: true)
        let calls = Calls()
        let model = makeModel(fake, calls)
        model.query = "Gazi"
        await model.refreshSuggestions()

        await model.select(try #require(model.suggestions.first))

        #expect(model.resolveFailure != nil)
        #expect(calls.selected.isEmpty)
    }

    @Test("Geçmiş satırı seçilince istasyon yeniden çözülür")
    func selectHistory() async throws {
        let fake = FakeSearch()
        let station = Self.station("st_1")
        await fake.set(stations: [station], history: [SearchResults.entry(for: station)])
        let calls = Calls()
        let model = makeModel(fake, calls)
        await model.start()

        await model.select(try #require(model.history.first))

        #expect(calls.selected == [.station(station)])
        #expect(
            await fake.history == [
                SearchHistoryEntry(target: .station(station.id), title: station.name, subtitle: "Trugo")
            ])
    }

    @Test("Backend'in bulamadığı geçmiş istasyonu sessizce silinir; uyarı yok, seçim bildirilmez")
    func historyStationNotFound() async throws {
        let fake = FakeSearch()
        await fake.set(history: [SearchResults.entry(for: Self.station("st_old"))])
        let calls = Calls()
        let model = makeModel(fake, calls)
        await model.start()

        await model.select(try #require(model.history.first))

        #expect(model.history.isEmpty)
        #expect(await fake.history.isEmpty)
        #expect(model.resolveFailure == nil)
        #expect(calls.selected.isEmpty)
        #expect(model.resolvingRowID == nil)
    }

    @Test("Geçmiş satırı silinince listeden ve depodan kalkar")
    func deleteHistory() async throws {
        let fake = FakeSearch()
        await fake.set(history: [SearchResults.entry(for: Self.station("st_1"))])
        let model = makeModel(fake)
        await model.start()

        await model.deleteHistory(try #require(model.history.first).id)

        #expect(model.history.isEmpty)
        #expect(await fake.history.isEmpty)
    }

    @Test("İstasyon başlığı: ad ağı içeriyorsa ya da ağ yoksa yalnızca ad, değilse \"Ağ • Ad\"")
    func stationTitle() {
        #expect(SearchResults.title(Self.station("st_1")) == "Trugo İstasyon st_1")
        let plain = Station(
            id: Station.ID("x"), name: "Antalya Dünyagöz Yaşam",
            network: ChargingNetwork(id: ChargingNetwork.ID("network-trugo"), name: "Trugo"),
            coordinate: GeoCoordinate(latitude: 36.85, longitude: 30.75), availability: .available)
        #expect(SearchResults.title(plain) == "Trugo • Antalya Dünyagöz Yaşam")
        let networkless = Station(
            id: plain.id, name: plain.name, network: nil, coordinate: plain.coordinate, availability: .unknown)
        #expect(SearchResults.title(networkless) == "Antalya Dünyagöz Yaşam")
        #expect(SearchResults.entry(for: networkless).subtitle == nil)
    }

    @Test("Ara: kırpılmış sorguyla çağrılır; boşsa çağrılmaz")
    func submit() {
        let calls = Calls()
        let model = makeModel(FakeSearch(), calls)
        model.query = "  Gaziantep \n"
        model.submit()
        model.query = "   "
        model.submit()
        #expect(calls.submitted == ["Gaziantep"])
    }
}

@MainActor
@Suite("SearchModel seçim kipi")
struct SearchPickModeTests {
    private func makeModel(mode: SearchMode, onSelectCurrentLocation: @escaping () -> Void = {}) -> SearchModel {
        let fake = FakeSearch()
        return SearchModel(
            mode: mode,
            sources: SearchSources(
                places: fake, stations: fake, history: fake, savedPlaces: ScriptedSavedPlaces([]),
                locationUpdates: { AsyncStream { $0.finish() } }),
            debounce: .zero,
            onSubmit: { _ in },
            onSelect: { _ in },
            onSelectCurrentLocation: onSelectCurrentLocation
        )
    }

    @Test("\"Benim konumum\" yalnızca seçim kipinde, sunuluyorsa ve başlangıç halinde görünür")
    func currentLocationRow() {
        #expect(!makeModel(mode: .browse).showsCurrentLocation)
        #expect(!makeModel(mode: .pick(title: .addStop, offersCurrentLocation: false)).showsCurrentLocation)

        let model = makeModel(mode: .pick(title: .chooseStart, offersCurrentLocation: true))
        #expect(model.showsCurrentLocation)
        model.query = "Kara"
        #expect(!model.showsCurrentLocation)
    }

    @Test("\"Benim konumum\" seçimi bildirilir")
    func selectCurrentLocation() {
        var selected = 0
        let model = makeModel(mode: .pick(title: .chooseStart, offersCurrentLocation: true)) { selected += 1 }
        model.selectCurrentLocation()
        #expect(selected == 1)
    }
}

@MainActor
@Suite("SearchModel kayıt kipi")
struct SearchSaveModeTests {
    private final class Saved {
        var places: [SavedPlace] = []
    }

    private func makeModel(
        _ fake: FakeSearch, _ store: ScriptedSavedPlaces, saved: Saved, selected: Saved
    ) -> SearchModel {
        SearchModel(
            mode: .save(.home),
            sources: SearchSources(
                places: fake, stations: fake, history: fake, savedPlaces: store,
                locationUpdates: { AsyncStream { $0.finish() } }),
            debounce: .zero,
            onSubmit: { _ in },
            onSelect: { _ in selected.places.append(SavedPlaceSamples.place("x", .other, name: "seçildi")) },
            onPlaceSaved: { saved.places.append($0) }
        )
    }

    @Test("Seçilen yer bu türde kaydedilir ve bildirilir; rota seçimi bildirilmez; kayıtlı yer çipleri gizli")
    func savesSelection() async throws {
        let fake = FakeSearch()
        let suggestion = PlaceSuggestion(
            id: PlaceSuggestion.ID("p1"), title: "Gaziantep", subtitle: "Türkiye", category: nil, distanceKm: nil)
        await fake.set(places: [suggestion])
        let store = ScriptedSavedPlaces([])
        let saved = Saved()
        let selected = Saved()
        let model = makeModel(fake, store, saved: saved, selected: selected)
        #expect(model.isSaving)
        model.query = "Gazi"
        await model.refreshSuggestions()
        await model.select(try #require(model.suggestions.first))
        #expect(saved.places.map(\.kind) == [.home])
        #expect(saved.places.first?.name == "Gaziantep")
        #expect(saved.places.first?.address == "Türkiye")
        #expect(selected.places.isEmpty)
        #expect(await store.all().count == 1)
    }

    @Test("Kayıt başarısızsa hata bildirimi çıkar, kayıt bildirilmez")
    func saveFailure() async throws {
        let fake = FakeSearch()
        let suggestion = PlaceSuggestion(
            id: PlaceSuggestion.ID("p1"), title: "Gaziantep", subtitle: nil, category: nil, distanceKm: nil)
        await fake.set(places: [suggestion])
        let store = ScriptedSavedPlaces([])
        await store.set(save: .failure(.listFull))
        let saved = Saved()
        let model = makeModel(fake, store, saved: saved, selected: Saved())
        model.query = "Gazi"
        await model.refreshSuggestions()
        await model.select(try #require(model.suggestions.first))
        #expect(model.saveFailure?.error == .listFull)
        #expect(saved.places.isEmpty)
    }
}
