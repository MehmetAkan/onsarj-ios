import Foundation
import OnsarjDomain
import Testing

@testable import MapEngine

/// Sahte ağ: yanıtı isteğin `access_token`'ına göre seçer, böylece paralel testler birbirini etkilemez; aynı
/// belirteçte yol parçasına göre ayrı yanıt da verilebilir (`register(_:token:path:)`). Gelen istekleri kaydeder.
/// Gerçek ağa çıkılmaz.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    struct Stub: Sendable {
        let status: Int
        let body: Data
        let error: URLError?
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var stubs: [String: Stub] = [:]
    nonisolated(unsafe) private static var pathStubs: [String: [(path: String, stub: Stub)]] = [:]
    nonisolated(unsafe) private static var requests: [String: [URL]] = [:]

    static func register(_ stub: Stub, token: String) {
        lock.withLock { stubs[token] = stub }
    }

    /// Yolunda `path` geçen isteklere bu yanıt verilir; belirtecin genel yanıtından önce bakılır.
    static func register(_ stub: Stub, token: String, path: String) {
        lock.withLock { pathStubs[token, default: []].append((path, stub)) }
    }

    static func requests(token: String) -> [URL] {
        lock.withLock { requests[token] ?? [] }
    }

    override static func canInit(with request: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        guard let url = request.url,
            let token = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?
                .first(where: { $0.name == "access_token" })?
                .value,
            let stub = Self.lock.withLock({ () -> Stub? in
                Self.requests[token, default: []].append(url)
                let byPath = Self.pathStubs[token]?.first { url.path.contains($0.path) }?.stub
                return byPath ?? Self.stubs[token]
            })
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        if let error = stub.error {
            client?.urlProtocol(self, didFailWithError: error)
            return
        }
        let response = HTTPURLResponse(url: url, statusCode: stub.status, httpVersion: nil, headerFields: nil)
        if let response { client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed) }
        client?.urlProtocol(self, didLoad: stub.body)
        client?.urlProtocolDidFinishLoading(self)
    }
}

@Suite("Mapbox Directions: istek, eşleme, hatalar ve önbellek")
struct MapboxRouteEstimatorTests {
    /// Directions yanıtının biçimi (`geometries=geojson`, `overview=full`); değerler örnektir.
    static let okBody = Data(
        """
        {"code": "Ok", "uuid": "x", "waypoints": [],
         "routes": [{"distance": 126450.5, "duration": 5430.0, "weight": 1, "weight_name": "auto", "legs": [],
                     "geometry": {"type": "LineString",
                                  "coordinates": [[30.7046, 36.8849], [31.0, 36.9], [31.4430, 36.7870]]}}]}
        """
        .utf8)

    private static let antalya = GeoCoordinate(latitude: 36.8849, longitude: 30.7046)
    private static let manavgat = GeoCoordinate(latitude: 36.7870, longitude: 31.4430)

    private func makeEstimator(
        _ stub: StubURLProtocol.Stub, token: String = UUID().uuidString
    )
        -> (MapboxRouteEstimator, String)
    {
        StubURLProtocol.register(stub, token: token)
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return (MapboxRouteEstimator(accessToken: token, session: URLSession(configuration: configuration)), token)
    }

    private static func body(_ json: String) -> Data { Data(json.utf8) }

    @Test("İstek adresi: profil, boylam-enlem sırası ve parametreler")
    func requestURL() throws {
        let url = try #require(
            MapboxRouteEstimator(accessToken: "pk.test").request(for: [Self.antalya, Self.manavgat]))
        #expect(
            url.absoluteString.hasPrefix(
                "https://api.mapbox.com/directions/v5/mapbox/driving/30.7046,36.8849;31.443,36.787?"))
        let items = Set(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? [])
        #expect(items.contains(URLQueryItem(name: "geometries", value: "geojson")))
        #expect(items.contains(URLQueryItem(name: "overview", value: "full")))
        #expect(items.contains(URLQueryItem(name: "alternatives", value: "true")))
        #expect(items.contains(URLQueryItem(name: "access_token", value: "pk.test")))
    }

    @Test("Yanıt eşlemesi: metre → km, saniye → dakika, GeoJSON çizgi")
    func mapping() async throws {
        let (estimator, _) = makeEstimator(.init(status: 200, body: Self.okBody, error: nil))
        let estimates = try await estimator.estimate([Self.antalya, Self.manavgat])
        let estimate = estimates.primary
        #expect(estimates.alternatives.isEmpty, "Tek rotalı yanıtta alternatif yok; hata değil")
        #expect(abs(estimate.distanceKm - 126.4505) < 0.0001)
        #expect(estimate.durationMinutes == 90.5)
        #expect(estimate.geometry.first == Self.antalya && estimate.geometry.count == 3)
    }

    /// Üç rotalı yanıt; üçüncünün çizgisi tek noktalı (geçersiz). Ara noktalı istek biçiminde (3 nokta).
    static let alternativesBody = body(
        """
        {"code": "Ok", "routes": [
          {"distance": 831000, "duration": 40560,
           "geometry": {"type": "LineString", "coordinates": [[30.7046, 36.8849], [37.3833, 37.0662]]}},
          {"distance": 758000, "duration": 46440,
           "geometry": {"type": "LineString", "coordinates": [[30.7046, 36.8849], [33.2, 37.9], [37.3833, 37.0662]]}},
          {"distance": 900000, "duration": 50000,
           "geometry": {"type": "LineString", "coordinates": [[30.7046, 36.8849]]}}]}
        """)

    @Test("Alternatifler: ilk rota birincil, sonrakiler sırasıyla alternatif; geçersiz alternatif atlanır")
    func alternatives() async throws {
        let (estimator, _) = makeEstimator(.init(status: 200, body: Self.alternativesBody, error: nil))
        let karaman = GeoCoordinate(latitude: 37.1811, longitude: 33.2150)
        let gaziantep = GeoCoordinate(latitude: 37.0662, longitude: 37.3833)
        let estimates = try await estimator.estimate([Self.antalya, karaman, gaziantep])
        #expect(estimates.primary.distanceKm == 831 && estimates.primary.durationMinutes == 676)
        #expect(estimates.alternatives.map(\.distanceKm) == [758])
        #expect(estimates.alternatives.first?.durationMinutes == 774)
        #expect(estimates.routes.count == 2)
    }

    @Test("Birincil rota geçersizse yanıt geçersiz")
    func invalidPrimary() async {
        let json = #"{"code": "Ok", "routes": [{"distance": 1, "duration": 1, "geometry": {"type": "Point"}}]}"#
        let (estimator, _) = makeEstimator(.init(status: 200, body: Self.body(json), error: nil))
        await #expect(throws: RouteEstimateError.invalidResponse) {
            try await estimator.estimate([Self.antalya, Self.manavgat])
        }
    }

    @Test(
        "HTTP durumları ve Directions kodları",
        arguments: [
            (401, #"{"message": "Not Authorized - Invalid Token"}"#, RouteEstimateError.unauthorized),
            (403, #"{"message": "Forbidden"}"#, .unauthorized),
            (429, #"{"message": "Too Many Requests"}"#, .rateLimited),
            (422, #"{"code": "InvalidInput", "message": "x"}"#, .invalidRequest),
            (500, "", .unavailable),
            (200, #"{"code": "NoRoute", "routes": []}"#, .noRoute),
            (200, #"{"code": "NoSegment", "routes": []}"#, .noRoute),
            (200, #"{"code": "Ok", "routes": []}"#, .invalidResponse),
            (200, "not json", .invalidResponse),
        ])
    func statusErrors(status: Int, json: String, expected: RouteEstimateError) async {
        let (estimator, _) = makeEstimator(.init(status: status, body: Self.body(json), error: nil))
        await #expect(throws: expected) { try await estimator.estimate([Self.antalya, Self.manavgat]) }
    }

    @Test(
        "Ağ hataları: bağlantı yok, zaman aşımı",
        arguments: [
            (URLError.Code.notConnectedToInternet, RouteEstimateError.offline),
            (.networkConnectionLost, .offline),
            (.timedOut, .timedOut),
            (.badServerResponse, .unavailable),
        ])
    func networkErrors(code: URLError.Code, expected: RouteEstimateError) async {
        let (estimator, _) = makeEstimator(.init(status: 0, body: Data(), error: URLError(code)))
        await #expect(throws: expected) { try await estimator.estimate([Self.antalya, Self.manavgat]) }
    }

    @Test("Nokta sınırı istek atılmadan denetlenir; belirteç yoksa yetkisiz")
    func limits() async {
        let (estimator, token) = makeEstimator(.init(status: 200, body: Self.okBody, error: nil))
        let many = (0..<26).map { GeoCoordinate(latitude: 36 + Double($0) / 100, longitude: 30) }
        await #expect(throws: RouteEstimateError.tooManyPoints) { try await estimator.estimate(many) }
        await #expect(throws: RouteEstimateError.invalidRequest) { try await estimator.estimate([Self.antalya]) }
        #expect(StubURLProtocol.requests(token: token).isEmpty)
        await #expect(throws: RouteEstimateError.unauthorized) {
            try await MapboxRouteEstimator(accessToken: "").estimate([Self.antalya, Self.manavgat])
        }
    }

    @Test("Aynı nokta dizisi önbellekten gelir; hata önbelleğe girmez; kapasite aşılınca en eski düşer")
    func cache() async throws {
        let (estimator, token) = makeEstimator(.init(status: 200, body: Self.okBody, error: nil))
        _ = try await estimator.estimate([Self.antalya, Self.manavgat])
        _ = try await estimator.estimate([Self.antalya, Self.manavgat])
        #expect(StubURLProtocol.requests(token: token).count == 1)
        _ = try await estimator.estimate([Self.manavgat, Self.antalya])
        #expect(StubURLProtocol.requests(token: token).count == 2)

        let (failing, failingToken) = makeEstimator(.init(status: 429, body: Data(), error: nil))
        _ = try? await failing.estimate([Self.antalya, Self.manavgat])
        _ = try? await failing.estimate([Self.antalya, Self.manavgat])
        #expect(StubURLProtocol.requests(token: failingToken).count == 2)

        let cache = RouteEstimateCache(capacity: 2)
        let estimate = RouteEstimateSet(primary: RouteEstimate(geometry: [], distanceKm: 1, durationMinutes: 1))
        let keys = (0..<3).map { [GeoCoordinate(latitude: Double($0), longitude: 0)] }
        await cache.insert(estimate, for: keys[0])
        await cache.insert(estimate, for: keys[1])
        _ = await cache.value(for: keys[0])
        await cache.insert(estimate, for: keys[2])
        #expect(await cache.value(for: keys[1]) == nil)
        #expect(await cache.value(for: keys[0]) != nil)
        #expect(await cache.count == 2)
    }
}
