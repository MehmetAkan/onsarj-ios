import Foundation
import OnsarjDomain
import Testing

@testable import SearchFeature

/// Kaydeden sahte kaynaklar: istasyon ve yer araması ayrı ayrı başarısız olabilir.
private actor FakeSearch: PlaceSearching, StationRepository, SearchHistoryStoring {
    static let gaziantep = GeoCoordinate(latitude: 37.0662, longitude: 37.3833)

    var stations: [Station] = []
    var places: [PlaceSuggestion] = []
    var stationsFail = false
    var placesFail = false
    var resolveFails = false
    private(set) var history: [SearchHistoryEntry] = []
    private(set) var sessions = 0
    private(set) var resolved: [PlaceSuggestion.ID] = []

    func set(
        stations: [Station] = [],
        places: [PlaceSuggestion] = [],
        stationsFail: Bool = false,
        placesFail: Bool = false,
        resolveFails: Bool = false,
        history: [SearchHistoryEntry] = []
    ) {
        self.stations = stations
        self.places = places
        self.stationsFail = stationsFail
        self.placesFail = placesFail
        self.resolveFails = resolveFails
        self.history = history
    }

    func beginSession() { sessions += 1 }

    func suggestions(for query: String, near: GeoCoordinate?) throws -> [PlaceSuggestion] {
        if placesFail { throw PlaceSearchError.offline }
        return places
    }

    func resolve(_ id: PlaceSuggestion.ID) throws -> RoutePoint {
        resolved.append(id)
        if resolveFails { throw PlaceSearchError.unavailable }
        return RoutePoint(kind: .place(name: "Gaziantep", subtitle: "Türkiye", coordinate: Self.gaziantep))
    }

    func stations(in box: GeoBoundingBox) -> [Station] { stations }

    func stationDetail(_ id: Station.ID) throws -> StationDetail {
        guard let station = stations.first(where: { $0.id == id }) else {
            throw StationRepositoryError.stationNotFound
        }
        return StationDetail(
            station: station, address: "Adres", openingHours: OpeningHours(schedule: .alwaysOpen, timeZone: .gmt),
            access: .public,
            lastSuccessfulChargeAt: nil, connectorGroups: [], tariffs: [], amenities: [], rating: nil)
    }

    func nearbyStations(_ query: StationQuery) -> [StationListItem] { [] }

    func searchStations(matching query: String, limit: Int) throws -> [Station] {
        if stationsFail { throw StationRepositoryError.stationNotFound }
        return Array(stations.prefix(limit))
    }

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
            network: ChargingNetwork(id: ChargingNetwork.ID("net_\(network)"), name: network),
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
                places: fake, stations: fake, history: fake, locationUpdates: { AsyncStream { $0.finish() } }),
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

    @Test("Önce eşleşen istasyonlar (en çok 3), sonra yerler")
    func mergeOrder() async {
        let fake = FakeSearch()
        await fake.set(
            stations: (1...5).map { Self.station("st_\($0)") }, places: [Self.place("p1"), Self.place("p2")])
        let model = makeModel(fake)
        model.query = "Gazi"
        await model.refreshSuggestions()
        #expect(
            model.suggestions.map(\.id) == [
                "station:st_1", "station:st_2", "station:st_3", "place:p1", "place:p2",
            ])
        #expect(model.suggestions.first?.row.kind == .charger)
    }

    @Test("Biri hata verirse diğeri gösterilir", arguments: [true, false])
    func oneSourceFails(stationsFail: Bool) async {
        let fake = FakeSearch()
        await fake.set(
            stations: [Self.station("st_1")], places: [Self.place("p1")], stationsFail: stationsFail,
            placesFail: !stationsFail)
        let model = makeModel(fake)
        model.query = "Gazi"
        await model.refreshSuggestions()
        #expect(model.suggestions.map(\.id) == [stationsFail ? "place:p1" : "station:st_1"])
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
        #expect(model.resolvingRowID == nil && !model.showsResolveError)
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

        #expect(model.showsResolveError)
        #expect(calls.selected.isEmpty)
    }

    @Test("İstasyon seçilince doğrudan rota noktası olur ve geçmişe yalnızca ad, ağ ve kimlikle yazılır")
    func selectStation() async throws {
        let fake = FakeSearch()
        let station = Self.station("st_1")
        await fake.set(stations: [station])
        let calls = Calls()
        let model = makeModel(fake, calls)
        model.query = "Trugo"
        await model.refreshSuggestions()

        await model.select(try #require(model.suggestions.first))

        #expect(calls.selected == [.station(station)])
        #expect(
            await fake.history == [
                SearchHistoryEntry(target: .station(station.id), title: station.name, subtitle: "Trugo")
            ])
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

    @Test("İstasyon başlığı: ad ağı içeriyorsa yalnızca ad, yoksa \"Ağ • Ad\"")
    func stationTitle() {
        #expect(SearchResults.title(Self.station("st_1")) == "Trugo İstasyon st_1")
        let plain = Station(
            id: Station.ID("x"), name: "Antalya Dünyagöz Yaşam",
            network: ChargingNetwork(id: ChargingNetwork.ID("net_trugo"), name: "Trugo"),
            coordinate: GeoCoordinate(latitude: 36.85, longitude: 30.75), availability: .available)
        #expect(SearchResults.title(plain) == "Trugo • Antalya Dünyagöz Yaşam")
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
                places: fake, stations: fake, history: fake, locationUpdates: { AsyncStream { $0.finish() } }),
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
