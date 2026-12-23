import Foundation

/// Bir uç noktaya istek: yöntem, sürüm önekinden sonraki yol, sorgu, gövde (JSON ya da `MultipartForm`) ve yanıtın
/// tipi.
///
/// Yol, sözleşmedeki gibi bir şablondur; `{ad}` bölümlerinin değerleri `pathParameters` ile verilir ve her biri tek
/// bir yol bölümü olarak kodlanır ("/" dahil). Günlüğe yalnızca şablon yazılır, gerçek kimlik yazılmaz.
///
/// ```swift
/// let request = APIRequest<SessionDTO>(method: .post, path: "/auth/guest", requiresAuthorization: false)
/// let station = APIRequest<StationDetailDTO>(method: .get, path: "/stations/{id}", pathParameters: ["id": id])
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
    /// Sürüm önekinden sonraki, değerleri yerleştirilmiş ve kodlanmış yol (ör. "/stations/st%2F1").
    public let path: String
    /// Sözleşmedeki yol şablonu (ör. "/stations/{id}"); günlüğe bu yazılır.
    public let pathTemplate: String
    public let query: [URLQueryItem]
    /// Gövde; yoksa `nil`.
    public let body: Data?
    /// Gövdenin `Content-Type`'ı; gövde varsa varsayılanı `application/json`, yoksa `nil`.
    public let contentType: String?
    /// `Authorization: Bearer` gönderilsin mi; sözleşmede `security: []` olan uç noktalarda `false`.
    public let requiresAuthorization: Bool
    public let idempotencyKey: IdempotencyKey?

    /// - Parameters:
    ///   - path: Yol şablonu, "/" ile başlar (ör. "/auth/guest", "/me/vehicles/{id}").
    ///   - pathParameters: Şablondaki `{ad}` bölümlerinin değerleri.
    ///   - contentType: Gövdenin türü; verilmezse `application/json`.
    public init(
        method: Method,
        path: String,
        pathParameters: [String: String] = [:],
        query: [URLQueryItem] = [],
        body: Data? = nil,
        contentType: String? = nil,
        requiresAuthorization: Bool = true,
        idempotencyKey: IdempotencyKey? = nil
    ) {
        self.method = method
        self.path = Self.resolved(path, pathParameters)
        pathTemplate = path
        self.query = query
        self.body = body
        self.contentType = body == nil ? nil : contentType ?? Self.jsonContentType
        self.requiresAuthorization = requiresAuthorization
        self.idempotencyKey = idempotencyKey
    }

    /// Gövdeyi `APIJSON.encoder()` ile kodlayan istek.
    public init<Body: Encodable>(
        method: Method,
        path: String,
        pathParameters: [String: String] = [:],
        jsonBody: Body,
        requiresAuthorization: Bool = true,
        idempotencyKey: IdempotencyKey? = nil
    ) throws {
        self.init(
            method: method, path: path, pathParameters: pathParameters, body: try APIJSON.encoder().encode(jsonBody),
            requiresAuthorization: requiresAuthorization, idempotencyKey: idempotencyKey)
    }

    /// Çok parçalı form gövdeli istek (`multipart/form-data`).
    public init(
        method: Method,
        path: String,
        form: MultipartForm,
        requiresAuthorization: Bool = true
    ) {
        self.init(
            method: method, path: path, body: form.body, contentType: form.contentType,
            requiresAuthorization: requiresAuthorization)
    }

    static var jsonContentType: String { "application/json" }

    /// Şablondaki her `{ad}` bölümüne değerini tek bir yol bölümü olarak kodlayıp yerleştirir.
    static func resolved(_ template: String, _ parameters: [String: String]) -> String {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove("/")
        return parameters.reduce(template) { path, parameter in
            let segment = parameter.value.addingPercentEncoding(withAllowedCharacters: allowed) ?? parameter.value
            return path.replacingOccurrences(of: "{\(parameter.key)}", with: segment)
        }
    }
}

/// Gövdesiz yanıt (ör. `204 No Content`).
public struct EmptyResponse: Decodable, Sendable, Equatable {
    public init() {}
}
