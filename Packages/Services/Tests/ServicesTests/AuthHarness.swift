import Foundation
import Networking
import OnsarjDomain
import os

@testable import AuthService

/// Kimlik testlerinin ortak yanıtları: sözleşmedeki şemalar (`Tokens`, `Session`, `User`, `Error`).
enum AuthStub {
    static let now = Date(timeIntervalSince1970: 1_797_071_400)

    /// Yol ve isteğe göre yanıt.
    typealias Route = @Sendable (String, URLRequest) -> URLProtocolStub.Reply

    /// Ön ek token'ları ayırt eder.
    static func tokensJSON(_ prefix: String) -> String {
        """
        {"access_token":"\(prefix)-access","access_expires_at":"2026-12-12T11:30:00Z",
         "refresh_token":"\(prefix)-refresh","refresh_expires_at":"2027-01-12T10:30:00Z"}
        """
    }

    static func userJSON(
        id: String = "u-1", kind: String = "guest", phone: String? = nil, fullName: String? = nil
    ) -> String {
        let phone = phone.map { "\"\($0)\"" } ?? "null"
        let name = fullName.map { "\"\($0)\"" } ?? "null"
        return """
            {"id":"\(id)","kind":"\(kind)","phone":\(phone),"full_name":\(name),"locale":"tr",
             "created_at":"2026-12-12T10:30:00.000Z"}
            """
    }

    static func sessionJSON(
        _ prefix: String, id: String = "u-1", user: String? = nil, isNewUser: Bool = true
    ) -> String {
        #"{"user":\#(user ?? userJSON(id: id)),"tokens":\#(tokensJSON(prefix)),"is_new_user":\#(isNewUser)}"#
    }

    static func stored(
        _ prefix: String,
        kind: StoredSession.Kind = .registered,
        refreshExpiresAt: Date = now.addingTimeInterval(86_400),
        needsName: Bool = false
    ) -> StoredSession {
        StoredSession(
            userID: UserAccount.ID("u-0"), kind: kind,
            tokens: SessionTokens(
                accessToken: "\(prefix)-access", accessExpiresAt: now, refreshToken: "\(prefix)-refresh",
                refreshExpiresAt: refreshExpiresAt),
            needsName: needsName)
    }

    /// `/auth/guest` misafir oturumu döner, diğer yollar `otherwise`.
    static func guest(id: String = "u-1", otherwise: URLProtocolStub.Reply) -> Route {
        { path, _ in path == "/auth/guest" ? URLProtocolStub.Reply(201, json: sessionJSON("g", id: id)) : otherwise }
    }

    static func error(_ status: Int, _ code: String, headers: [String: String] = [:]) -> URLProtocolStub.Reply {
        URLProtocolStub.Reply(
            status, headers: headers.merging(["X-Request-ID": "req-\(code)"]) { current, _ in current },
            json: #"{"error":{"code":"\#(code)","message":"x","request_id":"req-\#(code)"}}"#)
    }

    /// Akışın ilk değeri; bir saniyede gelmezse `nil`.
    static func first<Element: Sendable>(of stream: AsyncStream<Element>) async -> Element? {
        await withTaskGroup(of: Element?.self) { group in
            group.addTask {
                var iterator = stream.makeAsyncIterator()
                return await iterator.next()
            }
            group.addTask {
                try? await Task.sleep(for: .seconds(1))
                return nil
            }
            let first = await group.next().flatMap { $0 }
            group.cancelAll()
            return first
        }
    }
}

/// Ağ taklidi, oturum yöneticisi ve ona bağlı istemci; `route` yolu (sürüm öneki olmadan) ve isteği alır.
struct AuthHarness {
    let manager: SessionManager
    let api: APIClient
    let store: InMemorySessionStore
    private let requests: OSAllocatedUnfairLock<[(path: String, request: URLRequest)]>

    init(
        store: InMemorySessionStore = InMemorySessionStore(),
        now: @escaping @Sendable () -> Date = { AuthStub.now },
        route: @escaping AuthStub.Route
    ) throws {
        let requests = OSAllocatedUnfairLock<[(path: String, request: URLRequest)]>(initialState: [])
        let baseURL = try URLProtocolStub.register { request in
            let path = String(request.url?.path().dropFirst("/v1".count) ?? "")
            requests.withLock { $0.append((path, request)) }
            return route(path, request)
        }
        let configuration = APIConfiguration(baseURL: baseURL, userAgent: "Onsarj/test")
        let transport = URLSessionTransport(session: URLProtocolStub.session())
        let manager = SessionManager(
            store: store, client: APIClient(configuration: configuration, transport: transport), now: now)
        self.manager = manager
        self.store = store
        self.requests = requests
        api = APIClient(configuration: configuration, transport: transport, tokens: manager)
    }

    func count(_ path: String) -> Int {
        requests.withLock { $0.filter { $0.path == path }.count }
    }

    /// Yola giden son isteğin `Authorization` başlığı.
    func authorization(of path: String) -> String? {
        requests.withLock { $0.last { $0.path == path }?.request.value(forHTTPHeaderField: "Authorization") }
    }

    /// Yola giden son isteğin JSON gövdesi, karışık değer türleriyle (ör. `Bool`).
    func object(of path: String) -> [String: Any] {
        let request = requests.withLock { $0.last { $0.path == path }?.request }
        let data = request.map(URLProtocolStub.body(of:)) ?? Data()
        return (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    /// Yola giden son isteğin JSON gövdesi.
    func body(of path: String) -> [String: String] {
        let request = requests.withLock { $0.last { $0.path == path }?.request }
        let data = request.map(URLProtocolStub.body(of:)) ?? Data()
        return (try? JSONSerialization.jsonObject(with: data) as? [String: String]) ?? [:]
    }
}
