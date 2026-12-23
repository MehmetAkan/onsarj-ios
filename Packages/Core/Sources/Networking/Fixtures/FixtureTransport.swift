#if DEBUG
import Foundation

/// Debug'da ağa çıkmayan taşıyıcı (K-23): istekleri yöntem ve yola göre fixture yanıtlarına çevirir. UI testleri
/// (`-onsarjBackend fixture`) ve birim testleri internetsiz koşar; `APIClient`'in başlık, kimlik, hata ve çözme yolu
/// gerçek ağdaki gibi çalışır.
///
/// Her yanıta `X-Request-ID` eklenir; `Content-Type` verilmediyse `application/json`dur. SSE uçları
/// `Response.eventStream` ile akışı tek seferde, `interval` verilirse olay olay aralıklı döner (gerçek sunucudaki gibi
/// aşamalar zamanla gelir). Tanımsız uç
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
        /// Akışta (`stream`) gövdenin parçaları; `interval` varsa aralarında beklenir.
        let chunks: [Data]
        let interval: Duration?
        /// Yanıt yerine fırlatılan bağlantı hatası (`notConnected`).
        let connectionError: URLError?

        public init(status: Int, body: Data, headers: [String: String] = [:]) {
            self.init(status: status, chunks: [body], interval: nil, headers: headers)
        }

        private init(
            status: Int,
            chunks: [Data],
            interval: Duration?,
            headers: [String: String],
            connectionError: URLError? = nil
        ) {
            self.status = status
            self.body = chunks.reduce(Data(), +)
            self.headers = headers
            self.chunks = chunks
            self.interval = interval
            self.connectionError = connectionError
        }

        /// Yanıt yok: istek internet bağlantısı olmadığı için başarısız olur (`URLError.notConnectedToInternet`).
        public static let notConnected = Response(
            status: 0, chunks: [], interval: nil, headers: [:], connectionError: URLError(.notConnectedToInternet))

        /// JSON metinli yanıt.
        public static func json(_ status: Int, _ json: String, headers: [String: String] = [:]) -> Response {
            Response(status: status, body: Data(json.utf8), headers: headers)
        }

        /// `200` ve `text/event-stream` gövdesi: olaylar sırayla, her biri `id`, `event` ve `data` satırlarıyla.
        /// `interval` verilirse akışta olaylar arasında o kadar beklenir.
        public static func eventStream(
            _ events: [ServerSentEvent], interval: Duration? = nil, headers: [String: String] = [:]
        ) -> Response {
            let chunks = events.map { event in
                let id = event.id.map { "id: \($0)\n" } ?? ""
                let data = event.data.split(separator: "\n", omittingEmptySubsequences: false)
                    .map { "data: \($0)\n" }.joined()
                return Data((id + "event: \(event.event)\n" + data + "\n").utf8)
            }
            var headers = headers
            headers["Content-Type"] = "text/event-stream"
            return Response(status: 200, chunks: chunks, interval: interval, headers: headers)
        }

        /// Sözleşmedeki `Error` şemasında hata; `field` verilirse `fields` içinde o alan (`invalid`).
        public static func error(
            _ status: Int, code: String, field: String? = nil, headers: [String: String] = [:]
        ) -> Response {
            let fields = field.map { #","fields":{"\#($0)":"invalid"}"# } ?? ""
            return json(
                status,
                #"{"error":{"code":"\#(code)","message":"fixture"\#(fields),"request_id":"fixture"}}"#,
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
        let (response, http) = try await resolve(request)
        return (response.body, http)
    }

    /// Gövdeyi parça parça verir; yanıtın `interval`'ı varsa parçalar arasında bekler. Tüketici bırakınca durur.
    public func stream(_ request: URLRequest) async throws -> (HTTPURLResponse, AsyncThrowingStream<Data, any Error>) {
        let (response, http) = try await resolve(request)
        let body = AsyncThrowingStream<Data, any Error> { continuation in
            let task = Task {
                for (index, chunk) in response.chunks.enumerated() where !chunk.isEmpty {
                    if index > 0, let interval = response.interval {
                        guard (try? await Task.sleep(for: interval)) != nil else { break }
                    }
                    continuation.yield(chunk)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
        return (http, body)
    }

    private func resolve(_ request: URLRequest) async throws -> (Response, HTTPURLResponse) {
        guard let url = request.url else { throw URLError(.badURL) }
        let path = Self.relativePath(of: url)
        let route = routes.first { route in
            route.method.rawValue == request.httpMethod && route.matches(path)
        }
        let response = await route?.respond(request) ?? .error(404, code: "not_found")
        if let error = response.connectionError { throw error }
        var headers = response.headers
        headers["Content-Type"] = headers["Content-Type"] ?? "application/json"
        headers["X-Request-ID"] = headers["X-Request-ID"] ?? "fixture-\(UUID().uuidString.prefix(8).lowercased())"
        guard
            let http = HTTPURLResponse(
                url: url, statusCode: response.status, httpVersion: "HTTP/1.1", headerFields: headers)
        else { throw URLError(.badServerResponse) }
        return (response, http)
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
