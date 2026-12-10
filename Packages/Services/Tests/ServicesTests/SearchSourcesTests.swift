import Foundation
import OnsarjDomain
import Testing

@testable import PlaceService
@testable import StationService

@Suite("Arama kaynakları: istasyon araması, geçmiş deposu ve sahte yer araması")
struct SearchSourcesTests {
    private static func store() -> (UserDefaultsSearchHistoryStore, UserDefaults?) {
        let suite = "onsarj.tests.searchHistory.\(UUID().uuidString)"
        return (UserDefaultsSearchHistoryStore(suiteName: suite), UserDefaults(suiteName: suite))
    }

    private static func entry(_ id: String) -> SearchHistoryEntry {
        SearchHistoryEntry(target: .station(Station.ID(id)), title: "İstasyon \(id)", subtitle: "Trugo")
    }

    @Test("İstasyon araması: ad veya ağ adı, aksan duyarsız; adı sorguyla başlayan önce; sınırlı")
    func stationSearch() async throws {
        let repository = FixtureStationRepository()
        let zes = try await repository.searchStations(matching: "zes", limit: 3)
        #expect(zes.count == 3)
        #expect(zes.allSatisfy { $0.network.name == "ZES" })

        let accent = try await repository.searchStations(matching: "esarj", limit: 5)
        #expect(!accent.isEmpty && accent.allSatisfy { $0.network.name == "Eşarj" })
        let single = try await repository.searchStations(matching: "Işıklar", limit: 5)
        #expect(single.map(\.id.rawValue) == ["st_003"])

        let byNetwork = try await repository.searchStations(matching: "Shell Recharge", limit: 10)
        #expect(byNetwork.allSatisfy { $0.network.name == "Shell Recharge" } && !byNetwork.isEmpty)
        #expect(try await repository.searchStations(matching: "  ", limit: 3).isEmpty)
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

    @Test("Geçmişte koordinat saklanmaz: kayıtta yalnızca tür, kimlik, ad ve alt başlık")
    func historyHasNoCoordinate() async throws {
        let (store, defaults) = Self.store()
        await store.record(Self.entry("st_001"))
        let data = try #require(defaults?.data(forKey: UserDefaultsSearchHistoryStore.key))
        let records = try #require(try JSONSerialization.jsonObject(with: data) as? [[String: Any]])
        #expect(Set(records[0].keys) == ["kind", "id", "title", "subtitle"])
    }

    @Test("Tanınmayan türdeki kayıt atlanır")
    func unknownKindSkipped() async {
        let (store, defaults) = Self.store()
        let json =
            #"[{"kind": "place", "id": "poi.1", "title": "Migros"}, "#
            + #"{"kind": "station", "id": "st_001", "title": "Trugo"}]"#
        defaults?.set(Data(json.utf8), forKey: UserDefaultsSearchHistoryStore.key)
        #expect(await store.entries().map(\.target) == [.station(Station.ID("st_001"))])
    }

    @Test("Sahte yer araması: önerilerde koordinat yok, çözünce koordinatlı yer; bilinmeyen kimlik bulunamaz")
    func fixturePlaceSearch() async throws {
        let search = FixturePlaceSearch()
        let suggestions = try await search.suggestions(for: "Gazi", near: nil)
        #expect(suggestions.map(\.title) == ["Gaziantep"])
        let point = try await search.resolve(suggestions[0].id)
        #expect(point.displayName == "Gaziantep" && point.coordinate != nil)
        await #expect(throws: PlaceSearchError.notFound) {
            try await search.resolve(PlaceSuggestion.ID("unknown"))
        }
    }
}
