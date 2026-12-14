import Foundation
import Networking
import os

/// Uç nokta testlerinin ağ taklidi: yanıt isteğe göre verilir; giden isteklerin yöntemi, yolu (sürüm öneki olmadan),
/// sorgu parametreleri ve gövdesi kaydedilir. İstemci oturum token'ı gönderir (`StaticTokens`).
struct APIRecorder {
    typealias Route = @Sendable (Request) -> URLProtocolStub.Reply

    /// Kaydedilen bir istek.
    struct Request: Sendable {
        let method: String
        let path: String
        let query: [String: String]
        let body: Data
    }

    let client: APIClient
    private let requests: OSAllocatedUnfairLock<[Request]>

    init(route: @escaping Route) throws {
        let requests = OSAllocatedUnfairLock<[Request]>(initialState: [])
        let baseURL = try URLProtocolStub.register { request in
            let recorded = Request(
                method: request.httpMethod ?? "GET", path: String(request.url?.path().dropFirst("/v1".count) ?? ""),
                query: StationHarness.query(of: request), body: URLProtocolStub.body(of: request))
            requests.withLock { $0.append(recorded) }
            return route(recorded)
        }
        client = APIClient(
            configuration: APIConfiguration(baseURL: baseURL, userAgent: "Onsarj/test"),
            transport: URLSessionTransport(session: URLProtocolStub.session()), tokens: StaticTokens())
        self.requests = requests
    }

    /// Giden istekler, sırayla.
    var recorded: [Request] { requests.withLock { $0 } }

    /// Sözleşmedeki `Error` şemasında hata.
    static func error(_ status: Int, code: String, headers: [String: String] = [:]) -> URLProtocolStub.Reply {
        URLProtocolStub.Reply(
            status, headers: headers, json: #"{"error":{"code":"\#(code)","message":"test","request_id":"r"}}"#)
    }
}
