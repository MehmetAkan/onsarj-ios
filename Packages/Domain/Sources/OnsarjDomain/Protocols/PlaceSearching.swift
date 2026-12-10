/// Yer araması (K-29): yazarken öneriler, seçilince konum.
///
/// Sağlayıcı aramayı **oturum** olarak faturalayabilir (Mapbox Search Box: öneri dizisi + bir çözme). Arama
/// sayfası her açılışta `beginSession()` çağırır; oturum `resolve(_:)` ile biter.
public protocol PlaceSearching: Sendable {
    /// Yeni bir arama oturumu başlatır (sayfa açıldı).
    func beginSession() async

    /// Sorguya göre öneriler; `near` varsa yakındakiler öne alınır.
    func suggestions(for query: String, near: GeoCoordinate?) async throws -> [PlaceSuggestion]

    /// Önerinin koordinatlı yeri; oturumu bitirir. Bulunamazsa `PlaceSearchError.notFound`.
    func resolve(_ id: PlaceSuggestion.ID) async throws -> RoutePoint
}
