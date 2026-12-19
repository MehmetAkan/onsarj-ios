import Foundation
import Networking
import OnsarjDomain

/// Şarj istasyonları, backend'den (`/stations/*`).
///
/// Harita ve yakındakiler token'sız gider; detay oturumun token'ıyla. Hatalar `StationRequestSender`'da.
public struct RemoteStationRepository: StationRepository {
    private let client: APIClient
    private let acceptsFileLogoURLs: Bool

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
        return try StationMapMapper.content(from: dto, acceptsFileLogoURLs: acceptsFileLogoURLs)
    }

    public func stationDetail(_ id: Station.ID) async throws -> StationDetail {
        let dto = try await send(StationRequests.detail(id))
        return try StationDetailMapper.detail(from: dto, acceptsFileLogoURLs: acceptsFileLogoURLs)
    }

    public func nearbyStations(_ query: StationQuery) async throws -> [StationListItem] {
        let list = try await send(StationRequests.nearby(query))
        return try StationMapMapper.items(from: list, acceptsFileLogoURLs: acceptsFileLogoURLs)
    }

    private func send<Response>(_ request: APIRequest<Response>) async throws -> Response {
        try await StationRequestSender.send(request, with: client)
    }
}
