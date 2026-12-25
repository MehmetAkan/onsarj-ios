import Foundation
import MapboxDirections
import MapboxNavigationCore
import OnsarjDomain

/// SDK'dan gelen son değerler ve onlardan kurulan `NavigationStatus`. Oturumun durum hesabını SDK aboneliklerinden
/// ayırır.
struct NavigationTracker {
    /// İlerlemenin ekranda kullanılan kısmı.
    struct Progress: Equatable {
        let legIndex: Int
        let legDistanceRemaining: Double
        let legDurationRemaining: TimeInterval
        let stepDistanceRemaining: Double
        /// Sıradaki manevradan sonra girilen yolun adımı (yön kartındaki yol adı).
        let upcomingStep: RouteStep?
        /// Sıradaki manevradan sonraki adım; iki manevra arka arkayaysa yön kartında "hemen ardından" olarak yazılır.
        let followOnStep: RouteStep?
        /// Sıradaki manevraya kalan süre.
        let stepDurationRemaining: TimeInterval
        let distanceRemaining: Double
        let durationRemaining: TimeInterval
        /// Rotanın toplam uzunluğu; yeniden rota alındığında değişir ve yeni rotanın ilk ilerlemesini ayırt eder.
        let routeDistance: Double

        /// Rotada gidilen oran (0 başlangıç, 1 hedef).
        var routePosition: Double {
            guard routeDistance > 0 else { return 0 }
            return min(max(1 - distanceRemaining / routeDistance, 0), 1)
        }

        init(_ progress: RouteProgress) {
            legIndex = progress.legIndex
            legDistanceRemaining = progress.currentLegProgress.distanceRemaining
            legDurationRemaining = progress.currentLegProgress.durationRemaining
            stepDistanceRemaining = progress.currentLegProgress.currentStepProgress.distanceRemaining
            upcomingStep = progress.currentLegProgress.upcomingStep
            followOnStep = progress.currentLegProgress.followOnStep
            stepDurationRemaining = progress.currentLegProgress.currentStepProgress.durationRemaining
            distanceRemaining = progress.distanceRemaining
            durationRemaining = progress.durationRemaining
            routeDistance = progress.route.distance
        }
    }

    /// Bağlantı yokluğu sayılan `URLError` kodları.
    static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost, .cannotConnectToHost,
        .dataNotAllowed, .internationalRoamingOff,
    ]

    /// Rota bu durağın sırasından başladı (yarıda kalan yolculuk); SDK'nın bacak sırası buna eklenir.
    var stopOffset = 0
    var progress: Progress?
    var banner: VisualInstructionBanner?
    var location: GeoCoordinate?
    var speed = NavigationSpeed.unknown

    func status(phase: NavigationStatus.Phase) -> NavigationStatus {
        NavigationStatus(
            phase: phase,
            maneuver: isGuiding(phase) ? maneuver : nil,
            nextStopIndex: stopOffset + (progress?.legIndex ?? 0),
            distanceToNextStopMeters: progress?.legDistanceRemaining,
            timeToNextStop: progress?.legDurationRemaining,
            distanceRemainingMeters: progress?.distanceRemaining,
            drivingTimeRemaining: progress?.durationRemaining,
            routePosition: progress.map(\.routePosition),
            location: location,
            speed: speed)
    }

    private var maneuver: NavigationManeuver? {
        guard let banner else { return nil }
        return ManeuverMapper.maneuver(from: banner, progress: progress)
    }

    private func isGuiding(_ phase: NavigationStatus.Phase) -> Bool {
        if case .guiding = phase { return true }
        return false
    }
}
