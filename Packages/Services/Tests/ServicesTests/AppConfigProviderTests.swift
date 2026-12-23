import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import EntitlementService

@Suite("RemoteAppConfigProvider")
struct AppConfigProviderTests {
    private static let json = """
        {"api_version":"v1","country_codes":["TR"],"energy_model_version":"e1",
         "connector_types":["type2","ccs2","mcs"],"place_categories":["cafe","ev_wash"],
         "planning":{"default_min_soc_fraction":0.1,"default_max_charge_soc_fraction":0.8,"max_via_points":5},
         "notifications":{"push_enabled":true,"kinds":[]},"limits":{"max_vehicles":3},"features":{"community":false}}
        """

    private func provider(suite: String, reply: @escaping URLProtocolStub.Handler) throws -> RemoteAppConfigProvider {
        let api = APIClient(
            configuration: APIConfiguration(baseURL: try URLProtocolStub.register(reply), userAgent: "Onsarj/test"),
            transport: URLSessionTransport(session: URLProtocolStub.session()))
        return RemoteAppConfigProvider(client: api, suiteName: suite)
    }

    @Test("Alınır, eşlenir; tanınmayan soket ve kategori atlanır; kimlik gönderilmez")
    func fetchesAndMaps() async throws {
        let suite = "onsarj.tests.appConfig.\(UUID().uuidString)"
        defer { UserDefaults().removePersistentDomain(forName: suite) }
        let config = try provider(suite: suite) { request in
            #expect(request.url?.path() == "/v1/app-config")
            #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
            return URLProtocolStub.Reply(200, json: Self.json)
        }
        #expect(await config.currentConfig() == nil)
        await config.refresh()
        let value = try #require(await config.currentConfig())
        #expect(value.connectorTypes == [.type2, .ccs2])
        #expect(value.placeCategories == [.cafe])
        #expect(value.limits == ["max_vehicles": 3])
        #expect(value.isEnabled("community") == false)
        #expect(value.isEnabled("trips") == false, "Yanıtta olmayan anahtar kapalı sayılır")
        let planning = AppConfig.Planning(defaultMinSOCFraction: 0.1, defaultMaxChargeSOCFraction: 0.8, maxViaPoints: 5)
        #expect(value.planning == planning)
    }

    @Test("Alınamazsa cihazdaki son bilinen değer kullanılır")
    func fallsBackToLastKnown() async throws {
        let suite = "onsarj.tests.appConfig.\(UUID().uuidString)"
        defer { UserDefaults().removePersistentDomain(forName: suite) }
        try await provider(suite: suite) { _ in URLProtocolStub.Reply(200, json: Self.json) }.refresh()

        let offline = try provider(suite: suite) { _ in throw URLError(.notConnectedToInternet) }
        await offline.refresh()
        #expect(await offline.currentConfig()?.limits == ["max_vehicles": 3])
    }

    @Test("Hiç alınamadıysa ve cihazda yoksa değer yoktur")
    func noValue() async throws {
        let suite = "onsarj.tests.appConfig.\(UUID().uuidString)"
        defer { UserDefaults().removePersistentDomain(forName: suite) }
        let config = try provider(suite: suite) { _ in URLProtocolStub.Reply(500, json: "") }
        await config.refresh()
        #expect(await config.currentConfig() == nil)
    }

    @Test("Yasal belgeler eşlenir; tanınmayan tür, https olmayan adres ve 1–32 dışı sürüm atlanır; alan yoksa boş")
    func legalDocuments() async throws {
        let suite = "onsarj.tests.appConfig.\(UUID().uuidString)"
        defer {
            UserDefaults().removePersistentDomain(forName: suite)
            UserDefaults().removePersistentDomain(forName: suite + ".2")
        }
        let documents = """
            ,"legal_documents":[
              {"kind":"terms","version":"2026-11","url":"https://example.com/terms"},
              {"kind":"cookies","version":"1","url":"https://example.com/cookies"},
              {"kind":"privacy","version":"2026-11","url":"http://example.com/privacy"},
              {"kind":"marketing","version":"\(String(repeating: "9", count: 33))","url":"https://example.com/m"}]}
            """
        let json = String(Self.json.dropLast()) + documents
        let config = try provider(suite: suite) { _ in URLProtocolStub.Reply(200, json: json) }
        await config.refresh()
        let value = try #require(await config.currentConfig())
        #expect(value.legalDocuments.map(\.kind) == [.terms])
        #expect(value.legalDocument(.terms)?.version == "2026-11")

        let withoutField = try provider(suite: suite + ".2") { _ in URLProtocolStub.Reply(200, json: Self.json) }
        await withoutField.refresh()
        #expect(try #require(await withoutField.currentConfig()).legalDocuments.isEmpty)
    }
}
