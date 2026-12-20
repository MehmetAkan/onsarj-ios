import CoreLocation
import OnsarjDomain

/// Arama sayfasının kaynakları; somut uygulamaları uygulama katmanı bağlar (CLAUDE.md 5.3 kural 2).
public struct SearchSources {
    /// Yer önerileri ve seçilen yerin konumu (backend üzerinden, K-29 ek notu).
    public let places: any PlaceSearching
    /// Geçmişteki istasyonun yeniden çözülmesi (`stationDetail`).
    public let stations: any StationRepository
    /// Arama geçmişi (yalnızca istasyonlar, K-29).
    public let history: any SearchHistoryStoring
    /// Kayıtlı yerler; kayıt kipinde (`SearchMode.save`) seçilen yer buraya kaydedilir.
    public let savedPlaces: any SavedPlaces
    /// Kullanıcının konum akışı; son konum yakındaki yerleri öne almak için kullanılır. İzin yoksa akış bekler,
    /// arama konumsuz yapılır.
    public let locationUpdates: @MainActor () -> AsyncStream<CLLocation>

    public init(
        places: any PlaceSearching,
        stations: any StationRepository,
        history: any SearchHistoryStoring,
        savedPlaces: any SavedPlaces,
        locationUpdates: @escaping @MainActor () -> AsyncStream<CLLocation>
    ) {
        self.places = places
        self.stations = stations
        self.history = history
        self.savedPlaces = savedPlaces
        self.locationUpdates = locationUpdates
    }
}
