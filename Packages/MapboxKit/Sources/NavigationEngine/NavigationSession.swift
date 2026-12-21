import Combine
import CoreLocation
import Foundation
import MapboxDirections
import MapboxNavigationCore
import Observation
import OnsarjCore
import OnsarjDomain

/// Uygulamanın **tek** navigasyon oturumu (CLAUDE.md 5.3 kural 5). Yalnızca uygulama katmanı bir kez oluşturur;
/// telefon ekranı ve CarPlay `status`'u dinler, kendi oturumunu açmaz. Mapbox Navigation SDK de süreç başına tek
/// sağlayıcıya izin verir.
///
/// **Rota:** Planın durakları ara nokta olarak SDK'ya hesaplatılır (`NavigationRequest`). Sürücü saparsa SDK kalan
/// duraklarla yeniden rota alır (bağlantı yoksa cihazdaki yol verisiyle); şarj durakları korunur ve `rerouted` olayı
/// şarj planının yeniden hesaplanması için verilir. Daha hızlı rota ve alternatif önerileri kapalıdır: planın
/// dışına çıkan rota değişikliği yalnızca plan üzerinden olur.
///
/// **Ses:** SDK'nın sesli yönlendirmesi cihaz dilindedir; bağlantı yokken cihazın kendi motoruna düşer (5.5).
///
/// **Konum:** `live` kipinde gerçek konum, `simulated` kipinde rota boyunca simülasyon (Debug, UI testleri).
@MainActor
@Observable
public final class NavigationSession {
    public enum LocationMode: Sendable {
        case live
        case simulated
    }

    public private(set) var status: NavigationStatus = .idle
    /// Sürmekte olan navigasyonun girdisi; navigasyon yokken `nil`.
    public private(set) var request: NavigationRequest?
    /// Varış ve yeniden rota olayları; tek dinleyici (uygulama katmanı) içindir.
    @ObservationIgnored public let events: AsyncStream<NavigationEvent>

    @ObservationIgnored private let eventSink: AsyncStream<NavigationEvent>.Continuation
    @ObservationIgnored private let mode: LocationMode
    /// Gözlenir: `NavigationMap` SDK haritasını sağlayıcı kurulunca ekler (`core` ondan okunur).
    private var provider: MapboxNavigationProvider?
    @ObservationIgnored private var voice: RouteVoiceController?
    @ObservationIgnored private var subscriptions = Set<AnyCancellable>()
    @ObservationIgnored private var tracker = NavigationTracker()
    /// Yeniden rota alındığında eski rotanın ilerlemesi; yeni rotanın ilk ilerlemesiyle karşılaştırılır.
    @ObservationIgnored private var progressBeforeReroute: NavigationTracker.Progress?
    @ObservationIgnored private let log = Log(.navigation)

    public init(mode: LocationMode) {
        self.mode = mode
        (events, eventSink) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(16))
    }

    /// SDK'nın ana nesnesi; harita görünümü (`NavigationMap`) aynı oturumu çizer.
    var core: MapboxNavigation? { provider?.mapboxNavigation }

    /// Rotayı hesaplar ve yönlendirmeyi başlatır. `stopIndex` yarıda kalan yolculukta sıradaki duraktır.
    /// - Returns: Rota alınamazsa sebebi; başarıda `nil`. Durum (`status.phase`) da buna göre değişir.
    @discardableResult
    public func start(_ request: NavigationRequest, fromStop stopIndex: Int = 0) async -> NavigationFailure? {
        let core = prepared(for: request).mapboxNavigation
        self.request = request
        tracker = NavigationTracker(stopOffset: min(max(stopIndex, 0), request.stops.count - 1))
        progressBeforeReroute = nil
        refresh(phase: .routing)
        do {
            let routes = try await core.routingProvider().calculateRoutes(options: options(for: request)).value
            guard self.request == request else { return nil }
            core.tripSession().startActiveGuidance(with: routes, startLegIndex: 0)
            refresh(phase: .guiding)
            return nil
        } catch {
            let failure = Self.failure(from: error)
            log.notice("Navigasyon rotası alınamadı: \(failure)")
            refresh(phase: .failed(failure))
            return failure
        }
    }

    /// Navigasyonu bitirir; SDK boşta kalır (konum izlenmez).
    public func stop() {
        core?.tripSession().setToIdle()
        request = nil
        tracker = NavigationTracker()
        progressBeforeReroute = nil
        status = .idle
    }

    // MARK: - Kurulum

    private func prepared(for request: NavigationRequest) -> MapboxNavigationProvider {
        if let provider { return provider }
        let provider = MapboxNavigationProvider(coreConfig: configuration(origin: request.origin))
        self.provider = provider
        voice = provider.routeVoiceController
        observe(provider.mapboxNavigation)
        return provider
    }

    private func configuration(origin: GeoCoordinate) -> CoreConfig {
        let start = CLLocation(latitude: origin.latitude, longitude: origin.longitude)
        return CoreConfig(
            routingConfig: RoutingConfig(alternativeRoutesDetectionConfig: nil, fasterRouteDetectionConfig: nil),
            locationSource: mode == .simulated ? .simulation(initialLocation: start) : .live,
            disableBackgroundTrackingLocation: false)
    }

    private func options(for request: NavigationRequest) -> NavigationRouteOptions {
        let origin: Waypoint
        if let current = core?.navigation().currentLocationMatching?.enhancedLocation {
            origin = Waypoint(location: current)
        } else {
            origin = Waypoint(coordinate: request.origin.clCoordinate)
        }
        let remaining = request.remaining(fromStop: tracker.stopOffset)
        let stops = remaining.map { Waypoint(coordinate: $0.coordinate.clCoordinate, name: $0.name) }
        let options = NavigationRouteOptions(
            waypoints: [origin] + stops, profileIdentifier: .automobileAvoidingTraffic, locale: .current,
            distanceUnit: .kilometer)
        options.includesAlternativeRoutes = false
        return options
    }

    static func failure(from error: any Error) -> NavigationFailure {
        if let error = error as? URLError, NavigationTracker.offlineCodes.contains(error.code) { return .offline }
        if let error = error as? DirectionsError {
            switch error {
            case .network: return .offline
            case .unableToRoute, .noMatches, .unableToLocate: return .noRoute
            default: return .unavailable
            }
        }
        return .unavailable
    }

    // MARK: - SDK olayları

    private func observe(_ core: MapboxNavigation) {
        let navigation = core.navigation()
        navigation.routeProgress
            .sink { [weak self] state in MainActor.assumeIsolated { self?.update(progress: state?.routeProgress) } }
            .store(in: &subscriptions)
        navigation.bannerInstructions
            .sink { [weak self] state in MainActor.assumeIsolated { self?.update(banner: state.visualInstruction) } }
            .store(in: &subscriptions)
        navigation.locationMatching
            .sink { [weak self] state in MainActor.assumeIsolated { self?.update(location: state.enhancedLocation) } }
            .store(in: &subscriptions)
        navigation.waypointsArrival
            .sink { [weak self] status in MainActor.assumeIsolated { self?.handle(arrival: status.event) } }
            .store(in: &subscriptions)
        navigation.rerouting
            .sink { [weak self] status in MainActor.assumeIsolated { self?.handle(rerouting: status.event) } }
            .store(in: &subscriptions)
    }

    private func update(progress: RouteProgress?) {
        guard request != nil else { return }
        tracker.progress = progress.map(NavigationTracker.Progress.init)
        if let before = progressBeforeReroute, let after = tracker.progress,
            after.routeDistance != before.routeDistance
        {
            progressBeforeReroute = nil
            eventSink.yield(.rerouted(addedMeters: after.distanceRemaining - before.distanceRemaining))
        }
        refresh(phase: status.phase)
    }

    private func update(banner: VisualInstructionBanner) {
        tracker.banner = banner
        refresh(phase: status.phase)
    }

    private func update(location: CLLocation) {
        tracker.location = GeoCoordinate(
            latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
        if request != nil { refresh(phase: status.phase) }
    }

    private func handle(arrival event: any WaypointArrivalEvent) {
        guard request != nil else { return }
        if event is WaypointArrivalStatus.Events.ToFinalDestination {
            refresh(phase: .arrived)
            eventSink.yield(.arrivedAtDestination)
        } else if let event = event as? WaypointArrivalStatus.Events.ToWaypoint {
            let stopIndex = tracker.stopOffset + event.legIndex
            refresh(phase: .arrivedAtStop(stopIndex: stopIndex))
            eventSink.yield(.arrivedAtStop(stopIndex: stopIndex))
        } else if event is WaypointArrivalStatus.Events.NextLegStarted {
            refresh(phase: .guiding)
        }
    }

    private func handle(rerouting event: any ReroutingEvent) {
        guard request != nil, event is ReroutingStatus.Events.Fetched else { return }
        progressBeforeReroute = tracker.progress
        if progressBeforeReroute == nil { eventSink.yield(.rerouted(addedMeters: 0)) }
    }

    private func refresh(phase: NavigationStatus.Phase) {
        status = tracker.status(phase: phase)
    }
}

extension GeoCoordinate {
    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
