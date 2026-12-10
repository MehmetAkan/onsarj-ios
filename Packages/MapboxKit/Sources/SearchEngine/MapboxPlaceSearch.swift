import Foundation
import OnsarjDomain

/// Yer aramasını Mapbox Search Box REST API'den yapar (K-29). Mapbox Search SDK'sı kullanılmaz; istekler
/// `URLSession` ile gider. Dışarıya yalnızca Domain tipleri açılır (CLAUDE.md 5.3 kural 3).
///
/// **İstekler** (https://docs.mapbox.com/api/search/search-box/):
/// - `GET …/suggest?q=…&session_token=…&language=tr&limit=8&types=…&proximity=lon,lat&origin=lon,lat`: öneriler,
///   koordinatsız. Ülke sınırı yok; konum varsa yakındakiler öne alınır, yoksa Mapbox IP'den tahmin eder.
///   `types` kategori ve marka önerilerini dışarıda bırakır (onlar `/retrieve` ile çözülmez, `/category` ister).
/// - `GET …/retrieve/{mapbox_id}?session_token=…&language=tr`: seçilen yerin koordinatı (GeoJSON).
///
/// **Oturum:** bir oturum aynı `session_token`'ı paylaşan öneri çağrıları ve onu bitiren bir `/retrieve`'dir;
/// nasıl biterse bitsin tek oturum olarak faturalanır. Oturum 180 sn öneri gelmezse veya 50 öneriden sonra
/// Mapbox tarafında kendiliğinden biter. Belirteç sayfa açılınca (`beginSession()`), `/retrieve`'den sonra ve bu
/// iki sınır aşıldığında yenilenir (UUIDv4). Eş zamanlı oturumlar ayrı belirteç ister; tek örnek, tek arama
/// sayfası tarafından kullanılır.
///
/// **Saklama** (Mapbox Product Terms 2026-10-20, 1.9(v), 2.7.2): sonuçlar geçicidir; **önbellek yoktur**, hiçbir
/// sonuç saklanmaz. Hız sınırı saniyede 10 istektir; sayfanın 300 ms beklemesi ve eski isteğin iptali yeter.
///
/// **Hatalar** (`PlaceSearchError`): bağlantı yok `offline`, zaman aşımı `timedOut`, 401/403 `unauthorized`,
/// 429 `rateLimited`, 400/422 `invalidRequest`, 404 veya boş `/retrieve` `notFound`, 5xx ve diğerleri
/// `unavailable`, çözülemeyen gövde `invalidResponse`. İptal `CancellationError` olarak geçer.
public actor MapboxPlaceSearch: PlaceSearching {
    /// Öneri sayısı (Search Box en çok 10).
    public static let suggestionLimit = 8
    /// Sorgunun en çok uzunluğu (Search Box `q` sınırı).
    public static let queryLimit = 256
    /// Mapbox'ın oturumu kendiliğinden bitirdiği sessizlik süresi.
    public static let sessionTimeout: TimeInterval = 180
    /// Bir oturumdaki en çok öneri çağrısı.
    public static let suggestionsPerSession = 50
    /// İsteğin zaman aşımı.
    public static let requestTimeout: TimeInterval = 10

    static let baseURL = "https://api.mapbox.com/search/searchbox/v1/"
    static let types = "country,region,postcode,district,place,locality,neighborhood,street,address,poi"

    private let accessToken: String
    private let language: String
    private let session: URLSession
    private let makeToken: @Sendable () -> String
    private let now: @Sendable () -> Date
    private var token: String
    private var suggestionCount = 0
    private var lastSuggestionAt: Date?

    /// - Parameters:
    ///   - accessToken: Mapbox **genel** (`pk.`) erişim belirteci; Info.plist'teki `MBXAccessToken`.
    ///   - locale: Sonuçların dili bundan gelir.
    ///   - session: Testlerde sahte ağ için verilir; varsayılan zaman aşımı `requestTimeout` olan oturum.
    public init(accessToken: String, locale: Locale = .current, session: URLSession? = nil) {
        self.init(
            accessToken: accessToken, locale: locale, session: session, makeToken: { UUID().uuidString.lowercased() },
            now: Date.init)
    }

    init(
        accessToken: String,
        locale: Locale,
        session: URLSession?,
        makeToken: @escaping @Sendable () -> String,
        now: @escaping @Sendable () -> Date
    ) {
        self.accessToken = accessToken
        language = locale.language.languageCode?.identifier ?? "en"
        self.session = session ?? Self.makeSession()
        self.makeToken = makeToken
        self.now = now
        token = makeToken()
    }

    public func beginSession() {
        renewSession()
    }

    public func suggestions(for query: String, near: GeoCoordinate?) async throws -> [PlaceSuggestion] {
        let query = String(query.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.queryLimit))
        guard !query.isEmpty else { return [] }
        guard !accessToken.isEmpty else { throw PlaceSearchError.unauthorized }
        if sessionExpired { renewSession() }
        suggestionCount += 1
        lastSuggestionAt = now()
        guard let url = suggestURL(query: query, near: near, token: token) else {
            throw PlaceSearchError.invalidRequest
        }
        let (data, response) = try await load(url)
        return try SearchBoxResponseMapper.suggestions(from: data, response: response)
    }

    public func resolve(_ id: PlaceSuggestion.ID) async throws -> RoutePoint {
        guard !accessToken.isEmpty else { throw PlaceSearchError.unauthorized }
        let url = retrieveURL(id: id, token: token)
        // `/retrieve` oturumu bitirir; sonucu ne olursa olsun sonraki öneri yeni oturumdur.
        renewSession()
        guard let url else { throw PlaceSearchError.invalidRequest }
        let (data, response) = try await load(url)
        return try SearchBoxResponseMapper.place(from: data, response: response)
    }

    /// Şu anki oturum belirteci (testler için).
    var sessionToken: String { token }

    private var sessionExpired: Bool {
        if suggestionCount >= Self.suggestionsPerSession { return true }
        guard let lastSuggestionAt else { return false }
        return now().timeIntervalSince(lastSuggestionAt) >= Self.sessionTimeout
    }

    private func renewSession() {
        token = makeToken()
        suggestionCount = 0
        lastSuggestionAt = nil
    }

    func suggestURL(query: String, near: GeoCoordinate?, token: String) -> URL? {
        var items = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "language", value: language),
            URLQueryItem(name: "limit", value: String(Self.suggestionLimit)),
            URLQueryItem(name: "types", value: Self.types),
        ]
        if let near, near.isValid {
            let point = "\(near.longitude),\(near.latitude)"
            items += [URLQueryItem(name: "proximity", value: point), URLQueryItem(name: "origin", value: point)]
        }
        return url(path: "suggest", items: items, token: token)
    }

    func retrieveURL(id: PlaceSuggestion.ID, token: String) -> URL? {
        guard !id.rawValue.isEmpty,
            let encoded = id.rawValue.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed.subtracting(["/"]))
        else { return nil }
        return url(path: "retrieve/" + encoded, items: [URLQueryItem(name: "language", value: language)], token: token)
    }

    private func url(path: String, items: [URLQueryItem], token: String) -> URL? {
        var components = URLComponents(string: Self.baseURL + path)
        components?.queryItems =
            items + [
                URLQueryItem(name: "session_token", value: token),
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
        case .timedOut: PlaceSearchError.timedOut
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff,
            .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
            PlaceSearchError.offline
        default: PlaceSearchError.unavailable
        }
    }

    private static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = requestTimeout
        configuration.timeoutIntervalForResource = requestTimeout
        configuration.waitsForConnectivity = false
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }
}
