/// Navigasyon oturumunun olayları: yolculuk kaydını (`JourneyRepository`) ilerletmek ve yeniden plan istemek için
/// uygulama katmanı dinler.
public enum NavigationEvent: Sendable, Equatable {
    /// Ara durağa varıldı (`NavigationRequest.stops` sırası).
    case arrivedAtStop(stopIndex: Int)
    /// Hedefe varıldı.
    case arrivedAtDestination
    /// Sürücü rotadan saptı; SDK kalan duraklarla yeni rota aldı. Şarj planı yeniden hesaplanmalı (`replans`).
    case rerouted
}
