import AVFAudio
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
/// Sürücünün tercihi (`setVoice`) sağlayıcı kurulmadan verilebilir; kurulunca uygulanır. Ses düzeyini yalnızca
/// SDK'nın çevrimiçi sesi uygular; cihazın kendi motoru cihazın ses düzeyini kullanır. Ses oturumunu SDK yönetir ve
/// Apple'ın navigasyon kuralına uyar: `playback` + `voicePrompt`, radyoyu kısar (`duckOthers`), konuşma sesini keser
/// (`interruptSpokenAudioAndMixWithOthers`), oturum yalnızca konuşurken açıktır. Sistem sesli komut istemiyorsa
/// (`promptStyle == .none`, ör. telefon görüşmesi) yönlendirme konum turunda susturulur (`speaks`).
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
    /// Rotanın trafik ve durak özeti (yolculuk çubuğu); rota değişince ya da SDK tazeleyince yenilenir.
    public private(set) var routeOverview: NavigationRouteOverview?
    /// Etkin rotanın çizgisi (başlangıçtan hedefe); yeniden rota alınınca değişir, navigasyon yokken boş. Haritadaki
    /// arama sonuçlarının rotaya göre yeri (ileride, hangi yanda) bununla hesaplanır.
    public private(set) var routeShape: [GeoCoordinate] = []
    /// Varış ve yeniden rota olayları; tek dinleyici (uygulama katmanı) içindir.
    @ObservationIgnored public let events: AsyncStream<NavigationEvent>

    @ObservationIgnored private let eventSink: AsyncStream<NavigationEvent>.Continuation
    @ObservationIgnored private let mode: LocationMode
    /// Gözlenir: `NavigationMap` SDK haritasını sağlayıcı kurulunca ekler (`core` ondan okunur).
    private var provider: MapboxNavigationProvider?
    @ObservationIgnored private var voice: RouteVoiceController?
    /// Sürücünün ses tercihi; sağlayıcı kurulunca ve her değişiklikte SDK'ya verilir.
    @ObservationIgnored private var voiceSetting = (isMuted: false, volume: Float(1))
    /// Sistemin son bildirdiği sesli komut biçimi; değişince ses yeniden uygulanır.
    @ObservationIgnored private var promptStyle = AVAudioSession.PromptStyle.normal
    @ObservationIgnored private var subscriptions = Set<AnyCancellable>()
    @ObservationIgnored private var tracker = NavigationTracker()
    /// SDK rotayı tazeledi; özet bir sonraki ilerlemede yeniden kurulur.
    @ObservationIgnored private var overviewIsStale = true
    /// Yeniden rota alındığında eski rotanın ilerlemesi; yeni rotanın ilk ilerlemesiyle karşılaştırılır.
    @ObservationIgnored private var progressBeforeReroute: NavigationTracker.Progress?
    @ObservationIgnored private let log = Log(.navigation)

    public init(mode: LocationMode) {
        self.mode = mode
        (events, eventSink) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(16))
    }

    /// SDK'nın ana nesnesi; harita görünümü (`NavigationMap`) aynı oturumu çizer.
    var core: MapboxNavigation? { provider?.mapboxNavigation }

    /// Navigasyon haritasının ilk kamera merkezi: SDK'nın son eşlediği konum, yoksa sürmekte olan navigasyonun
    /// başlangıcı. İkisi de yoksa `nil`.
    var initialMapCenter: GeoCoordinate? {
        if let location = core?.navigation().currentLocationMatching?.enhancedLocation {
            return GeoCoordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
        }
        return request?.origin
    }

    /// Rotayı hesaplar ve yönlendirmeyi başlatır. `stopIndex` yarıda kalan yolculukta sıradaki duraktır.
    /// - Returns: Rota alınamazsa sebebi; başarıda `nil`. Durum (`status.phase`) da buna göre değişir.
    @discardableResult
    public func start(_ request: NavigationRequest, fromStop stopIndex: Int = 0) async -> NavigationFailure? {
        let core = prepared(for: request).mapboxNavigation
        self.request = request
        tracker = NavigationTracker(stopOffset: min(max(stopIndex, 0), request.stops.count - 1))
        progressBeforeReroute = nil
        routeOverview = nil
        routeShape = []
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

    /// Sesli yönlendirmeyi açar ya da kapatır ve ses düzeyini (0…1) verir.
    public func setVoice(isMuted: Bool, volume: Float) {
        voiceSetting = (isMuted, min(max(volume, 0), 1))
        applyVoice()
    }

    private func applyVoice() {
        guard let synthesizer = voice?.speechSynthesizer else { return }
        synthesizer.muted = !Self.speaks(isMuted: voiceSetting.isMuted, promptStyle: promptStyle)
        synthesizer.volume = .override(voiceSetting.volume)
    }

    /// Sesli yönlendirme konuşur mu: sürücü kapatmadıysa ve sistem sesli komut istiyorsa. Kısa biçimde (`short`,
    /// ör. araçta başka bir uygulama konuşurken) talimat yine okunur; talimatlar zaten kısadır.
    nonisolated static func speaks(isMuted: Bool, promptStyle: AVAudioSession.PromptStyle) -> Bool {
        !isMuted && promptStyle != .none
    }

    /// Konum turunda: sistemin sesli komut biçimi değiştiyse ses yeniden uygulanır.
    private func refreshPromptStyle() {
        let current = AVAudioSession.sharedInstance().promptStyle
        guard current != promptStyle else { return }
        promptStyle = current
        applyVoice()
    }

    /// Navigasyonu bitirir; SDK boşta kalır (konum izlenmez).
    public func stop() {
        core?.tripSession().setToIdle()
        request = nil
        tracker = NavigationTracker()
        progressBeforeReroute = nil
        routeOverview = nil
        routeShape = []
        status = .idle
    }

    // MARK: - Kurulum

    private func prepared(for request: NavigationRequest) -> MapboxNavigationProvider {
        if let provider { return provider }
        let provider = MapboxNavigationProvider(coreConfig: configuration(origin: request.origin))
        self.provider = provider
        voice = provider.routeVoiceController
        applyVoice()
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
        // Yolculuk çubuğunun trafik parçaları için parça uzunlukları (`NavigationRouteOverview`).
        options.attributeOptions.insert(.distance)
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
            .sink { [weak self] state in MainActor.assumeIsolated { self?.update(matching: state) } }
            .store(in: &subscriptions)
        navigation.waypointsArrival
            .sink { [weak self] status in MainActor.assumeIsolated { self?.handle(arrival: status.event) } }
            .store(in: &subscriptions)
        navigation.routeRefreshing
            .sink { [weak self] status in
                MainActor.assumeIsolated {
                    if status.event is RefreshingStatus.Events.Refreshed { self?.overviewIsStale = true }
                }
            }
            .store(in: &subscriptions)
        navigation.rerouting
            .sink { [weak self] status in MainActor.assumeIsolated { self?.handle(rerouting: status.event) } }
            .store(in: &subscriptions)
    }

    private func update(progress: RouteProgress?) {
        guard request != nil else { return }
        let routeChanged = tracker.progress?.routeDistance != progress?.route.distance
        tracker.progress = progress.map(NavigationTracker.Progress.init)
        if let progress, routeChanged {
            let coordinates = progress.route.shape?.coordinates ?? []
            routeShape = coordinates.map { GeoCoordinate(latitude: $0.latitude, longitude: $0.longitude) }
        }
        if let progress, routeChanged || overviewIsStale {
            overviewIsStale = false
            routeOverview = RouteOverviewMapper.overview(
                of: progress.route, firstStopIndex: tracker.stopOffset, stops: request?.stops ?? [])
        }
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

    /// Eşlenen konum ve hız. Hız ham konumdan alınır: eşlenen konumun hızı ölçülemediğinde 0 görünür.
    private func update(matching state: MapMatchingState) {
        let location = state.enhancedLocation
        tracker.location = GeoCoordinate(
            latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
        tracker.speed = NavigationSpeed(metersPerSecond: state.location.speed, limit: state.speedLimit.value)
        if request != nil {
            refresh(phase: status.phase)
            refreshPromptStyle()
        }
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
