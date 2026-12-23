import Foundation
import Networking
import OnsarjDomain
import StationDTO

/// Şarj ağları, backend'den (`GET /charging-networks`; token'sız).
///
/// Arama Türkçe büyük/küçük harf ve aksan duyarsızdır ve ada göre sıralıdır; ikisi de backend'in işidir. Kimlikten ad
/// çözme istek sırasını korur, bulunmayan kimlik atlanır; 100'den çok kimlik sırayla birkaç isteğe bölünür. Logolar
/// `https` dışında kabul edilmez (fixture kipinde yerel dosya da).
public struct RemoteChargingNetworkCatalog: ChargingNetworkCatalog {
    private let client: APIClient
    private let acceptsFileLogoURLs: Bool

    public init(client: APIClient) {
        self.init(client: client, acceptsFileLogoURLs: false)
    }

    #if DEBUG
    /// Fixture kipi (`-onsarjBackend fixture`): logolar yerel dosyadır (`file://`).
    public init(fixtureClient client: APIClient) {
        self.init(client: client, acceptsFileLogoURLs: true)
    }
    #endif

    private init(client: APIClient, acceptsFileLogoURLs: Bool) {
        self.client = client
        self.acceptsFileLogoURLs = acceptsFileLogoURLs
    }

    public func networks(matching query: String) async throws -> [ChargingNetwork] {
        try map(try await client.send(StationRequests.networks(matching: query)))
    }

    public func networks(withIDs ids: [ChargingNetwork.ID]) async throws -> [ChargingNetwork] {
        var networks: [ChargingNetwork] = []
        var remaining = ids[...]
        while !remaining.isEmpty {
            let chunk = Array(remaining.prefix(StationRequests.maximumIDsPerRequest))
            remaining = remaining.dropFirst(chunk.count)
            networks += try map(try await client.send(StationRequests.networks(withIDs: chunk)))
        }
        return networks
    }

    private func map(_ list: ChargingNetworkListDTO) throws -> [ChargingNetwork] {
        try list.networks.enumerated()
            .map { index, dto in
                try ChargingNetworkMapper.network(from: dto, at: index, acceptsFileLogoURLs: acceptsFileLogoURLs)
            }
    }
}
