import Networking
import OnsarjDomain

/// Favori istasyonlar, backend'den (`/me/favorites`); oturumun token'ıyla.
public struct RemoteFavoriteStations: FavoriteStations {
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

    public func favorites() async throws -> [StationListItem] {
        let list = try await StationRequestSender.send(StationUserRequests.favorites(), with: client)
        return try StationMapMapper.items(from: list, acceptsFileLogoURLs: acceptsFileLogoURLs)
    }

    public func setFavorite(_ id: Station.ID, _ isFavorite: Bool) async throws {
        _ = try await StationRequestSender.send(StationUserRequests.favorite(id, isFavorite: isFavorite), with: client)
    }
}
