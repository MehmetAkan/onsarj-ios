#if DEBUG
import Foundation

/// Debug'da ağa çıkmayan taşıyıcı (K-23): istekleri yöntem ve yola göre fixture yanıtlarına çevirir. UI testleri
/// (`-onsarjBackend fixture`) ve birim testleri internetsiz koşar; `APIClient`'in başlık, kimlik, hata ve çözme yolu
/// gerçek ağdaki gibi çalışır.
///
/// Her yanıta `X-Request-ID` eklenir; `Content-Type` verilmediyse `application/json`dur. SSE uçları
/// `Response.eventStream` ile bütün akışı tek seferde döner (`HTTPTransport.stream`'in varsayılanı). Tanımsız uç
/// nokta sözleşmedeki `Error` şemasıyla `404 not_found` döner.
/// Yoldaki `{ad}` biçimli bölüm bir yol parametresidir ve boş olmayan herhangi bir bölümle eşleşir
/// (ör. "/me/vehicles/{id}"); yanıtlayan değerleri `pathSegments(of:)` ile okur.
public struct FixtureTransport: HTTPTransport {
    /// Bir uç noktanın fixture'ı.
    public struct Route: Sendable {
        public let method: APIRequest<EmptyResponse>.Method
        /// Sürüm önekinden sonraki yol (ör. "/auth/guest"); `{ad}` bölümleri yol parametresidir.
        public let path: String
        public let respond: @Sendable (URLRequest) async -> Response

        public init(
            _ method: APIRequest<EmptyResponse>.Method,
            _ path: String,
            respond: @escaping @Sendable (URLRequest) async -> Response
        ) {
            self.method = method
            self.path = path
            self.respond = respond
        }

        /// Yol, sürüm önekinden sonraki istek yoluyla bölüm bölüm eşleşiyor mu.
        func matches(_ requestPath: String) -> Bool {
            let pattern = path.split(separator: "/", omittingEmptySubsequences: false)
            let segments = requestPath.split(separator: "/", omittingEmptySubsequences: false)
            guard pattern.count == segments.count else { return false }
            return zip(pattern, segments)
                .allSatisfy { expected, actual in
                    expected.hasPrefix("{") && expected.hasSuffix("}") ? !actual.isEmpty : expected == actual
                }
        }
    }

    /// Fixture yanıtı.
    public struct Response: Sendable {
        public let status: Int
        public let body: Data
        public let headers: [String: String]

        public init(status: Int, body: Data, headers: [String: String] = [:]) {
            self.status = status
            self.body = body
            self.headers = headers
        }

        /// JSON metinli yanıt.
        public static func json(_ status: Int, _ json: String, headers: [String: String] = [:]) -> Response {
            Response(status: status, body: Data(json.utf8), headers: headers)
        }

        /// `200` ve `text/event-stream` gövdesi: olaylar sırayla, her biri `id`, `event` ve `data` satırlarıyla.
        public static func eventStream(_ events: [ServerSentEvent], headers: [String: String] = [:]) -> Response {
            let text = events.map { event in
                let id = event.id.map { "id: \($0)\n" } ?? ""
                let data = event.data.split(separator: "\n", omittingEmptySubsequences: false)
                    .map { "data: \($0)\n" }.joined()
                return id + "event: \(event.event)\n" + data + "\n"
            }
            var headers = headers
            headers["Content-Type"] = "text/event-stream"
            return Response(status: 200, body: Data(text.joined().utf8), headers: headers)
        }

        /// Sözleşmedeki `Error` şemasında hata.
        public static func error(_ status: Int, code: String, headers: [String: String] = [:]) -> Response {
            json(
                status,
                #"{"error":{"code":"\#(code)","message":"fixture","request_id":"fixture"}}"#,
                headers: headers)
        }
    }

    /// Fixture istemcisinin adresi; ağa çıkılmaz.
    public static let configuration = APIConfiguration(
        baseURL: URL(string: "https://fixture.onsarj.invalid/v1"), userAgent: "Onsarj/fixture")

    private let routes: [Route]

    public init(routes: [Route]) {
        self.routes = routes
    }

    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        guard let url = request.url else { throw URLError(.badURL) }
        let path = Self.relativePath(of: url)
        let route = routes.first { route in
            route.method.rawValue == request.httpMethod && route.matches(path)
        }
        let response = await route?.respond(request) ?? .error(404, code: "not_found")
        var headers = response.headers
        headers["Content-Type"] = headers["Content-Type"] ?? "application/json"
        headers["X-Request-ID"] = headers["X-Request-ID"] ?? "fixture-\(UUID().uuidString.prefix(8).lowercased())"
        guard
            let http = HTTPURLResponse(
                url: url, statusCode: response.status, httpVersion: "HTTP/1.1", headerFields: headers)
        else { throw URLError(.badServerResponse) }
        return (response.body, http)
    }

    /// İsteğin sürüm önekinden sonraki yolunun bölümleri; ör. "/me/vehicles/abc" → `["me", "vehicles", "abc"]`.
    public static func pathSegments(of request: URLRequest) -> [String] {
        guard let url = request.url else { return [] }
        return relativePath(of: url).split(separator: "/").map(String.init)
    }

    private static func relativePath(of url: URL) -> String {
        let prefix = configuration.baseURL?.path() ?? ""
        let path = url.path()
        return path.hasPrefix(prefix) ? String(path.dropFirst(prefix.count)) : path
    }
}
#endif
