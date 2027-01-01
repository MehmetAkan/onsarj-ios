import Foundation
import Networking
import OnsarjCore
import OnsarjDomain

/// Süren yolculuğun planında aracın önündeki yerler (`GET /journeys/{id}/places-ahead`). Oturumun token'ıyla gider.
///
/// **Hatalar:** `409 off_route` → `PlacesAheadError.offRoute`, `409 plan_unavailable` → `planUnavailable`, `404` →
/// `journeyEnded`; diğerleri yer aramasının eşlemesiyle `PlaceSearchError` (`RemotePlaceSearch.mapped`). İptal
/// `CancellationError` olarak geçer. Sonuçlar saklanmaz.
public struct RemotePlacesAhead: PlacesAheadSearching {
    static let offRoute = APIErrorCode(rawValue: "off_route")
    static let planUnavailable = APIErrorCode(rawValue: "plan_unavailable")

    private let client: APIClient
    private let log = Log(.places)

    public init(client: APIClient) {
        self.client = client
    }

    public func places(
        in category: PlaceCategory, aheadOf location: GeoCoordinate, on journey: Journey.ID
    )
        async throws -> PlacesAhead
    {
        let request = PlaceRequests.placesAhead(category, aheadOf: location, on: journey)
        do {
            return try PlaceMapper.placesAhead(try await client.send(request))
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as APIError {
            log.notice("Rotada yer araması başarısız (\(request.pathTemplate)): \(error.logSummary)")
            throw Self.mapped(error)
        }
    }

    static func mapped(_ error: APIError) -> any Error {
        guard case .server(let server) = error else { return RemotePlaceSearch.mapped(error) }
        switch (server.httpStatus, server.code) {
        case (409, offRoute): return PlacesAheadError.offRoute
        case (409, planUnavailable): return PlacesAheadError.planUnavailable
        case (404, _): return PlacesAheadError.journeyEnded
        default: return RemotePlaceSearch.mapped(error)
        }
    }
}
