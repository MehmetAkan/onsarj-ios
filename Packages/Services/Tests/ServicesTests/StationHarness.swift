import Foundation
import Networking
import os

@testable import StationService

/// İstasyon testlerinin ağ taklidi: yanıt yola göre verilir; giden isteklerin yolu ve sorgu parametreleri kaydedilir.
struct StationHarness {
    typealias Route = @Sendable (_ path: String, _ query: [String: String]) -> URLProtocolStub.Reply

    let repository: RemoteStationRepository
    let catalog: RemoteChargingNetworkCatalog
    /// Kaydedilen bir istek.
    private struct Request {
        let path: String
        let query: [String: String]
        let authorized: Bool
    }

    private let requests: OSAllocatedUnfairLock<[Request]>

    init(route: @escaping Route) throws {
        let requests = OSAllocatedUnfairLock<[Request]>(initialState: [])
        let baseURL = try URLProtocolStub.register { request in
            let path = String(request.url?.path().dropFirst("/v1".count) ?? "")
            let query = Self.query(of: request)
            let authorized = request.value(forHTTPHeaderField: "Authorization") != nil
            requests.withLockUnchecked { $0.append(Request(path: path, query: query, authorized: authorized)) }
            return route(path, query)
        }
        let client = APIClient(
            configuration: APIConfiguration(baseURL: baseURL, userAgent: "Onsarj/test"),
            transport: URLSessionTransport(session: URLProtocolStub.session()), tokens: StaticTokens())
        repository = RemoteStationRepository(client: client)
        catalog = RemoteChargingNetworkCatalog(client: client)
        self.requests = requests
    }

    /// Giden isteklerin yolları.
    var paths: [String] { requests.withLockUnchecked { $0.map(\.path) } }

    /// Son isteğin sorgu parametreleri.
    var lastQuery: [String: String] { requests.withLockUnchecked { $0.last?.query ?? [:] } }

    /// İsteklerin sorgu parametreleri, sırayla.
    var queries: [[String: String]] { requests.withLockUnchecked { $0.map(\.query) } }

    /// Son istek token taşıyor muydu.
    var lastAuthorized: Bool { requests.withLockUnchecked { $0.last?.authorized ?? false } }

    static func query(of request: URLRequest) -> [String: String] {
        guard let url = request.url, let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        else { return [:] }
        return Dictionary(items.map { ($0.name, $0.value ?? "") }) { _, last in last }
    }

    static func ok(_ json: String) -> URLProtocolStub.Reply {
        URLProtocolStub.Reply(200, json: json)
    }

    /// Sözleşmedeki özet; eksik alanlar verilenlerle değişir.
    static func summary(
        id: String = "11111111-1111-4111-8111-111111111111",
        status: String = "available",
        network: String = #""network_id":"22222222-2222-4222-8222-222222222222","network_name":"ZES","#
            + #""network_logo_url":"https://cdn.example.com/zes.png""#,
        extra: String = ""
    ) -> String {
        #"{"id":"\#(id)","name":"ZES Lara","longitude":30.74,"latitude":36.87,\#(network),"max_power_kw":180,"#
            + #""connector_types":["ccs2","type2"],"evse_count":4,"status":"\#(status)"\#(extra)}"#
    }
}
