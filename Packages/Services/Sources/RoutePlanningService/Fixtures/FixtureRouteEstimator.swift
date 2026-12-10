// Geçici veri (K-23, K-26): backend hazır olana kadar ön rota bu depodan gelir; backend bağlanınca dosya silinir.
#if DEBUG
import Foundation
import OnsarjDomain

/// Ön rotayı bellekteki backend'den (`FixtureRouteBackend`) alan kaynak. Gerçek istemciyle aynı yoldan geçer:
/// istek DTO'su JSON'a kodlanır, yanıt JSON'u `RouteEstimateDTO`'ya çözülür ve `RouteEstimateMapper` ile Domain
/// modeline çevrilir. Değerler örnektir.
public struct FixtureRouteEstimator: RouteEstimating {
    public init() {}

    public func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimateSet {
        let body = try JSONEncoder().encode(RouteEstimateRequestDTO(coordinates))
        let response = try FixtureRouteBackend.respond(to: body)
        let dto: RouteEstimateDTO
        do {
            dto = try JSONDecoder().decode(RouteEstimateDTO.self, from: response)
        } catch {
            throw RouteEstimateError.invalidResponse
        }
        return try RouteEstimateMapper.estimates(from: dto)
    }
}
#endif
