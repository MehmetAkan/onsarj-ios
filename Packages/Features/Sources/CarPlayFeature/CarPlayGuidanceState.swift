import Foundation
import NavigationEngine

/// Araç ekranının navigasyon durumu; tek navigasyon oturumunun durumundan (`NavigationStatus`) türetilir
/// (CLAUDE.md 5.3 kural 5). Araç kendi navigasyonunu açmaz, telefonda başlayanı yansıtır.
enum CarPlayGuidanceState: Equatable {
    /// Navigasyon yok; araçta yolculuk açık değil.
    case idle
    /// Rota hesaplanıyor; araçta yolculuk "yükleniyor" olarak bekler.
    case loading
    /// Yönlendirme sürüyor.
    case guiding(Guidance)
    /// Ara durağa varıldı; yolculuk durakta bekler (`stopIndex` `NavigationRequest.stops` sırası).
    case atStop(stopIndex: Int)
    /// Hedefe varıldı; araçtaki yolculuk tamamlanır.
    case arrived

    /// Yönlendirme sırasında araca giden bilgiler.
    struct Guidance: Equatable {
        /// Sıradaki manevra; SDK ilk talimatı vermeden önce `nil`.
        let maneuver: NavigationManeuver?
        /// Sıradaki manevraya kalan tahmin.
        let maneuverEstimate: CarPlayTravelEstimate?
        /// Hedefe kalan tahmin; süreye kalan şarj süreleri dahildir.
        let tripEstimate: CarPlayTravelEstimate?
    }

    /// Rota alınamadığında (`failed`) araçtaki yolculuk kapanır; tekrar deneme telefondadır ve başarılı olursa
    /// yolculuk araçta yeniden açılır.
    /// - Parameter remainingTime: Hedefe kalan süre, kalan şarj süreleri dahil (telefondaki alt şeritle aynı);
    ///   verilmezse yalnızca sürüş süresi.
    init(_ status: NavigationStatus, remainingTime: TimeInterval? = nil) {
        switch status.phase {
        case .idle, .failed: self = .idle
        case .routing: self = .loading
        case .arrivedAtStop(let index): self = .atStop(stopIndex: index)
        case .arrived: self = .arrived
        case .guiding: self = .guiding(Guidance(status, remainingTime: remainingTime))
        }
    }
}

extension CarPlayGuidanceState.Guidance {
    init(_ status: NavigationStatus, remainingTime: TimeInterval?) {
        maneuver = status.maneuver
        maneuverEstimate = status.maneuver.map {
            CarPlayTravelEstimate(meters: $0.distanceMeters, seconds: nil)
        }
        tripEstimate = zip(status.distanceRemainingMeters, remainingTime ?? status.drivingTimeRemaining)
            .map {
                CarPlayTravelEstimate(meters: $0, seconds: $1)
            }
    }
}

private func zip<A, B>(_ first: A?, _ second: B?) -> (A, B)? {
    guard let first, let second else { return nil }
    return (first, second)
}
