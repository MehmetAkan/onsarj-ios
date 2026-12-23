import Foundation
import OnsarjCore

/// Backend istemcisi (`Docs/Backend/onsarj-api.json`).
///
/// - **Başlıklar:** `Accept: application/json`, `Accept-Language` (yerel ayar İngilizceyse `en`, değilse `tr`),
///   `User-Agent` (uygulama sürümü), gövde varsa `Content-Type` (JSON ya da çok parçalı form), varsa `Idempotency-Key`.
/// - **Kimlik:** `requiresAuthorization` isteklerde `Authorization: Bearer <access token>`. Yanıt `401 invalid_token`
///   ise token bir kez yenilenir (`AccessTokenProviding`; eşzamanlı istekler aynı yenilemeyi bekler) ve istek **bir
///   kez** yeniden gönderilir. Yenileme ağ hatasıyla düşerse o hata (ör. `offline`), oturum kalmadıysa ilk `401`
///   hatası fırlatılır.
/// - **Hatalar:** yalnızca `APIError` (ve görev iptalinde `CancellationError`). Her yanıtın `X-Request-ID`'si hataya
///   eklenir.
/// - **Günlük:** her yanıt için yöntem, yol şablonu (`/stations/{id}`; sorgusuz, gerçek kimliksiz), durum, süre ve
///   `X-Request-ID` (`Log`, `network`). Gövde ve token yazılmaz.
/// - **Kayıt gerekiyor:** `403 registration_required` yanıtı hata olarak fırlatılır ve ayrıca
///   `registrationRequired` akışına bildirilir; uygulama katmanı kayıt/giriş modalını açar (K-30).
public final class APIClient: Sendable {
    /// Bir istek `403 registration_required` aldığında değer verir. Tek dinleyici: uygulama katmanı.
    public let registrationRequired: AsyncStream<Void>
    private let registrationRequiredContinuation: AsyncStream<Void>.Continuation

    /// Bir isteğin yanıtlanması için beklenen en uzun süre.
    public static let requestTimeout: Duration = .seconds(30)

    static let requestIDHeader = "X-Request-ID"
    private static let retryAfterHeader = "Retry-After"

    let configuration: APIConfiguration
    let transport: any HTTPTransport
    let tokens: (any AccessTokenProviding)?
    private let languageCode: String
    let log = Log(.network)

    /// - Parameters:
    ///   - configuration: Adres ve `User-Agent`.
    ///   - transport: Gerçek ağ ya da Debug'da fixture.
    ///   - tokens: Access token kaynağı; `nil` ise istekler kimliksiz gider (oturum açan uç noktalar için).
    ///   - locale: `Accept-Language` için yerel ayar.
    public init(
        configuration: APIConfiguration,
        transport: any HTTPTransport = URLSessionTransport(),
        tokens: (any AccessTokenProviding)? = nil,
        locale: Locale = .current
    ) {
        self.configuration = configuration
        self.transport = transport
        self.tokens = tokens
        languageCode = Self.languageCode(for: locale)
        (registrationRequired, registrationRequiredContinuation) = AsyncStream.makeStream(
            bufferingPolicy: .bufferingNewest(1))
    }

    /// İsteği gönderir ve yanıtı çözer.
    public func send<Response>(_ request: APIRequest<Response>) async throws -> Response {
        guard let baseURL = configuration.baseURL else { throw APIError.configurationMissing }
        let token = request.requiresAuthorization ? await tokens?.accessToken() : nil
        do {
            return try await perform(request, baseURL: baseURL, token: token)
        } catch APIError.server(let rejection) where rejection.httpStatus == 401 && rejection.code == .invalidToken {
            let fresh = try await refreshedToken(replacing: token, after: rejection)
            return try await perform(request, baseURL: baseURL, token: fresh)
        }
    }

    /// `401 invalid_token` alan token'ın yenisi. Token ya da kaynak yoksa, yenileme ağ dışı bir sebeple düşerse ilk
    /// `401` fırlatılır; yenileme `APIError` ile düşerse (ör. `offline`) o hata.
    func refreshedToken(replacing token: String?, after rejection: APIServerError) async throws -> String {
        guard let token, let tokens else { throw APIError.server(rejection) }
        do {
            return try await tokens.refreshedAccessToken(replacing: token)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.server(rejection)
        }
    }

    // MARK: - Gönderme

    private func perform<Response>(
        _ request: APIRequest<Response>, baseURL: URL, token: String?
    ) async throws -> Response {
        let urlRequest = try makeURLRequest(request, baseURL: baseURL, token: token)
        let start = ContinuousClock.now
        let (data, response) = try await send(urlRequest)
        let requestID = response.value(forHTTPHeaderField: Self.requestIDHeader)
        log.info(Self.summary(request, status: response.statusCode, duration: .now - start, requestID: requestID))
        guard (200..<300).contains(response.statusCode) else {
            throw failure(from: data, response: response, requestID: requestID)
        }
        if data.isEmpty, let empty = EmptyResponse() as? Response {
            return empty
        }
        do {
            return try APIJSON.decoder().decode(Response.self, from: data)
        } catch {
            log.error("\(Self.endpoint(request)) yanıtı çözülemedi: \(Self.path(of: error))")
            throw APIError.undecodable(httpStatus: response.statusCode, requestID: requestID)
        }
    }

    /// `2xx` dışı yanıtın hatası; `403 registration_required` ayrıca `registrationRequired` akışına bildirilir.
    func failure(from data: Data, response: HTTPURLResponse, requestID: String?) -> APIError {
        let error = Self.error(from: data, response: response, requestID: requestID)
        if case .server(let server) = error, server.httpStatus == 403, server.code == .registrationRequired {
            registrationRequiredContinuation.yield()
        }
        return error
    }

    /// Taşıyıcıya gönderir; `URLError`'ı `APIError`'a çevirir.
    private func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        do {
            return try await transport.send(request)
        } catch let error as URLError {
            throw Self.apiError(from: error)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw APIError.transport(code: URLError.Code.unknown.rawValue)
        }
    }

    func makeURLRequest<Response>(
        _ request: APIRequest<Response>, baseURL: URL, token: String?
    ) throws -> URLRequest {
        // Yol `APIRequest`'te kodlandı; `appending(path:)` onu ikinci kez kodlardı ("%2F" → "%252F").
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)
        let basePath = components?.percentEncodedPath ?? ""
        components?.percentEncodedPath =
            (basePath.hasSuffix("/") ? String(basePath.dropLast()) : basePath) + request.path
        if !request.query.isEmpty {
            components?.queryItems = request.query
        }
        guard let url = components?.url else { throw APIError.configurationMissing }
        var urlRequest = URLRequest(url: url, timeoutInterval: Self.requestTimeout.timeInterval)
        urlRequest.httpMethod = request.method.rawValue
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        urlRequest.setValue(languageCode, forHTTPHeaderField: "Accept-Language")
        urlRequest.setValue(configuration.userAgent, forHTTPHeaderField: "User-Agent")
        if let token {
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body = request.body {
            urlRequest.httpBody = body
            urlRequest.setValue(request.contentType, forHTTPHeaderField: "Content-Type")
        }
        if let key = request.idempotencyKey {
            urlRequest.setValue(key.rawValue, forHTTPHeaderField: IdempotencyKey.headerName)
        }
        return urlRequest
    }

    // MARK: - Çeviriler

    /// Sözleşmenin dili: İngilizce ise `en`, değilse `tr`.
    static func languageCode(for locale: Locale) -> String {
        locale.language.languageCode?.identifier == "en" ? "en" : "tr"
    }

    /// Hata gövdesi `Error` şemasındaysa `server`, değilse `undecodable`.
    static func error(from data: Data, response: HTTPURLResponse, requestID: String?) -> APIError {
        guard let dto = try? APIJSON.decoder().decode(ErrorResponseDTO.self, from: data) else {
            return .undecodable(httpStatus: response.statusCode, requestID: requestID)
        }
        let retryAfter = response.value(forHTTPHeaderField: retryAfterHeader)
            .flatMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            .map { Duration.seconds($0) }
        return .server(
            APIServerError(
                code: APIErrorCode(rawValue: dto.error.code), message: dto.error.message,
                fields: dto.error.fields ?? [:], requestID: requestID ?? dto.error.requestID,
                httpStatus: response.statusCode, retryAfter: retryAfter))
    }

    static func apiError(from error: URLError) -> APIError {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff,
            .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
            .offline
        case .timedOut:
            .timedOut
        default:
            .transport(code: error.code.rawValue)
        }
    }

    /// "GET /stations/{id} → 200 · 84 ms · 7f3c…"; yol şablonu, sorgu, gövde, token ve gerçek kimlik yok.
    static func summary<Response>(
        _ request: APIRequest<Response>, status: Int, duration: Duration, requestID: String?
    ) -> String {
        let milliseconds = duration.components.seconds * 1000 + duration.components.attoseconds / 1_000_000_000_000_000
        return "\(endpoint(request)) → \(status) · \(milliseconds) ms · " + (requestID ?? "X-Request-ID yok")
    }

    /// "GET /stations/{id}": yöntem ve yol şablonu.
    static func endpoint<Response>(_ request: APIRequest<Response>) -> String {
        "\(request.method.rawValue) \(request.pathTemplate)"
    }

    /// Çözme hatasının yalnızca alan yolu ("tokens.access_expires_at"); değerler günlüğe girmez.
    private static func path(of error: any Error) -> String {
        guard let error = error as? DecodingError else { return "bilinmeyen" }
        let context: DecodingError.Context? =
            switch error {
            case .typeMismatch(_, let context), .valueNotFound(_, let context), .dataCorrupted(let context):
                context
            case .keyNotFound(let key, let context):
                DecodingError.Context(codingPath: context.codingPath + [key], debugDescription: "")
            @unknown default:
                nil
            }
        return context?.codingPath.map(\.stringValue).joined(separator: ".") ?? "bilinmeyen"
    }
}

extension Duration {
    /// `URLRequest` zaman aşımı için saniye.
    fileprivate var timeInterval: TimeInterval {
        Double(components.seconds) + Double(components.attoseconds) / 1e18
    }
}

/// Şema: `Error`.
struct ErrorResponseDTO: Decodable {
    struct Body: Decodable {
        let code: String
        let message: String
        let fields: [String: String]?
        let requestID: String

        enum CodingKeys: String, CodingKey {
            case code
            case message
            case fields
            case requestID = "request_id"
        }
    }

    let error: Body
}
