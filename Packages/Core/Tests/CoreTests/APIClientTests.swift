import Foundation
import Testing
import os

@testable import Networking

@Suite("APIClient")
struct APIClientTests {
    private struct Probe: Decodable, Sendable, Equatable {
        let value: String
        let at: Date

        enum CodingKeys: String, CodingKey {
            case value
            case at
        }
    }

    private func client(
        tokens: (any AccessTokenProviding)? = nil,
        locale: Locale = Locale(identifier: "tr_TR"),
        handler: @escaping URLProtocolStub.Handler
    ) throws -> APIClient {
        APIClient(
            configuration: APIConfiguration(baseURL: try URLProtocolStub.register(handler), userAgent: "Onsarj/test"),
            transport: URLSessionTransport(session: URLProtocolStub.session()), tokens: tokens, locale: locale)
    }

    /// Sözleşmedeki `Error` şeması.
    private static func errorJSON(_ code: String, requestID: String = "r", fields: String? = nil) -> String {
        let fieldsJSON = fields.map { #","fields":\#($0)"# } ?? ""
        return #"{"error":{"code":"\#(code)","message":"Geçersiz"\#(fieldsJSON),"request_id":"\#(requestID)"}}"#
    }

    private static let probe = APIRequest<Probe>(method: .get, path: "/probe")

    // MARK: - Hata şeması

    @Test("Error şeması: kod, mesaj, alanlar, X-Request-ID, durum ve Retry-After")
    func decodesErrorSchema() async throws {
        let api = try client { _ in
            URLProtocolStub.Reply(
                422, headers: ["X-Request-ID": "req-header", "Retry-After": "30"],
                json: Self.errorJSON("validation_failed", requestID: "req-body", fields: #"{"name":"too_short"}"#))
        }
        let error = await #expect(throws: APIError.self) { try await api.send(Self.probe) }
        #expect(
            error
                == .server(
                    APIServerError(
                        code: .validationFailed, message: "Geçersiz", fields: ["name": "too_short"],
                        requestID: "req-header", httpStatus: 422, retryAfter: .seconds(30))))
        #expect(error?.requestID == "req-header")
    }

    @Test("Tanınmayan hata kodu korunur; başlık yoksa gövdedeki request_id kullanılır")
    func keepsUnknownCode() async throws {
        let api = try client { _ in
            URLProtocolStub.Reply(409, json: Self.errorJSON("plan_conflict", requestID: "req-body"))
        }
        let error = await #expect(throws: APIError.self) { try await api.send(Self.probe) }
        guard case .server(let server) = error else {
            Issue.record("server hatası bekleniyordu")
            return
        }
        #expect(server.code.rawValue == "plan_conflict")
        #expect(server.fields.isEmpty)
        #expect(server.requestID == "req-body")
        #expect(server.retryAfter == nil)
    }

    @Test("Şemaya uymayan hata gövdesi çözülemeyen yanıttır ve X-Request-ID'yi taşır")
    func undecodableErrorBody() async throws {
        let api = try client { _ in URLProtocolStub.Reply(502, headers: ["X-Request-ID": "req-502"], json: "<html>") }
        let error = await #expect(throws: APIError.self) { try await api.send(Self.probe) }
        #expect(error == .undecodable(httpStatus: 502, requestID: "req-502"))
    }

    @Test("Başarılı ama beklenen biçimde olmayan yanıt çözülemeyen yanıttır")
    func undecodableSuccessBody() async throws {
        let api = try client { _ in
            URLProtocolStub.Reply(200, headers: ["X-Request-ID": "req-200"], json: #"{"value":1}"#)
        }
        let error = await #expect(throws: APIError.self) { try await api.send(Self.probe) }
        #expect(error == .undecodable(httpStatus: 200, requestID: "req-200"))
    }

    @Test("403 registration_required hata olarak fırlatılır ve akışa bildirilir")
    func registrationRequiredIsSignalled() async throws {
        let api = try client { _ in URLProtocolStub.Reply(403, json: Self.errorJSON("registration_required")) }
        let error = await #expect(throws: APIError.self) { try await api.send(Self.probe) }
        guard case .server(let server) = error else {
            Issue.record("server hatası bekleniyordu")
            return
        }
        #expect(server.code == .registrationRequired)
        var signals = api.registrationRequired.makeAsyncIterator()
        #expect(await signals.next() != nil)
    }

    @Test("Diğer 403 kodları kayıt sinyali vermez")
    func otherForbiddenIsNotSignalled() async throws {
        let api = try client { _ in URLProtocolStub.Reply(403, json: Self.errorJSON("forbidden")) }
        await #expect(throws: APIError.self) { try await api.send(Self.probe) }
        let signalled = await withTaskGroup(of: Bool.self) { group in
            group.addTask {
                var signals = api.registrationRequired.makeAsyncIterator()
                return await signals.next() != nil
            }
            group.addTask {
                try? await Task.sleep(for: .milliseconds(200))
                return false
            }
            let first = await group.next() ?? false
            group.cancelAll()
            return first
        }
        #expect(!signalled)
    }

    // MARK: - Tarih

    private static let dateTexts = [
        "2026-12-12T10:30:00Z", "2026-12-12T10:30:00.000Z", "2026-12-12T13:30:00+03:00",
        "2026-12-12T10:30:00.000000Z",
    ]

    @Test("RFC 3339: kesirli ve kesirsiz saniye, Z ve saat farkı", arguments: dateTexts)
    func decodesDates(_ text: String) async throws {
        let api = try client { _ in URLProtocolStub.Reply(200, json: #"{"value":"a","at":"\#(text)"}"#) }
        let probe = try await api.send(Self.probe)
        #expect(probe.at == Date(timeIntervalSince1970: 1_797_071_400))
    }

    @Test("Geçersiz tarih çözülemeyen yanıttır")
    func rejectsInvalidDate() async throws {
        let api = try client { _ in URLProtocolStub.Reply(200, json: #"{"value":"a","at":"12.12.2026"}"#) }
        await #expect(throws: APIError.undecodable(httpStatus: 200, requestID: nil)) { try await api.send(Self.probe) }
    }

    @Test("İstekte tarih kesirsiz UTC yazılır")
    func encodesDates() throws {
        let data = try APIJSON.encoder().encode(["at": Date(timeIntervalSince1970: 1_797_071_400)])
        #expect(String(bytes: data, encoding: .utf8) == #"{"at":"2026-12-12T10:30:00Z"}"#)
    }

    // MARK: - Başlıklar

    @Test("Başlıklar: dil, User-Agent, kimlik, gövde türü ve Idempotency-Key")
    func sendsHeaders() async throws {
        let seen = OSAllocatedUnfairLock<URLRequest?>(initialState: nil)
        let api = try client(tokens: StaticTokens(token: "access-1"), locale: Locale(identifier: "en_GB")) { request in
            seen.withLock { $0 = request }
            return URLProtocolStub.Reply(204)
        }
        let key = IdempotencyKey(rawValue: "key-1")
        _ = try await api.send(
            APIRequest<EmptyResponse>(
                method: .post, path: "/plans", jsonBody: ["name": "a"], idempotencyKey: key))
        let request = try #require(seen.withLock { $0 })
        #expect(request.url?.path() == "/v1/plans")
        #expect(request.value(forHTTPHeaderField: "Accept-Language") == "en")
        #expect(request.value(forHTTPHeaderField: "User-Agent") == "Onsarj/test")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer access-1")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        #expect(request.value(forHTTPHeaderField: "Idempotency-Key") == "key-1")
        #expect(request.timeoutInterval == 30)
    }

    @Test("Çok parçalı form: Content-Type sınırı taşır, gövde dosya alanı ve kapanış sınırıyla biter")
    func sendsMultipartForm() async throws {
        let seen = OSAllocatedUnfairLock<URLRequest?>(initialState: nil)
        let api = try client(tokens: StaticTokens(token: "access-1")) { request in
            seen.withLock { $0 = request }
            return URLProtocolStub.Reply(204)
        }
        var form = MultipartForm(boundary: "sinir")
        form.appendFile(name: "image", filename: "avatar.jpg", mimeType: "image/jpeg", data: Data("JPEG".utf8))
        _ = try await api.send(APIRequest<EmptyResponse>(method: .put, path: "/me/avatar", form: form))
        let request = try #require(seen.withLock { $0 })
        #expect(request.httpMethod == "PUT")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "multipart/form-data; boundary=sinir")
        let expected =
            "--sinir\r\nContent-Disposition: form-data; name=\"image\"; filename=\"avatar.jpg\"\r\n"
            + "Content-Type: image/jpeg\r\n\r\nJPEG\r\n--sinir--\r\n"
        #expect(String(bytes: form.body, encoding: .utf8) == expected)
    }

    @Test("Türkçe ve diğer diller tr; kimliksiz uç nokta token göndermez")
    func turkishAndUnauthorized() async throws {
        let seen = OSAllocatedUnfairLock<URLRequest?>(initialState: nil)
        let api = try client(tokens: StaticTokens(token: "access-1"), locale: Locale(identifier: "de_DE")) { request in
            seen.withLock { $0 = request }
            return URLProtocolStub.Reply(204)
        }
        _ = try await api.send(
            APIRequest<EmptyResponse>(method: .post, path: "/auth/guest", requiresAuthorization: false))
        let request = try #require(seen.withLock { $0 })
        #expect(request.value(forHTTPHeaderField: "Accept-Language") == "tr")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
    }

    @Test("Sorgu parametreleri adrese eklenir")
    func appendsQuery() async throws {
        let seen = OSAllocatedUnfairLock<URL?>(initialState: nil)
        let api = try client { request in
            seen.withLock { $0 = request.url }
            return URLProtocolStub.Reply(204)
        }
        let query = [URLQueryItem(name: "limit", value: "5")]
        _ = try await api.send(APIRequest<EmptyResponse>(method: .get, path: "/stations", query: query))
        #expect(seen.withLock { $0 }?.absoluteString.hasSuffix("/v1/stations?limit=5") == true)
    }

    // MARK: - Yol şablonu

    @Test("Yol parametreleri tek bölüm olarak kodlanıp adrese yerleşir; şablon korunur")
    func resolvesPathTemplate() async throws {
        let seen = OSAllocatedUnfairLock<URL?>(initialState: nil)
        let api = try client { request in
            seen.withLock { $0 = request.url }
            return URLProtocolStub.Reply(204)
        }
        let request = APIRequest<EmptyResponse>(
            method: .delete, path: "/me/vehicles/{id}/driving-profiles/{profileId}",
            pathParameters: ["id": "a/b c", "profileId": "p1"])
        #expect(request.path == "/me/vehicles/a%2Fb%20c/driving-profiles/p1")
        #expect(request.pathTemplate == "/me/vehicles/{id}/driving-profiles/{profileId}")
        _ = try await api.send(request)
        #expect(seen.withLock { $0 }?.absoluteString.hasSuffix("/v1/me/vehicles/a%2Fb%20c/driving-profiles/p1") == true)
    }

    @Test("Günlük satırı şablonu yazar: gerçek kimlik ve sorgu yok")
    func logsPathTemplate() {
        let request = APIRequest<EmptyResponse>(
            method: .get, path: "/places/retrieve/{id}", pathParameters: ["id": "dXJuOm1ieHBvaTpzZWNyZXQ"],
            query: [URLQueryItem(name: "session_token", value: "token")])
        let line = APIClient.summary(request, status: 200, duration: .milliseconds(84), requestID: "req-1")
        #expect(line == "GET /places/retrieve/{id} → 200 · 84 ms · req-1")
        #expect(APIClient.endpoint(request) == "GET /places/retrieve/{id}")
        #expect(!line.contains("dXJuOm1ieHBvaTpzZWNyZXQ") && !line.contains("token"))
    }

    // MARK: - Taşıma hataları

    @Test("Bağlantı yok ve zaman aşımı ayrı durumlardır")
    func transportErrors() async throws {
        let offline = try client { _ in throw URLError(.notConnectedToInternet) }
        await #expect(throws: APIError.offline) { try await offline.send(Self.probe) }
        let slow = try client { _ in throw URLError(.timedOut) }
        await #expect(throws: APIError.timedOut) { try await slow.send(Self.probe) }
    }

    @Test("Adres yoksa istek atılmaz")
    func missingConfiguration() async throws {
        let api = APIClient(configuration: APIConfiguration(baseURL: nil, userAgent: "Onsarj/test"))
        await #expect(throws: APIError.configurationMissing) { try await api.send(Self.probe) }
    }

    @Test("Adres doğrulaması: https; http yalnızca yerel sunucu")
    func validatesBaseURL() {
        #expect(APIConfiguration.validatedBaseURL("https://testapi.onsarj.co/v1")?.path() == "/v1")
        #expect(APIConfiguration.validatedBaseURL(" https://testapi.onsarj.co/v1 ") != nil)
        #expect(APIConfiguration.validatedBaseURL("http://localhost:8080/v1") != nil)
        #expect(APIConfiguration.validatedBaseURL("http://testapi.onsarj.co/v1") == nil)
        #expect(APIConfiguration.validatedBaseURL("https:") == nil)
        #expect(APIConfiguration.validatedBaseURL("") == nil)
        #expect(APIConfiguration.validatedBaseURL("$(ONSARJ_API_BASE_URL)") == nil)
    }

    // MARK: - Yenileme

    @Test("401 invalid_token: bir kez yenilenir ve istek yeni token'la bir kez tekrarlanır")
    func refreshesOnce() async throws {
        let tokens = StaticTokens(token: "old", refreshed: "new")
        let api = try client(tokens: tokens) { request in
            request.value(forHTTPHeaderField: "Authorization") == "Bearer new"
                ? URLProtocolStub.Reply(200, json: #"{"value":"ok","at":"2026-12-12T10:30:00Z"}"#)
                : URLProtocolStub.Reply(401, json: Self.errorJSON("invalid_token"))
        }
        #expect(try await api.send(Self.probe).value == "ok")
        #expect(tokens.refreshCount == 1)
    }

    @Test("Yeni token da reddedilirse ikinci yenileme yapılmaz")
    func doesNotLoop() async throws {
        let tokens = StaticTokens(token: "old", refreshed: "new")
        let api = try client(tokens: tokens) { _ in URLProtocolStub.Reply(401, json: Self.errorJSON("invalid_token")) }
        let error = await #expect(throws: APIError.self) { try await api.send(Self.probe) }
        #expect(error?.requestID == "r")
        #expect(tokens.refreshCount == 1)
    }

    @Test("401 unauthenticated yenileme tetiklemez")
    func unauthenticatedDoesNotRefresh() async throws {
        let tokens = StaticTokens(token: "old", refreshed: "new")
        let api = try client(tokens: tokens) { _ in
            URLProtocolStub.Reply(401, json: Self.errorJSON("unauthenticated"))
        }
        await #expect(throws: APIError.self) { try await api.send(Self.probe) }
        #expect(tokens.refreshCount == 0)
    }
}

/// Sabit token veren, yenilemeleri sayan kaynak.
private final class StaticTokens: AccessTokenProviding {
    private struct State {
        var token: String
        let refreshed: String?
        var count = 0
    }

    private let state: OSAllocatedUnfairLock<State>

    init(token: String, refreshed: String? = nil) {
        state = OSAllocatedUnfairLock(initialState: State(token: token, refreshed: refreshed))
    }

    var refreshCount: Int { state.withLock { $0.count } }

    func accessToken() async -> String? {
        state.withLock { $0.token }
    }

    func refreshedAccessToken(replacing rejected: String) async throws -> String {
        try state.withLock { state in
            state.count += 1
            guard let refreshed = state.refreshed else { throw URLError(.userAuthenticationRequired) }
            state.token = refreshed
            return refreshed
        }
    }
}
