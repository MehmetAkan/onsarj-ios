/// Bir noktanın çevresindeki belirli türdeki yerler (`GET /places/categories/{category}`; proje sahibinin onayı,
/// 2026-12-23). Yer aramasının oturumuna bağlı değildir. Hatalar `PlaceSearchError`.
public protocol PlaceCategorySearching: Sendable {
    /// `center` çevresindeki `category` türündeki yerler, yakından uzağa.
    func places(in category: PlaceCategory, near center: GeoCoordinate) async throws -> [NearbyPlace]
}
