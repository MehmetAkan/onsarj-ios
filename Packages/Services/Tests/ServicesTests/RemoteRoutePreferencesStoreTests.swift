import Foundation
import Networking
import OnsarjDomain
import Testing
import os

@testable import RoutePlanningService

@Suite("Rota tercihleri: backend deposu, geçiş ve son bilinen değer")
struct RemoteRoutePreferencesStoreTests {
    static let zes = ChargingNetwork.ID("22222222-2222-4222-8222-222222222222")
    static let trugo = ChargingNetwork.ID("33333333-3333-4333-8333-333333333333")
    static let station = Station.ID("44444444-4444-4444-8444-444444444444")
    static let defaultJSON =
        #"{"charge_stops":"optimal","avoid":[],"preferred_network_ids":[],"avoided_network_ids":[]}"#

    /// Backend taklidi: `GET` saklı kaydı döner; `PUT` gövdeyi saklar ve döner, `correctedJSON` verildiyse onu
    /// (sunucunun düzeltmesi). `failure` verilirse her istek onunla biter.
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
                let stored = correctedJSON ?? (String(bytes: request.body, encoding: .utf8) ?? "")
                record.withLock { $0 = stored }
            }
            return URLProtocolStub.Reply(200, json: record.withLock { $0 })
        }

        func fail(_ reply: URLProtocolStub.Reply?) {
            failure.withLock { $0 = reply }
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

    @Test("Okuma sözleşme alanlarını eşler; tanınmayan değerler atlanır; istasyonlar cihazdan eklenir")
    func loadMapsContract() async throws {
        let networks =
            #""preferred_network_ids":["\#(Self.zes.rawValue)"],"#
            + #""avoided_network_ids":["\#(Self.trugo.rawValue)"]"#
        let server = Server(#"{"charge_stops":"fastest","avoid":["tolls","volcanoes","ferries"],\#(networks)}"#)
        let harness = try await Harness(server: server, local: RoutePreferences(avoidedStationIDs: [Self.station]))

        let preferences = try await harness.store.load()

        #expect(
            preferences
                == RoutePreferences(
                    chargeStops: .optimal, avoid: [.tolls, .ferries], preferredNetworks: [Self.zes],
                    avoidedNetworks: [Self.trugo], avoidedStationIDs: [Self.station]))
        #expect(harness.recorder.recorded.map(\.path) == ["/me/route-preferences"])
        #expect(harness.methods == ["GET"])
    }

    @Test("Kayıt nesnenin tamamını gönderir (istasyonlar hariç); sunucunun düzelttiği hal döner, istasyonlar cihazda")
    func saveSendsFullObjectAndReturnsCorrected() async throws {
        let corrected =
            #"{"charge_stops":"fewest","avoid":["highways"],"preferred_network_ids":["\#(Self.zes.rawValue)"],"#
            + #""avoided_network_ids":[]}"#
        let harness = try await Harness(server: Server(correctedJSON: corrected))
        _ = try await harness.store.load()

        let saved = try await harness.store.save(
            RoutePreferences(
                chargeStops: .fewest, avoid: [.highways, .tolls], preferredNetworks: [Self.zes],
                avoidedNetworks: [Self.trugo], avoidedStationIDs: [Self.station]))

        let body = try harness.lastBody()
        #expect(body["charge_stops"] as? String == "fewest")
        #expect(body["avoid"] as? [String] == ["tolls", "highways"])
        #expect(body["preferred_network_ids"] as? [String] == [Self.zes.rawValue])
        #expect(body["avoided_network_ids"] as? [String] == [Self.trugo.rawValue])
        #expect(body.keys.sorted() == ["avoid", "avoided_network_ids", "charge_stops", "preferred_network_ids"])
        #expect(
            saved
                == RoutePreferences(
                    chargeStops: .fewest, avoid: [.highways], preferredNetworks: [Self.zes],
                    avoidedStationIDs: [Self.station]))
        #expect(await harness.local.load() == RoutePreferences(avoidedStationIDs: [Self.station]))
    }

    @Test("Yalnızca istasyonlar değiştiyse istek atılmaz")
    func stationOnlyChangeStaysLocal() async throws {
        let harness = try await Harness()
        let loaded = try await harness.store.load()
        var changed = loaded
        changed.avoidStation(Self.station)

        let saved = try await harness.store.save(changed)

        #expect(saved == changed)
        #expect(harness.methods == ["GET"])
        #expect(await harness.local.load().avoidedStationIDs == [Self.station])
    }

    @Test("Geçiş: backend varsayılan dönerse cihazdaki tercihler bir kez PUT ile taşınır, cihazda istasyonlar kalır")
    func migratesLocalPreferences() async throws {
        let local = RoutePreferences(
            chargeStops: .fewer, avoid: [.tolls], avoidedNetworks: [Self.trugo], avoidedStationIDs: [Self.station])
        let harness = try await Harness(local: local)

        #expect(try await harness.store.load() == local)
        #expect(harness.methods == ["GET", "PUT"])
        #expect(try harness.lastBody()["charge_stops"] as? String == "fewer")
        #expect(await harness.local.load() == RoutePreferences(avoidedStationIDs: [Self.station]))

        #expect(try await harness.store.load() == local)
        #expect(harness.methods == ["GET", "PUT", "GET"])
    }

    @Test("Geçiş: backend'de varsayılandan farklı kayıt varsa backend kazanır, cihazdaki eski kayıt silinir")
    func backendWinsOverLocal() async throws {
        let server = Server(
            #"{"charge_stops":"fewest","avoid":[],"preferred_network_ids":[],"avoided_network_ids":[]}"#)
        let harness = try await Harness(
            server: server, local: RoutePreferences(chargeStops: .fewer, avoidedStationIDs: [Self.station]))

        let preferences = try await harness.store.load()

        #expect(preferences == RoutePreferences(chargeStops: .fewest, avoidedStationIDs: [Self.station]))
        #expect(harness.methods == ["GET"])
        #expect(await harness.local.load() == RoutePreferences(avoidedStationIDs: [Self.station]))
    }

    @Test("Geçiş başarısızsa cihazdaki hal döner ve kayıt kalır; sonraki okumada yeniden denenir")
    func failedMigrationKeepsLocal() async throws {
        let server = Server()
        let local = RoutePreferences(chargeStops: .fewer)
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
        let server = Server(
            #"{"charge_stops":"fewer","avoid":[],"preferred_network_ids":[],"avoided_network_ids":[]}"#)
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

    @Test("Kayıt başarısızsa hata; cihazdaki kayıt ve son bilinen değer değişmez")
    func saveFailureThrows() async throws {
        let server = Server()
        let harness = try await Harness(server: server)
        _ = try await harness.store.load()

        server.fail(APIRecorder.error(422, code: "validation_failed"))
        await #expect(throws: RoutePreferencesError.unavailable) {
            try await harness.store.save(RoutePreferences(chargeStops: .fewest, avoidedStationIDs: [Self.station]))
        }
        #expect(await harness.local.load() == .default)
        server.fail(APIRecorder.error(500, code: "internal_error"))
        #expect(try await harness.store.load() == .default)
    }
}
