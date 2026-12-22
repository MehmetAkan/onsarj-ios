import Foundation
import OnsarjDomain

/// Navigasyonun ekrana yansıyan hali. Telefon ekranı ve CarPlay aynı oturumun bu değerini dinler (CLAUDE.md 5.3
/// kural 5).
public struct NavigationStatus: Sendable, Equatable {
    public enum Phase: Sendable, Equatable {
        /// Navigasyon yok.
        case idle
        /// Rota hesaplanıyor.
        case routing
        /// Yönlendirme sürüyor.
        case guiding
        /// Ara durağa (şarj ya da kullanıcı durağı) varıldı; `stopIndex` durağın `NavigationRequest.stops` sırası.
        case arrivedAtStop(stopIndex: Int)
        /// Hedefe varıldı.
        case arrived
        /// Rota alınamadı.
        case failed(NavigationFailure)
    }

    public let phase: Phase
    /// Sıradaki manevra; yönlendirme yokken `nil`.
    public let maneuver: NavigationManeuver?
    /// Sıradaki durak (`NavigationRequest.stops` sırası).
    public let nextStopIndex: Int
    /// Sıradaki durağa kalan mesafe ve süre.
    public let distanceToNextStopMeters: Double?
    public let timeToNextStop: TimeInterval?
    /// Hedefe kalan mesafe ve süre (şarj süreleri hariç; SDK yalnızca sürüşü bilir).
    public let distanceRemainingMeters: Double?
    public let drivingTimeRemaining: TimeInterval?
    /// Rotada gidilen oran (0 başlangıç, 1 hedef); `NavigationRouteOverview` ile aynı ölçek.
    public let routePosition: Double?
    /// Sürücünün eşleştirilmiş son konumu.
    public let location: GeoCoordinate?

    public init(
        phase: Phase,
        maneuver: NavigationManeuver? = nil,
        nextStopIndex: Int = 0,
        distanceToNextStopMeters: Double? = nil,
        timeToNextStop: TimeInterval? = nil,
        distanceRemainingMeters: Double? = nil,
        drivingTimeRemaining: TimeInterval? = nil,
        routePosition: Double? = nil,
        location: GeoCoordinate? = nil
    ) {
        self.phase = phase
        self.maneuver = maneuver
        self.nextStopIndex = nextStopIndex
        self.distanceToNextStopMeters = distanceToNextStopMeters
        self.timeToNextStop = timeToNextStop
        self.distanceRemainingMeters = distanceRemainingMeters
        self.drivingTimeRemaining = drivingTimeRemaining
        self.routePosition = routePosition
        self.location = location
    }

    public static let idle = NavigationStatus(phase: .idle)
}

/// Sıradaki manevra: talimat metni (SDK'nın, istenen dilde), manevraya kalan mesafe ve simge türü.
public struct NavigationManeuver: Sendable, Equatable {
    public enum Kind: Sendable, Equatable, CaseIterable {
        case straight
        case slightLeft
        case left
        case sharpLeft
        case slightRight
        case right
        case sharpRight
        case uTurn
        case roundabout
        case merge
        case exitLeft
        case exitRight
        case arrive
    }

    public let kind: Kind
    public let text: String
    public let distanceMeters: Double

    public init(kind: Kind, text: String, distanceMeters: Double) {
        self.kind = kind
        self.text = text
        self.distanceMeters = distanceMeters
    }
}

/// Navigasyonun başlatılamama sebebi.
public enum NavigationFailure: Error, Sendable, Equatable {
    /// Duraklar arasında yol bulunamadı.
    case noRoute
    /// Bağlantı yok; rota alınamadı.
    case offline
    /// Diğer hatalar; yeniden denenebilir.
    case unavailable
}
