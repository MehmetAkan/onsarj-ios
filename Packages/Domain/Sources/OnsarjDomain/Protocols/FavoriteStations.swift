/// Kullanıcının favori istasyonları. Misafire de açıktır.
public protocol FavoriteStations: Sendable {
    /// Favoriler, en yeni eklenen başta. Satırlarda uzaklık yoktur (`distanceMeters` `nil`).
    func favorites() async throws -> [StationListItem]

    /// İstasyonu favorilere ekler ya da çıkarır; tekrarı etkisizdir. İstasyon yoksa
    /// `StationRepositoryError.stationNotFound`.
    func setFavorite(_ id: Station.ID, _ isFavorite: Bool) async throws
}
