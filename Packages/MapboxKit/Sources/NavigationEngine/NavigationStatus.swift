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
    /// Aracın hızı ve yolun hız sınırı.
    public let speed: NavigationSpeed

    public init(
        phase: Phase,
        maneuver: NavigationManeuver? = nil,
        nextStopIndex: Int = 0,
        distanceToNextStopMeters: Double? = nil,
        timeToNextStop: TimeInterval? = nil,
        distanceRemainingMeters: Double? = nil,
        drivingTimeRemaining: TimeInterval? = nil,
        routePosition: Double? = nil,
        location: GeoCoordinate? = nil,
        speed: NavigationSpeed = .unknown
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
        self.speed = speed
    }

    public static let idle = NavigationStatus(phase: .idle)
}

/// Sıradaki manevra: talimat metni (SDK'nın, istenen dilde), girilecek yolun kısa adı, manevraya kalan mesafe ve
/// simge türü.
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
    /// Tam talimat ("3150. Sokak'a sola dönün"); CarPlay ve sesli okuma için.
    public let text: String
    /// Manevradan sonra girilen yolun kısaltılmış adı ("3150. Sok.") ya da adı yoksa numarası ("D-400"); ikisi de
    /// yoksa `nil`. Telefondaki yön kartı yalnızca bunu gösterir (`RoadNameAbbreviation`).
    public let roadName: String?
    /// Kartın altındaki ek bilgi satırı; yoksa `nil` ve satır görünmez.
    public let note: Note?
    public let distanceMeters: Double

    /// Yön kartının ek bilgi satırı. Yalnızca motorun verdiği veriden çıkar, tahmin edilmez.
    public enum Note: Sendable, Equatable {
        /// Dönel kavşakta kaçıncı çıkıştan çıkılacağı ("Dönel kavşakta 2. çıkış").
        case roundaboutExit(Int)
        /// Hedefin yolun hangi yanında olduğu ("Hedef sağda").
        case arrivalSide(Side)
        /// Sıradaki manevradan hemen sonra (yaklaşık 18 sn içinde) gelen ikinci manevra ("Hemen ardından", oku).
        case then(Kind)
    }

    public enum Side: Sendable, Equatable {
        case left
        case right
    }

    public init(kind: Kind, text: String, roadName: String? = nil, note: Note? = nil, distanceMeters: Double) {
        self.kind = kind
        self.text = text
        self.roadName = roadName
        self.note = note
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
