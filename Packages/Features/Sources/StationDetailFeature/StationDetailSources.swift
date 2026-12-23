import OnsarjDomain

/// İstasyon detayının ve oylar sayfasının veri kaynakları; uygulama katmanı bir kez kurar, liste ve detay paylaşır.
public struct StationDetailSources {
    let stations: any StationRepository
    let favorites: any FavoriteStations
    let ratings: any StationRating
    let authorizeRating: @MainActor () async -> Bool

    /// - Parameters:
    ///   - stations: Liste ve detayın kaynağı.
    ///   - favorites: Favori düğmesi.
    ///   - ratings: Oylar sayfası.
    ///   - authorizeRating: Oy vermeden önce; misafirde kayıt/giriş modalı açılır, sonucu beklenir (K-30).
    ///     `false` ise oy gönderilmez.
    public init(
        stations: any StationRepository,
        favorites: any FavoriteStations,
        ratings: any StationRating,
        authorizeRating: @escaping @MainActor () async -> Bool
    ) {
        self.stations = stations
        self.favorites = favorites
        self.ratings = ratings
        self.authorizeRating = authorizeRating
    }
}
