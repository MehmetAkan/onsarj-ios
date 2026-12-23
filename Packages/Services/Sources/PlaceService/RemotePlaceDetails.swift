import Foundation
import Networking
import OnsarjCore
import OnsarjDomain

/// Haritada dokunulan yerin ayrıntısı, backend'den (`GET /places/details`, sözleşme 1.5.0).
///
/// **Saklama:** yanıt cihazda saklanmaz ve önbelleğe alınmaz (Mapbox içeriği geçicidir, fotoğraf adresleri
/// değişebilir); yer her açıldığında yeniden istenir.
///
/// **Hatalar** (`PlaceSearchError`, eşleme `RemotePlaceSearch.mapped` ile aynı): eşleşme yok `404` → `notFound`,
/// sağlayıcı yok `503` → `unavailable`, bağlantı yok `offline`. Adsız yanıt `invalidResponse`. İptal
/// `CancellationError` olarak geçer.
public struct RemotePlaceDetails: PlaceDetailsProviding {
    private let client: APIClient
    private let log = Log(.places)

    public init(client: APIClient) {
        self.client = client
    }

    public func details(name: String, coordinate: GeoCoordinate) async throws -> PlaceDetails {
        let dto: PlaceDetailsDTO
        do {
            dto = try await client.send(PlaceRequests.details(name: name, coordinate: coordinate))
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as APIError {
            let mapped = RemotePlaceSearch.mapped(error)
            if mapped != .notFound { log.notice("Yer ayrıntısı alınamadı: \(error.logSummary)") }
            throw mapped
        }
        guard let details = PlaceDetailsMapper.details(from: dto) else { throw PlaceSearchError.invalidResponse }
        return details
    }
}
