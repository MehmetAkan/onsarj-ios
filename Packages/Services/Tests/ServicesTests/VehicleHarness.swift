import Foundation
import Networking
import os

@testable import VehicleService

/// Araç testlerinin sabit token'ı; yenileme istenmez.
struct StaticTokens: AccessTokenProviding {
    func accessToken() async -> String? { "test-access" }

    func refreshedAccessToken(replacing rejected: String) async throws -> String {
        throw APIError.offline
    }
}

/// Ağ taklidi ve ona bağlı istemci; `route` yöntemi ve yolu (sürüm öneki olmadan) alır. Giden istekler kaydedilir.
struct VehicleHarness {
    typealias Route = @Sendable (_ method: String, _ path: String) -> URLProtocolStub.Reply

    /// Kaydedilen istek: yöntem, yol (`/v1` olmadan) ve gövde.
    struct SentRequest: Sendable {
        let method: String
        let path: String
        let body: Data
    }

    let client: APIClient
    private let requests: OSAllocatedUnfairLock<[SentRequest]>

    init(route: @escaping Route) throws {
        let requests = OSAllocatedUnfairLock<[SentRequest]>(initialState: [])
        let baseURL = try URLProtocolStub.register { request in
            let path = String(request.url?.path().dropFirst("/v1".count) ?? "")
            let method = request.httpMethod ?? ""
            let sent = SentRequest(method: method, path: path, body: URLProtocolStub.body(of: request))
            requests.withLock { $0.append(sent) }
            return route(method, path)
        }
        let configuration = APIConfiguration(baseURL: baseURL, userAgent: "Onsarj/test")
        client = APIClient(
            configuration: configuration, transport: URLSessionTransport(session: URLProtocolStub.session()),
            tokens: StaticTokens())
        self.requests = requests
    }

    /// Giden isteklerin "YÖNTEM /yol" listesi.
    var sent: [String] {
        requests.withLock { $0.map { "\($0.method) \($0.path)" } }
    }

    /// Son isteğin JSON gövdesi.
    func lastBody() -> [String: Any] {
        let data = requests.withLock { $0.last?.body } ?? Data()
        return (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    static func error(_ status: Int, _ code: String, fields: [String: String]? = nil) -> URLProtocolStub.Reply {
        let fieldsJSON = fields.flatMap { try? JSONSerialization.data(withJSONObject: $0) }
            .flatMap { String(bytes: $0, encoding: .utf8) }
        let extra = fieldsJSON.map { #","fields":\#($0)"# } ?? ""
        return URLProtocolStub.Reply(
            status, headers: ["X-Request-ID": "req-\(code)"],
            json: #"{"error":{"code":"\#(code)","message":"yedek","request_id":"req-\#(code)"\#(extra)}}"#)
    }
}

#if DEBUG
/// Fixture backend'e bağlı gerçek depo ve katalog: istekler `FixtureTransport` ile bellekte yanıtlanır.
struct FixtureVehicleHarness {
    let repository: RemoteVehicleRepository
    let catalog: RemoteVehicleCatalog

    init(scenario: FixtureScenario = .default, imageURL: URL? = nil) {
        let backend = FixtureVehicleBackend(scenario: scenario, imageURL: imageURL)
        let client = APIClient(
            configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: backend.routes),
            tokens: StaticTokens())
        repository = RemoteVehicleRepository(fixtureClient: client)
        catalog = RemoteVehicleCatalog(client: client)
    }
}
#endif
