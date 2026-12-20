/// Yer araması (K-29 ek notu: backend üzerinden): yazarken öneriler, seçilince konum.
///
/// Arama **oturum** olarak faturalanır: aynı oturum belirtecini paylaşan öneriler ve onları bitiren bir çözme. Arama
/// sayfası her açılışta `beginSession()` çağırır; oturum `resolve(_:)` ile biter. Sonuçlar cihazda kalıcı saklanmaz.
public protocol PlaceSearching: Sendable {
    /// Yeni bir arama oturumu başlatır (sayfa açıldı).
    func beginSession() async

    /// Sorguya göre öneriler; `near` varsa yakındakiler öne alınır.
    func suggestions(for query: String, near: GeoCoordinate?) async throws -> [PlaceSuggestion]

    /// Önerinin koordinatlı yeri; oturumu bitirir. Bulunamazsa `PlaceSearchError.notFound`.
    func resolve(_ id: PlaceSuggestion.ID) async throws -> RoutePoint

    /// Koordinata en yakın adres (haritada iğneyle seçilen yer). Dönen noktanın koordinatı verilen koordinattır;
    /// adres yalnızca ad ve alt satırı verir. Oturuma bağlı değildir. Adres yoksa `PlaceSearchError.notFound`.
    func address(at coordinate: GeoCoordinate) async throws -> RoutePoint
}
