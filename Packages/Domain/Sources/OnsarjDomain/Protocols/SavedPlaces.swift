/// Kullanıcının kayıtlı yerleri. Yalnızca hesaplı kullanıcıya açıktır (K-30). Hatalar `SavedPlaceError`.
public protocol SavedPlaces: Sendable {
    /// Kayıtlar: önce ev ve iş, sonra eklenme sırasıyla diğerleri.
    func savedPlaces() async throws -> [SavedPlace]

    /// Yeri kaydeder. Ad `SavedPlace.validName` ile doğrulanır; geçersizse istek gönderilmez ve `invalidName`
    /// fırlatılır. Adres `SavedPlace.storedAddress` ile hazırlanır. Ev ya da iş kaydı eskisinin yerini alır.
    func save(
        _ kind: SavedPlace.Kind,
        name: String,
        address: String?,
        coordinate: GeoCoordinate
    ) async throws -> SavedPlace

    /// Kaydı yeniden adlandırır; ad `save` gibi doğrulanır.
    func rename(_ id: SavedPlace.ID, to name: String) async throws -> SavedPlace

    /// Kaydı siler.
    func delete(_ id: SavedPlace.ID) async throws
}
