import CarPlay
import CoreLocation
import MapEngine
import NavigationEngine
import Observation
import OnsarjDomain

/// Araç ekranındaki haritanın durumu: kamera, kullanıcının konumu ve istasyonlar.
///
/// Navigasyon sürerken (telefonda başlayan, tek oturum: CLAUDE.md 5.3 kural 5) harita navigasyon haritasına geçer:
/// rota, konum göstergesi ve takip kamerası (`navigationCamera`). Düğmeler ve hareketler o sırada navigasyon
/// kamerasını yönetir; navigasyon bitince istasyon haritası kaldığı yerden sürer.
///
/// Telefon ekranının haritasından bağımsızdır; ikisi aynı istasyon deposunu ve konum kaynağını paylaşır ama kendi
/// kameralarını taşır. Harita `initialRegion` ile açılır; ilk konum gelince kullanıcıyı izlemeye başlar.
/// Konum izni araçta istenmez: izin yoksa konum akışı bekler ve harita açılış bölgesinde kalır.
@MainActor
@Observable
public final class CarPlayMapModel {
    public let camera: MapCamera
    public let stationFeed: StationFeed
    public private(set) var userLocation: CLLocation?
    /// Uygulamanın tek navigasyon oturumu; araç yalnızca dinler.
    public let navigation: NavigationSession
    /// Navigasyon haritasının kamerası; telefondaki navigasyon ekranınınkinden bağımsızdır.
    public let navigationCamera = NavigationCameraControl()

    /// Navigasyon sürüyor mu (rota hesaplanırken, yönlendirmede, durakta).
    public var isNavigating: Bool { navigation.request != nil }
    /// "Başlat"tan önce önizlenen planlar; varken istasyonlar gizlenir, planlar çizilir ve kamera rotaya sığar.
    public private(set) var tripPreview: CarPlayTripPreview?

    @ObservationIgnored private let locationUpdates: () -> AsyncStream<CLLocation>
    /// İki parmakla yakınlaştırmada bir önceki ölçek; hareket ölçeği başlangıca göre verir.
    @ObservationIgnored private var lastZoomScale: Double = 1
    /// Sürükleme hareketinde bir önceki toplam kayma; hareket kaymayı başlangıca göre verir.
    @ObservationIgnored private var lastPanTranslation: CGPoint = .zero
    /// Navigasyon kamerasında iki parmakla yakınlaştırmanın henüz bir kademeye ulaşmamış kısmı.
    @ObservationIgnored private var pendingNavigationZoom: Double = 0

    /// - Parameters:
    ///   - stationRepository: İstasyonların kaynağı (telefondaki haritayla aynı depo).
    ///   - locationUpdates: Kullanıcının konum akışı; izin yokken bekler.
    ///   - initialRegion: Konum gelene kadar gösterilen bölge; `nil` ise dünya.
    ///   - navigation: Uygulamanın tek navigasyon oturumu.
    public init(
        navigation: NavigationSession,
        stationRepository: any StationRepository,
        locationUpdates: @escaping () -> AsyncStream<CLLocation>,
        initialRegion: GeoBoundingBox?
    ) {
        self.navigation = navigation
        self.locationUpdates = locationUpdates
        stationFeed = StationFeed(repository: stationRepository)
        camera = MapCamera(initialRegion: initialRegion.map(MapCamera.Region.init))
    }

    /// Konum akışını dinler; harita göründüğü sürece çalışır.
    func observeLocation() async {
        for await location in locationUpdates() {
            // İlk konum gelince kamera kullanıcıya gider; öncesinde açılış bölgesi görünür.
            if userLocation == nil { camera.followUser() }
            userLocation = location
        }
    }

    public func zoomIn() {
        if isNavigating { navigationCamera.zoomIn() } else { camera.zoomIn() }
    }

    public func zoomOut() {
        if isNavigating { navigationCamera.zoomOut() } else { camera.zoomOut() }
    }

    /// Konumuma dön; navigasyonda araç takibine döner.
    public func recenter() {
        if isNavigating { navigationCamera.recenter() } else { camera.followUser() }
    }

    /// Kaydırma kipindeki yön düğmeleri (aracın düğmesi, çevirmeli kumandası veya dokunmatik okları).
    public func pan(_ direction: CPMapTemplate.PanDirection) {
        guard isNavigating else {
            if direction.contains(.up) { camera.pan(.up) }
            if direction.contains(.down) { camera.pan(.down) }
            if direction.contains(.left) { camera.pan(.left) }
            if direction.contains(.right) { camera.pan(.right) }
            return
        }
        panNavigation(direction)
    }

    /// Navigasyon haritasında yön düğmesi: istasyon haritasıyla aynı pay (`MapCamera.panFraction`).
    private func panNavigation(_ direction: CPMapTemplate.PanDirection) {
        let size = navigationCamera.viewSize
        let step = MapCamera.panFraction
        var dx = 0.0
        var dy = 0.0
        if direction.contains(.up) { dy += size.height * step }
        if direction.contains(.down) { dy -= size.height * step }
        if direction.contains(.left) { dx += size.width * step }
        if direction.contains(.right) { dx -= size.width * step }
        navigationCamera.pan(byX: dx, y: dy)
    }

    /// Aracın dokunmatik ekranında sürükleme başladı.
    public func panGestureBegan() {
        lastPanTranslation = .zero
    }

    /// Sürükleme sürüyor; `translation` hareketin başından beri toplam kayma (nokta).
    public func panGestureChanged(translation: CGPoint) {
        let dx = translation.x - lastPanTranslation.x
        let dy = translation.y - lastPanTranslation.y
        lastPanTranslation = translation
        if isNavigating { navigationCamera.pan(byX: dx, y: dy) } else { camera.pan(byX: dx, y: dy) }
    }

    /// Aracın dokunmatik ekranında iki parmakla yakınlaştırma başladı (iOS 26 ve sonrası).
    public func zoomGestureBegan() {
        lastZoomScale = 1
        pendingNavigationZoom = 0
    }

    /// Yakınlaştırma sürüyor; `scale` hareketin başına göre ölçek (1 = değişmedi). Navigasyon kamerası yakınlığı
    /// düğmelerdeki kademelerle değiştirir; hareket bir kademe biriktirince uygulanır.
    public func zoomGestureChanged(scale: Double) {
        guard scale > 0 else { return }
        let delta = log2(scale / lastZoomScale)
        lastZoomScale = scale
        guard isNavigating else {
            camera.zoom(by: delta)
            return
        }
        pendingNavigationZoom += delta
        while pendingNavigationZoom >= 1 {
            navigationCamera.zoomIn()
            pendingNavigationZoom -= 1
        }
        while pendingNavigationZoom <= -1 {
            navigationCamera.zoomOut()
            pendingNavigationZoom += 1
        }
    }

    /// Planların önizlemesi açıldı; ilk plan seçilidir.
    public func showTripPreview(_ plans: [RoutePlan], startsAtCurrentLocation: Bool) {
        tripPreview = CarPlayTripPreview(plans: plans, startsAtCurrentLocation: startsAtCurrentLocation)
    }

    /// Önizleme kartında başka bir seçenek seçildi.
    public func selectPreviewedPlan(_ id: RoutePlan.ID) {
        tripPreview?.select(id)
    }

    /// Önizleme kapandı: rota kalkar, istasyonlar döner ve konum biliniyorsa kamera kullanıcıya döner.
    public func hideTripPreview() {
        guard tripPreview != nil else { return }
        tripPreview = nil
        if userLocation != nil { camera.followUser() }
    }

    /// İstasyon haritası yeniden göründü (navigasyon bitti); konum biliniyorsa kamera kullanıcıya döner. İlk açılışta
    /// konum henüz yoktur, harita açılış bölgesinde kalır.
    func stationMapDidAppear() {
        guard userLocation != nil else { return }
        camera.followUser()
    }

    /// Kamera durdu; görünen bölgenin istasyonları istenir.
    func cameraDidIdle(_ visible: GeoBoundingBox, zoom: Double) {
        stationFeed.cameraDidIdle(visible, zoom: zoom)
    }
}
