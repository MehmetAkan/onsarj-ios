import Foundation
import OnsarjDomain
import Testing

@testable import RoutePlanningService

/// Her test kendi suite'ini açar ve bitince siler; testler birbirini ve uygulamayı etkilemez.
@Suite("UserDefaultsRoutePreferencesStore")
struct RoutePreferencesStoreTests {
    private let suiteName = "onsarj.tests.routePreferences.\(UUID().uuidString)"

    private func withStore(_ body: (UserDefaultsRoutePreferencesStore) async throws -> Void) async rethrows {
        defer { UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName) }
        try await body(UserDefaultsRoutePreferencesStore(suiteName: suiteName))
    }

    private func write(_ json: String) {
        UserDefaults(suiteName: suiteName)?.set(Data(json.utf8), forKey: UserDefaultsRoutePreferencesStore.key)
    }

    @Test("Kaydedilen tercihler aynen okunur")
    func roundTrip() async {
        await withStore { store in
            let preferences = RoutePreferences(
                chargeStops: .fewest,
                avoid: [.tolls, .borders, .unpaved],
                preferredNetworks: [network("b"), network("a")],
                avoidedNetworks: [network("f"), network("c")]
            )
            await store.save(preferences)
            #expect(await store.load() == preferences)
        }
    }

    @Test("Sıfırlanınca varsayılan tercihler okunur")
    func reset() async {
        await withStore { store in
            await store.save(RoutePreferences(chargeStops: .fewest, avoid: [.highways]))
            store.reset()
            #expect(await store.load() == .default)
        }
    }

    @Test("Kalıcı kaçınılan istasyonlar sırasıyla saklanır")
    func avoidedStationsRoundTrip() async {
        await withStore { store in
            var preferences = RoutePreferences.default
            preferences.avoidStation(Station.ID("st_051"))
            preferences.avoidStation(Station.ID("st_050"))
            await store.save(preferences)
            #expect(await store.load().avoidedStationIDs == [Station.ID("st_051"), Station.ID("st_050")])
        }
    }

    @Test("Kaçınılan istasyonlar eklenmeden önceki kayıt bozulmadan okunur")
    func recordWithoutAvoidedStations() async {
        await withStore { store in
            write(
                #"{"chargeStops":"fewer","avoid":["tolls"],"preferredNetworks":["\#(network("a").rawValue)"],"#
                    + #""avoidedNetworks":["\#(network("b").rawValue)"]}"#)
            let preferences = await store.load()
            #expect(preferences.chargeStops == .fewer && preferences.avoid == [.tolls])
            #expect(preferences.preferredNetworks == [network("a")])
            #expect(preferences.avoidedNetworks == [network("b")])
            #expect(preferences.avoidedStationIDs.isEmpty)
        }
    }

    @Test("Kayıt yoksa varsayılan")
    func emptyIsDefault() async {
        await withStore { store in
            #expect(await store.load() == .default)
        }
    }

    @Test("Bozuk kayıt varsayılan verir")
    func corruptIsDefault() async {
        await withStore { store in
            write("bozuk")
            #expect(await store.load() == .default)
        }
    }

    @Test("Bilinmeyen kaçınma değeri atlanır, diğerleri okunur")
    func unknownAvoidanceIsSkipped() async {
        await withStore { store in
            write(
                """
                {"chargeStops":"fewer","avoid":["tolls","volcanoes","ferries"],
                 "preferredNetworks":["4e0c7a10-0000-4000-8000-000000000001"],
                 "avoidedNetworks":["4e0c7a10-0000-4000-8000-000000000002"]}
                """
            )
            let expected = RoutePreferences(
                chargeStops: .fewer,
                avoid: [.tolls, .ferries],
                preferredNetworks: [ChargingNetwork.ID("4e0c7a10-0000-4000-8000-000000000001")],
                avoidedNetworks: [ChargingNetwork.ID("4e0c7a10-0000-4000-8000-000000000002")]
            )
            #expect(await store.load() == expected)
        }
    }

    @Test("Güçlü tercih kaldırılmadan önceki kayıt biçimi okunur; yalnızca kimlik alınır")
    func legacyPreferredFormat() async {
        await withStore { store in
            write(
                """
                {"chargeStops":"optimal","avoid":[],
                 "preferredNetworks":[{"id":"4e0c7a10-0000-4000-8000-000000000001","isStrong":true},
                                      {"id":"4e0c7a10-0000-4000-8000-000000000002","isStrong":false}],
                 "avoidedNetworks":[]}
                """
            )
            let expected = RoutePreferences(preferredNetworks: [
                ChargingNetwork.ID("4e0c7a10-0000-4000-8000-000000000001"),
                ChargingNetwork.ID("4e0c7a10-0000-4000-8000-000000000002"),
            ])
            #expect(await store.load() == expected)
        }
    }

    @Test("Bilinmeyen durak stratejisi optimal'e düşer")
    func unknownStrategyIsOptimal() async {
        await withStore { store in
            write(#"{"chargeStops":"never","avoid":[],"preferredNetworks":[],"avoidedNetworks":[]}"#)
            #expect(await store.load() == .default)
        }
    }

    @Test("Eski (UUID olmayan) ağ kimlikleri bir kez atılır ve kayıt temizlenmiş haliyle yazılır")
    func dropsLegacyNetworkIDs() async throws {
        let zes = "4e0c7a10-0000-4000-8000-000000000001"
        try await withStore { store in
            write(
                #"{"chargeStops":"fewer","avoid":[],"preferredNetworks":["net_zes","\#(zes)"],"#
                    + #""avoidedNetworks":["net_trugo"],"avoidedStationIds":["st_001"]}"#)
            let preferences = await store.load()
            #expect(preferences.preferredNetworks == [ChargingNetwork.ID(zes)])
            #expect(preferences.avoidedNetworks.isEmpty)
            #expect(preferences.avoidedStationIDs == [Station.ID("st_001")])
            #expect(preferences.chargeStops == .fewer)
            let data = try #require(
                UserDefaults(suiteName: suiteName)?.data(forKey: UserDefaultsRoutePreferencesStore.key))
            let stored = try #require(String(bytes: data, encoding: .utf8))
            #expect(!stored.contains("net_"))
            #expect(await store.load() == preferences)
        }
    }
}

/// Testlerin ağ kimliği: son hanesi verilen UUID (yalnızca UUID biçimli kimlikler okunur).
private func network(_ suffix: String) -> ChargingNetwork.ID {
    ChargingNetwork.ID("00000000-0000-4000-8000-00000000000\(suffix)")
}
