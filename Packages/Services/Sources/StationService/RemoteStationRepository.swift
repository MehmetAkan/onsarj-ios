import Foundation
import Networking
import OnsarjCore
import OnsarjDomain

/// Şarj istasyonları, backend'den (`/stations/*`).
///
/// Harita ve yakındakiler token'sız gider; detay oturumun token'ıyla. `404` `StationRepositoryError.stationNotFound`
/// olur; diğer hatalar olduğu gibi fırlatılır (ekranlar kendi hata durumunu gösterir). Başarısız isteğin özeti ve
/// `X-Request-ID`'si yalnızca günlüğe yazılır; sunucunun `message` alanı da yalnızca günlüğe gider.
public struct RemoteStationRepository: StationRepository {
    private let client: APIClient
    private let acceptsFileLogoURLs: Bool
    private static let log = Log(.stations)

    /// - Parameter client: Oturumun token'ını gönderen istemci.
    public init(client: APIClient) {
        self.init(client: client, acceptsFileLogoURLs: false)
    }

    #if DEBUG
    /// Fixture kipi (`-onsarjBackend fixture`): fixture backend'in logoları yerel dosyadır (`file://`).
    public init(fixtureClient client: APIClient) {
        self.init(client: client, acceptsFileLogoURLs: true)
    }
    #endif

    private init(client: APIClient, acceptsFileLogoURLs: Bool) {
        self.client = client
        self.acceptsFileLogoURLs = acceptsFileLogoURLs
    }

    public func stationMap(in box: GeoBoundingBox, zoom: Double) async throws -> StationMapContent {
        let dto = try await send(StationRequests.map(in: box, zoom: zoom))
        return try StationSummaryMapper.content(from: dto, acceptsFileLogoURLs: acceptsFileLogoURLs)
    }

    public func stationDetail(_ id: Station.ID) async throws -> StationDetail {
        let dto = try await send(StationRequests.detail(id))
        return try StationDetailMapper.detail(from: dto, acceptsFileLogoURLs: acceptsFileLogoURLs)
    }

    public func nearbyStations(_ query: StationQuery) async throws -> [StationListItem] {
        let list = try await send(StationRequests.nearby(query))
        return try StationSummaryMapper.items(from: list, acceptsFileLogoURLs: acceptsFileLogoURLs)
    }

    private func send<Response>(_ request: APIRequest<Response>) async throws -> Response {
        do {
            return try await client.send(request)
        } catch let error as APIError {
            if case .server(let server) = error, server.httpStatus == 404 {
                throw StationRepositoryError.stationNotFound
            }
            if case .server(let server) = error {
                Self.log.notice("İstasyon isteği başarısız: \(error.logSummary) · \(server.message)")
            } else {
                Self.log.notice("İstasyon isteği başarısız: \(error.logSummary).")
            }
            throw error
        }
    }
}
