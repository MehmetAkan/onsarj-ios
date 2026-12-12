import Foundation
import OnsarjDomain

/// Tahmini rotayı Mapbox Directions REST API'den alır (K-28). Mapbox SDK'sı kullanılmaz; istek `URLSession`
/// ile gider. Dışarıya yalnızca Domain tipleri açılır (CLAUDE.md 5.3 kural 3).
///
/// **İstek** (https://docs.mapbox.com/api/navigation/directions/):
/// `GET https://api.mapbox.com/directions/v5/mapbox/driving/{lon,lat;lon,lat…}` ve
/// `geometries=geojson`, `overview=full`, `alternatives=true`, `steps=false`, `access_token=pk…`.
/// - **Profil `mapbox/driving`:** trafikten bağımsız en hızlı yol. `driving-traffic` aynı fiyattadır ama anlık
///   trafiğe göre her istekte farklı süre ve yol verebilir; ön rota bir önizlemedir, kararlı olması tercih edildi.
/// - **`geometries=geojson`:** çizgi koordinat dizisi olarak gelir, polyline çözücü gerekmez.
/// - **`overview=full`:** en ayrıntılı çizgi; varsayılan `simplified` uzun rotalarda yolu köşelerden keser.
/// - **`alternatives=true`:** en çok iki alternatif; her zaman gelmez. Ara noktalı (3+ nokta) isteklerde de
///   gelebilir (belgede kısıt yok; 2026-12-10'da Antalya → Karaman → Gaziantep isteğinde bir alternatif geldi).
///   Ücret istek başınadır; alternatif ek istek sayılmaz.
/// - **Sınır:** en az 2, en çok 25 nokta; fazlası istek atılmadan `tooManyPoints`.
///
/// **Hatalar** (`RouteEstimateError`): bağlantı yok `offline`, zaman aşımı `timedOut`, 401/403 `unauthorized`,
/// 429 `rateLimited`, 422 veya `InvalidInput` `invalidRequest`, `NoRoute`/`NoSegment` `noRoute`, 5xx ve diğer
/// durumlar `unavailable`, çözülemeyen gövde `invalidResponse`. İptal `CancellationError` olarak geçer.
///
/// **Önbellek:** aynı nokta dizisinin son `cacheCapacity` sonucu bellekte tutulur; aynı hedefe dönüşte istek
/// atılmaz. Başarısız sonuç saklanmaz.
public final class MapboxRouteEstimator: RouteEstimating {
    /// Nokta sayısının alt ve üst sınırı (Directions, `driving` profili).
    public static let pointLimit = 2...25
    /// İsteğin zaman aşımı.
    public static let requestTimeout: TimeInterval = 10
    /// Önbellekte tutulan sonuç sayısı.
    public static let cacheCapacity = 20

    static let baseURL = "https://api.mapbox.com/directions/v5/mapbox/driving/"

    private let accessToken: String
    private let session: URLSession
    private let cache = RouteEstimateCache(capacity: cacheCapacity)

    /// - Parameters:
    ///   - accessToken: Mapbox **genel** (`pk.`) erişim belirteci; Info.plist'teki `MBXAccessToken`.
    ///   - session: Testlerde sahte ağ için verilir; varsayılan zaman aşımı `requestTimeout` olan oturum.
    public init(accessToken: String, session: URLSession? = nil) {
        self.accessToken = accessToken
        self.session = session ?? Self.makeSession()
    }

    public func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimateSet {
        guard Self.pointLimit.contains(coordinates.count) else {
            throw coordinates.count < Self.pointLimit.lowerBound
                ? RouteEstimateError.invalidRequest : RouteEstimateError.tooManyPoints
        }
        guard coordinates.allSatisfy(\.isValid) else { throw RouteEstimateError.invalidRequest }
        if let cached = await cache.value(for: coordinates) { return cached }
        guard !accessToken.isEmpty, let url = request(for: coordinates) else {
            throw RouteEstimateError.unauthorized
        }
        let (data, response) = try await load(url)
        let estimate = try DirectionsResponseMapper.estimate(from: data, response: response)
        await cache.insert(estimate, for: coordinates)
        return estimate
    }

    func request(for coordinates: [GeoCoordinate]) -> URL? {
        let path = coordinates.map { "\($0.longitude),\($0.latitude)" }.joined(separator: ";")
        var components = URLComponents(string: Self.baseURL + path)
        components?.queryItems = [
            URLQueryItem(name: "geometries", value: "geojson"),
            URLQueryItem(name: "overview", value: "full"),
            URLQueryItem(name: "alternatives", value: "true"),
            URLQueryItem(name: "steps", value: "false"),
            URLQueryItem(name: "access_token", value: accessToken),
        ]
        return components?.url
    }

    private func load(_ url: URL) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(from: url)
        } catch let error as URLError {
            throw Self.map(error)
        }
    }

    static func map(_ error: URLError) -> Error {
        switch error.code {
        case .cancelled: CancellationError()
        case .timedOut: RouteEstimateError.timedOut
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff,
            .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
            RouteEstimateError.offline
        default: RouteEstimateError.unavailable
        }
    }

    private static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = requestTimeout
        configuration.timeoutIntervalForResource = requestTimeout
        configuration.waitsForConnectivity = false
        return URLSession(configuration: configuration)
    }
}
