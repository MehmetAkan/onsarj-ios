import OnsarjDomain

/// İstasyon detayının ve oylar sayfasının veri kaynakları; uygulama katmanı bir kez kurar, liste ve detay paylaşır.
public struct StationDetailSources {
    let stations: any StationRepository
    let favorites: any FavoriteStations
    let ratings: any StationRating
    let authorizeRating: @MainActor () async -> Bool
    /// Arama geçmişi: yüklenen istasyon "Son arananlar"a yazılır; `nil` ise yazılmaz (testler, önizlemeler).
    let history: (any SearchHistoryStoring)?

    /// - Parameters:
    ///   - stations: Liste ve detayın kaynağı.
    ///   - favorites: Favori düğmesi.
    ///   - ratings: Oylar sayfası.
    ///   - authorizeRating: Oy vermeden önce; misafirde kayıt/giriş modalı açılır, sonucu beklenir (K-30).
    ///     `false` ise oy gönderilmez.
    ///   - history: Arama geçmişi; detayı yüklenen istasyon "Son arananlar"a yazılır.
    public init(
        stations: any StationRepository,
        favorites: any FavoriteStations,
        ratings: any StationRating,
        authorizeRating: @escaping @MainActor () async -> Bool,
        history: (any SearchHistoryStoring)? = nil
    ) {
        self.stations = stations
        self.favorites = favorites
        self.ratings = ratings
        self.authorizeRating = authorizeRating
        self.history = history
    }
}
