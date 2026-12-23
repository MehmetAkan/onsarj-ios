/// Navigasyon oturumunun olayları: yolculuk kaydını (`JourneyRepository`) ilerletmek ve yeniden plan istemek için
/// uygulama katmanı dinler.
public enum NavigationEvent: Sendable, Equatable {
    /// Ara durağa varıldı (`NavigationRequest.stops` sırası).
    case arrivedAtStop(stopIndex: Int)
    /// Hedefe varıldı.
    case arrivedAtDestination
    /// Sürücü rotadan saptı; SDK kalan duraklarla yeni rota aldı. `addedMeters` yeni rotanın kalan mesafesinden
    /// eskisininki çıkarılarak bulunur (kısalan rotada negatif); şarj planının yeniden hesaplanıp hesaplanmayacağına
    /// dinleyici bununla karar verir (`replans`).
    case rerouted(addedMeters: Double)
}
