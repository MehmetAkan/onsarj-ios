import Foundation

/// Bir uç noktaya istek: yöntem, sürüm önekinden sonraki yol, sorgu, JSON gövde ve yanıtın tipi.
///
/// ```swift
/// let request = APIRequest<SessionDTO>(method: .post, path: "/auth/guest", requiresAuthorization: false)
/// let session = try await client.send(request)
/// ```
public struct APIRequest<Response: Decodable & Sendable>: Sendable {
    public enum Method: String, Sendable {
        case get = "GET"
        case post = "POST"
        case put = "PUT"
        case patch = "PATCH"
        case delete = "DELETE"
    }

    public let method: Method
    /// Sürüm önekinden sonraki yol, "/" ile başlar (ör. "/auth/guest").
    public let path: String
    public let query: [URLQueryItem]
    /// JSON gövde (`APIJSON.encoder()` ile kodlanmış); yoksa `nil`.
    public let body: Data?
    /// `Authorization: Bearer` gönderilsin mi; sözleşmede `security: []` olan uç noktalarda `false`.
    public let requiresAuthorization: Bool
    public let idempotencyKey: IdempotencyKey?

    public init(
        method: Method,
        path: String,
        query: [URLQueryItem] = [],
        body: Data? = nil,
        requiresAuthorization: Bool = true,
        idempotencyKey: IdempotencyKey? = nil
    ) {
        self.method = method
        self.path = path
        self.query = query
        self.body = body
        self.requiresAuthorization = requiresAuthorization
        self.idempotencyKey = idempotencyKey
    }

    /// Gövdeyi `APIJSON.encoder()` ile kodlayan istek.
    public init<Body: Encodable>(
        method: Method,
        path: String,
        jsonBody: Body,
        requiresAuthorization: Bool = true,
        idempotencyKey: IdempotencyKey? = nil
    ) throws {
        self.init(
            method: method, path: path, body: try APIJSON.encoder().encode(jsonBody),
            requiresAuthorization: requiresAuthorization, idempotencyKey: idempotencyKey)
    }
}

/// Gövdesiz yanıt (ör. `204 No Content`).
public struct EmptyResponse: Decodable, Sendable, Equatable {
    public init() {}
}
