import Foundation
import Networking
import OnsarjDomain
import Testing
import os

@testable import RoutePlanningService

@Suite("Rota tercihleri: backend deposu, istasyonlar, geçiş ve son bilinen değer")
struct RemoteRoutePreferencesStoreTests {
    static let zes = ChargingNetwork.ID("22222222-2222-4222-8222-222222222222")
    static let trugo = ChargingNetwork.ID("33333333-3333-4333-8333-333333333333")
    static let station = Station.ID("44444444-4444-4444-8444-444444444444")
    static let other = Station.ID("55555555-5555-4555-8555-555555555555")
    static let defaultJSON =
        #"{"charge_stops":"optimal","avoid":[],"preferred_network_ids":[],"avoided_network_ids":[],"#
        + #""avoided_station_ids":[],"updated_at":null}"#

    /// `updated_at`'i dolu (kullanıcı kaydetmiş) bir kayıt.
    static func storedJSON(_ fields: String) -> String {
        #"{\#(fields),"updated_at":"2026-12-20T10:00:00Z"}"#
    }

    /// Backend taklidi: `GET` saklı kaydı döner; `PUT` gövdeyi `updated_at` ile saklar ve döner, `correctedJSON`
    /// verildiyse onu (sunucunun düzeltmesi). `failure` verilirse her istek onunla biter.
    final class Server: Sendable {
        let record: OSAllocatedUnfairLock<String>
        let failure = OSAllocatedUnfairLock<URLProtocolStub.Reply?>(initialState: nil)
        let correctedJSON: String?

        init(_ record: String = RemoteRoutePreferencesStoreTests.defaultJSON, correctedJSON: String? = nil) {
            self.record = OSAllocatedUnfairLock(initialState: record)
            self.correctedJSON = correctedJSON
        }

        func reply(_ request: APIRecorder.Request) -> URLProtocolStub.Reply {
            if let failure = failure.withLock({ $0 }) { return failure }
            if request.method == "PUT" {
                let stored = correctedJSON ?? Self.stamped(request.body)
                record.withLock { $0 = stored }
            }
            return URLProtocolStub.Reply(200, json: record.withLock { $0 })
        }

        func fail(_ reply: URLProtocolStub.Reply?) {
            failure.withLock { $0 = reply }
        }

        private static func stamped(_ body: Data) -> String {
            guard var object = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any] else { return "" }
            object["updated_at"] = "2026-12-20T10:00:00Z"
            let data = (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
            return String(bytes: data, encoding: .utf8) ?? ""
        }
    }

    struct Harness {
        let store: RemoteRoutePreferencesStore
        let local: UserDefaultsRoutePreferencesStore
        let recorder: APIRecorder

        init(server: Server = Server(), local preferences: RoutePreferences? = nil) async throws {
            let local = UserDefaultsRoutePreferencesStore(suiteName: "onsarj.tests.remotePreferences.\(UUID())")
            if let preferences { await local.save(preferences) }
            recorder = try APIRecorder { server.reply($0) }
            self.local = local
            store = RemoteRoutePreferencesStore(client: recorder.client, local: local)
        }

        var methods: [String] { recorder.recorded.map(\.method) }

        func lastBody() throws -> [String: Any] {
            let body = try #require(recorder.recorded.last { $0.method == "PUT" }?.body)
            return try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        }
    }

    @Test("Okuma sözleşme alanlarını eşler, istasyonlar dahil; tanınmayan değerler atlanır")
    func loadMapsContract() async throws {
        let fields =
            #""charge_stops":"fastest","avoid":["tolls","volcanoes","ferries","unpaved"],"#
            + #""preferred_network_ids":["\#(Self.zes.rawValue)"],"avoided_network_ids":["\#(Self.trugo.rawValue)"],"#
            + #""avoided_station_ids":["\#(Self.station.rawValue)"]"#
        let harness = try await Harness(server: Server(Self.storedJSON(fields)))

        let preferences = try await harness.store.load()

        #expect(
            preferences
                == RoutePreferences(
                    chargeStops: .optimal, avoid: [.tolls, .ferries, .unpaved], preferredNetworks: [Self.zes],
                    avoidedNetworks: [Self.trugo], avoidedStationIDs: [Self.station]))
        #expect(harness.recorder.recorded.map(\.path) == ["/me/route-preferences"])
        #expect(harness.methods == ["GET"])
    }

    @Test("Kayıt nesnenin tamamını, istasyonlar dahil, gönderir; sunucunun düzelttiği hal döner")
    func saveSendsFullObjectAndReturnsCorrected() async throws {
        let corrected = Self.storedJSON(
            #""charge_stops":"fewest","avoid":["highways"],"preferred_network_ids":["\#(Self.zes.rawValue)"],"#
                + #""avoided_network_ids":[],"avoided_station_ids":["\#(Self.station.rawValue)"]"#)
        let harness = try await Harness(server: Server(correctedJSON: corrected))
        _ = try await harness.store.load()

        let saved = try await harness.store.save(
            RoutePreferences(
                chargeStops: .fewest, avoid: [.unpaved, .highways, .tolls], preferredNetworks: [Self.zes],
                avoidedNetworks: [Self.trugo], avoidedStationIDs: [Self.station, Self.station]))

        let body = try harness.lastBody()
        #expect(body["charge_stops"] as? String == "fewest")
        #expect(body["avoid"] as? [String] == ["tolls", "highways", "unpaved"])
        #expect(body["avoided_network_ids"] as? [String] == [Self.trugo.rawValue])
        #expect(body["avoided_station_ids"] as? [String] == [Self.station.rawValue])
        #expect(
            saved
                == RoutePreferences(
                    chargeStops: .fewest, avoid: [.highways], preferredNetworks: [Self.zes],
                    avoidedStationIDs: [Self.station]))
    }

    @Test("Değişmemiş hal için istek atılmaz; istasyon değişikliği backend'e gider")
    func stationChangeIsSaved() async throws {
        let harness = try await Harness()
        let loaded = try await harness.store.load()
        #expect(try await harness.store.save(loaded) == loaded)
        #expect(harness.methods == ["GET"])

        var changed = loaded
        changed.avoidStation(Self.station)
        #expect(try await harness.store.save(changed) == changed)
        #expect(harness.methods == ["GET", "PUT"])
        #expect(try harness.lastBody()["avoided_station_ids"] as? [String] == [Self.station.rawValue])
    }

    @Test("Geçiş: backend'de kayıt yoksa cihazdaki tercihler ve istasyonlar bir kez taşınır, cihazdaki kayıt silinir")
    func migratesLocalPreferences() async throws {
        let local = RoutePreferences(
            chargeStops: .fewer, avoid: [.tolls], avoidedNetworks: [Self.trugo], avoidedStationIDs: [Self.station])
        let harness = try await Harness(local: local)

        #expect(try await harness.store.load() == local)
        #expect(harness.methods == ["GET", "PUT"])
        #expect(try harness.lastBody()["charge_stops"] as? String == "fewer")
        #expect(try harness.lastBody()["avoided_station_ids"] as? [String] == [Self.station.rawValue])
        #expect(await harness.local.load() == .default)

        #expect(try await harness.store.load() == local)
        #expect(harness.methods == ["GET", "PUT", "GET"])
    }

    @Test("Geçiş: backend'de kayıt varsa onun tercihleri kalır, istasyonlar birleşir (önce backend'dekiler)")
    func backendWinsAndStationsMerge() async throws {
        let fields =
            #""charge_stops":"optimal","avoid":[],"preferred_network_ids":[],"avoided_network_ids":[],"#
            + #""avoided_station_ids":["\#(Self.other.rawValue)"]"#
        let harness = try await Harness(
            server: Server(Self.storedJSON(fields)),
            local: RoutePreferences(chargeStops: .fewer, avoidedStationIDs: [Self.station, Self.other]))

        let preferences = try await harness.store.load()

        #expect(preferences == RoutePreferences(avoidedStationIDs: [Self.other, Self.station]))
        #expect(harness.methods == ["GET", "PUT"])
        #expect(await harness.local.load() == .default)
    }

    @Test("Geçiş: cihazdaki kayıt backend'e bir şey eklemiyorsa istek atılmaz, kayıt silinir")
    func migrationWithoutChange() async throws {
        let fields =
            #""charge_stops":"fewest","avoid":[],"preferred_network_ids":[],"avoided_network_ids":[],"#
            + #""avoided_station_ids":[]"#
        let harness = try await Harness(
            server: Server(Self.storedJSON(fields)), local: RoutePreferences(chargeStops: .fewer))

        #expect(try await harness.store.load() == RoutePreferences(chargeStops: .fewest))
        #expect(harness.methods == ["GET"])
        #expect(await harness.local.load() == .default)
    }

    @Test("Geçiş: birleşen istasyonlar en çok 50")
    func mergedStationsAreCapped() {
        let remote = (0..<30).map { Station.ID("remote-\($0)") }
        let local = (0..<30).map { Station.ID("local-\($0)") }
        let merged = RemoteRoutePreferencesStore.migrated(
            RoutePreferences(avoidedStationIDs: local), into: RoutePreferences(avoidedStationIDs: remote),
            remoteIsStored: true)
        #expect(merged.avoidedStationIDs == remote + local.prefix(20))
    }

    @Test("Geçiş başarısızsa birleşmiş hal döner ve cihazdaki kayıt kalır; sonraki okumada yeniden denenir")
    func failedMigrationKeepsLocal() async throws {
        let server = Server()
        let local = RoutePreferences(chargeStops: .fewer, avoidedStationIDs: [Self.station])
        let harness = try await Harness(server: server, local: local)
        let failing = try APIRecorder { request in
            request.method == "PUT" ? APIRecorder.error(503, code: "unavailable") : server.reply(request)
        }
        let store = RemoteRoutePreferencesStore(client: failing.client, local: harness.local)

        #expect(try await store.load() == local)
        #expect(await harness.local.load() == local)
        #expect(failing.recorded.map(\.method) == ["GET", "PUT"])

        #expect(try await harness.store.load() == local)
        #expect(harness.methods == ["GET", "PUT"])
        #expect(await harness.local.load() == .default)
    }

    @Test("Okuma başarısız: son bilinen değer yoksa hata (bağlantı yok → offline, sunucu → unavailable), varsa o döner")
    func loadFailureUsesLastKnown() async throws {
        let fields =
            #""charge_stops":"fewer","avoid":[],"preferred_network_ids":[],"avoided_network_ids":[],"#
            + #""avoided_station_ids":[]"#
        let server = Server(Self.storedJSON(fields))
        let harness = try await Harness(server: server)

        server.fail(APIRecorder.error(500, code: "internal_error"))
        await #expect(throws: RoutePreferencesError.unavailable) { try await harness.store.load() }

        server.fail(nil)
        #expect(try await harness.store.load().chargeStops == .fewer)
        server.fail(APIRecorder.error(503, code: "unavailable"))
        #expect(try await harness.store.load().chargeStops == .fewer)
        #expect(RemoteRoutePreferencesStore.mapped(APIError.offline) == .offline)
        #expect(RemoteRoutePreferencesStore.mapped(APIError.timedOut) == .offline)
    }

    @Test("Kayıt başarısızsa hata (istasyon değişikliği dahil); son bilinen değer değişmez")
    func saveFailureThrows() async throws {
        let server = Server()
        let harness = try await Harness(server: server)
        _ = try await harness.store.load()

        server.fail(APIRecorder.error(422, code: "validation_failed"))
        await #expect(throws: RoutePreferencesError.unavailable) {
            try await harness.store.save(RoutePreferences(avoidedStationIDs: [Self.station]))
        }
        server.fail(APIRecorder.error(500, code: "internal_error"))
        #expect(try await harness.store.load() == .default)
    }
}
