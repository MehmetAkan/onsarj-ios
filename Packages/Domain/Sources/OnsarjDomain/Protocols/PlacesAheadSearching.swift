/// Süren yolculuğun planında, verilen konumun önündeki belirli türdeki yerler (`GET /journeys/{id}/places-ahead`).
/// Hatalar `PlacesAheadError` ve `PlaceSearchError`.
public protocol PlacesAheadSearching: Sendable {
    /// `journey` yolculuğunun planında, `location`'ın önündeki `category` türündeki yerler.
    func places(
        in category: PlaceCategory, aheadOf location: GeoCoordinate, on journey: Journey.ID
    ) async throws
        -> PlacesAhead
}
