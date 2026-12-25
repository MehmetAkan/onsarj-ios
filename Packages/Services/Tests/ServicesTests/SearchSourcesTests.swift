import Foundation
import OnsarjDomain
import Testing

@testable import PlaceService

@Suite("Arama geçmişi deposu")
struct SearchSourcesTests {
    private static func store() -> (UserDefaultsSearchHistoryStore, UserDefaults?) {
        let suite = "onsarj.tests.searchHistory.\(UUID().uuidString)"
        return (UserDefaultsSearchHistoryStore(suiteName: suite), UserDefaults(suiteName: suite))
    }

    private static func entry(_ id: String) -> SearchHistoryEntry {
        SearchHistoryEntry(target: .station(Station.ID(id)), title: "İstasyon \(id)", subtitle: "Trugo")
    }

    @Test("Geçmiş: en yeni başta, aynı hedef öne taşınır, en çok 20 kayıt")
    func historyOrderAndCapacity() async {
        let (store, _) = Self.store()
        for index in 1...(UserDefaultsSearchHistoryStore.capacity + 2) {
            await store.record(Self.entry("st_\(index)"))
        }
        var entries = await store.entries()
        #expect(entries.count == UserDefaultsSearchHistoryStore.capacity)
        #expect(entries.first?.target == .station(Station.ID("st_22")))
        #expect(!entries.contains { $0.target == .station(Station.ID("st_1")) })

        await store.record(Self.entry("st_10"))
        entries = await store.entries()
        #expect(entries.first?.target == .station(Station.ID("st_10")))
        #expect(entries.filter { $0.target == .station(Station.ID("st_10")) }.count == 1)

        await store.remove(.station(Station.ID("st_10")))
        #expect(await !store.entries().contains { $0.target == .station(Station.ID("st_10")) })
    }

    @Test("İstasyonun özeti (konum, adres, logo, güç) saklanır ve geri okunur; özetsiz kayıtta alan yazılmaz")
    func historySummaryRoundTrip() async throws {
        let (store, defaults) = Self.store()
        let summary = SearchHistoryEntry(
            target: .station(Station.ID("st_002")), title: "ZES Kaleiçi", subtitle: "ZES",
            coordinate: GeoCoordinate(latitude: 36.88, longitude: 30.70), address: "Kaleiçi, Muratpaşa",
            logoURL: URL(string: "https://example.com/zes.png"), maxPowerKw: 180)
        await store.record(Self.entry("st_001"))
        await store.record(summary)
        #expect(await store.entries().first == summary)

        let data = try #require(defaults?.data(forKey: UserDefaultsSearchHistoryStore.key))
        let records = try #require(try JSONSerialization.jsonObject(with: data) as? [[String: Any]])
        #expect(Set(records[1].keys) == ["kind", "id", "title", "subtitle"])
    }

    @Test("Geçersiz konum okunmaz; kayıt konumsuz döner")
    func invalidCoordinateDropped() async {
        let (store, defaults) = Self.store()
        let json = #"[{"kind": "station", "id": "st_001", "title": "Trugo", "latitude": 120, "longitude": 30}]"#
        defaults?.set(Data(json.utf8), forKey: UserDefaultsSearchHistoryStore.key)
        let entry = await store.entries().first
        #expect(entry?.target == .station(Station.ID("st_001")))
        #expect(entry?.coordinate == nil)
    }

    @Test("Yer kaydı konumuyla saklanır; tümünü silmek geçmişi boşaltır")
    func placeRoundTripAndRemoveAll() async {
        let (store, _) = Self.store()
        let place = SearchHistoryEntry(
            target: .place(PlaceSuggestion.ID("dXJuOm1ieHBvaTox")), title: "Konyaaltı Sahili",
            subtitle: "Konyaaltı, Antalya", coordinate: GeoCoordinate(latitude: 36.86, longitude: 30.63),
            address: "Konyaaltı, Antalya")
        await store.record(Self.entry("st_001"))
        await store.record(place)
        #expect(await store.entries() == [place, Self.entry("st_001")])

        await store.removeAll()
        #expect(await store.entries().isEmpty)
    }

    @Test("Tanınmayan tür ve konumsuz yer kaydı atlanır")
    func unknownKindSkipped() async {
        let (store, defaults) = Self.store()
        let json =
            #"[{"kind": "place", "id": "poi.1", "title": "Migros"}, "#
            + #"{"kind": "station", "id": "st_001", "title": "Trugo"}]"#
        defaults?.set(Data(json.utf8), forKey: UserDefaultsSearchHistoryStore.key)
        #expect(await store.entries().map(\.target) == [.station(Station.ID("st_001"))])
    }
}
