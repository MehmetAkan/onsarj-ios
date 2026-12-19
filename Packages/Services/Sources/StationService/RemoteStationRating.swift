import Networking
import OnsarjDomain

/// İstasyon oyları, backend'den (`/stations/{id}/rating`). Özet token'sız, oy yazma oturumun token'ıyla gider.
public struct RemoteStationRating: StationRating {
    private let client: APIClient

    /// - Parameter client: Oturumun token'ını gönderen istemci.
    public init(client: APIClient) {
        self.client = client
    }

    public func rating(of id: Station.ID) async throws -> RatingDistribution? {
        let dto = try await StationRequestSender.send(StationUserRequests.rating(id), with: client)
        return RatingDistributionMapper.distribution(from: dto.rating)
    }

    public func rate(_ id: Station.ID, score: Int) async throws -> RatingDistribution? {
        guard RatingDistribution.scores.contains(score) else { return nil }
        let dto = try await StationRequestSender.send(try StationUserRequests.rate(id, score: score), with: client)
        return RatingDistributionMapper.distribution(from: dto.rating)
    }

    public func removeRating(of id: Station.ID) async throws {
        _ = try await StationRequestSender.send(StationUserRequests.removeRating(id), with: client)
    }
}
