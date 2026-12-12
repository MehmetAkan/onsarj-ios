import CoreLocation
import OnsarjDomain

/// Arama sayfasının kaynakları; somut uygulamaları uygulama katmanı bağlar (CLAUDE.md 5.3 kural 2).
public struct SearchSources {
    /// Yer önerileri ve seçilen yerin konumu (Mapbox Search Box, K-29).
    public let places: any PlaceSearching
    /// Ad veya ağ adıyla eşleşen istasyonlar; geçmişteki istasyonun yeniden çözülmesi.
    public let stations: any StationRepository
    /// Arama geçmişi (yalnızca istasyonlar, K-29).
    public let history: any SearchHistoryStoring
    /// Kullanıcının konum akışı; son konum yakındaki yerleri öne almak için kullanılır. İzin yoksa akış bekler,
    /// arama konumsuz yapılır.
    public let locationUpdates: @MainActor () -> AsyncStream<CLLocation>

    public init(
        places: any PlaceSearching,
        stations: any StationRepository,
        history: any SearchHistoryStoring,
        locationUpdates: @escaping @MainActor () -> AsyncStream<CLLocation>
    ) {
        self.places = places
        self.stations = stations
        self.history = history
        self.locationUpdates = locationUpdates
    }
}
