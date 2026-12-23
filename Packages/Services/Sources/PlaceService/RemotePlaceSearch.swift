import Foundation
import Networking
import OnsarjCore
import OnsarjDomain

/// Yer araması, backend üzerinden (`GET /places/suggest`, `GET /places/retrieve/{id}`; K-29 ek notu); haritada
/// seçilen noktanın adresi `GET /places/reverse` ile; bir noktanın çevresindeki belirli türdeki yerler
/// `GET /places/categories/{category}` ile (oturumsuz).
///
/// **Oturum:** belirteç istemcide üretilir (UUID). Sayfa açılınca (`beginSession()`) yenisi üretilir; o sayfadaki
/// bütün öneriler ve seçimi bitiren `retrieve` aynı belirteci gönderir; başarılı `retrieve`'den sonra yenilenir. Eş
/// zamanlı oturum yoktur: tek örnek, tek arama sayfası tarafından kullanılır.
///
/// **Sınır:** `429` ve `503` `Retry-After` taşıyorsa o süre dolana kadar istek atılmaz; çağrı hemen aynı hatayla
/// (`rateLimited`, `unavailable`) biter. Sorgu uzunluğu (2–200) sayfanın işidir; sınır dışı sorgu `422` alır.
///
/// **Saklama:** sonuçlar cihazda kalıcı saklanmaz; önbellek yoktur.
///
/// **Hatalar** (`PlaceSearchError`): bağlantı yok `offline`, zaman aşımı `timedOut`, 401/403 `unauthorized`, 429
/// `rateLimited`, 400/422 `invalidRequest`, 404, koordinatsız `retrieve` veya adsız `reverse` `notFound`, 503 ve
/// diğerleri `unavailable`, çözülemeyen gövde `invalidResponse`. İptal `CancellationError` olarak geçer.
public actor RemotePlaceSearch: PlaceSearching, PlaceCategorySearching {
    private let client: APIClient
    private let log = Log(.places)
    private var sessionToken = UUID()
    /// `Retry-After` süresinin bittiği an ve o süre boyunca dönen hata.
    private var blocked: (until: ContinuousClock.Instant, error: PlaceSearchError)?

    public init(client: APIClient) {
        self.client = client
    }

    public func beginSession() {
        sessionToken = UUID()
    }

    public func suggestions(for query: String, near: GeoCoordinate?) async throws -> [PlaceSuggestion] {
        let list = try await send(PlaceRequests.suggest(query, sessionToken: sessionToken, near: near))
        return PlaceMapper.suggestions(list)
    }

    public func resolve(_ id: PlaceSuggestion.ID) async throws -> RoutePoint {
        let point = try PlaceMapper.routePoint(try await send(PlaceRequests.retrieve(id, sessionToken: sessionToken)))
        sessionToken = UUID()
        return point
    }

    public func address(at coordinate: GeoCoordinate) async throws -> RoutePoint {
        try PlaceMapper.address(try await send(PlaceRequests.reverse(coordinate)), at: coordinate)
    }

    public func places(in category: PlaceCategory, near center: GeoCoordinate) async throws -> [NearbyPlace] {
        PlaceMapper.nearby(try await send(PlaceRequests.category(category, near: center)))
    }

    private func send<Response>(_ request: APIRequest<Response>) async throws -> Response {
        if let blocked {
            guard ContinuousClock.now >= blocked.until else { throw blocked.error }
            self.blocked = nil
        }
        do {
            return try await client.send(request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as APIError {
            let mapped = Self.mapped(error)
            if case .server(let server) = error, let retryAfter = server.retryAfter,
                mapped == .rateLimited || mapped == .unavailable
            {
                blocked = (ContinuousClock.now + retryAfter, mapped)
            }
            log.error("Yer araması başarısız: \(error.logSummary)")
            throw mapped
        }
    }

    static func mapped(_ error: APIError) -> PlaceSearchError {
        switch error {
        case .offline: .offline
        case .timedOut: .timedOut
        case .undecodable: .invalidResponse
        case .configurationMissing, .transport: .unavailable
        case .server(let server): mapped(status: server.httpStatus)
        }
    }

    private static func mapped(status: Int) -> PlaceSearchError {
        switch status {
        case 401, 403: .unauthorized
        case 429: .rateLimited
        case 400, 422: .invalidRequest
        case 404: .notFound
        default: .unavailable
        }
    }
}
