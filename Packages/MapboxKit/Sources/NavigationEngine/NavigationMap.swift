import Combine
import DesignSystem
import MapEngine
import MapboxMaps
import MapboxNavigationCore
import OnsarjCore
import OnsarjDomain
import SwiftUI
import UIKit

/// Navigasyon haritası: oturumun rotasını, konum göstergesini ve takip kamerasını SDK'nın navigasyon haritasıyla
/// çizer. Dışarıya Mapbox tipi açılmaz (CLAUDE.md 5.3 kural 3). Mapbox kaynak gösterimi haritada kalır (7).
///
/// Oturum henüz kurulmadıysa (rota hesaplanmadan önce) boş görünüm durur; kurulunca harita eklenir. Harita
/// sürücünün konumunda (yoksa navigasyonun başlangıcında) açılır; takip kamerası dünya görünümünden değil oradan
/// devreye girer.
///
/// Kamera kararlarını `NavigationCameraControl` verir. Haritaya her dokunuş (dokunma, kaydırma, yakınlaştırma)
/// `onInteraction` ile bildirilir; ekran harita düğmelerini bununla gösterir.
///
/// Harita temayı izler: açık temada Mapbox Standard'ın gündüz, koyu temada gece ışığı (`lightPreset`); ana sayfa
/// haritasıyla aynı (`MapEngine/MapStyle.standard`). Stil adresi değişmez, tema geçişi haritayı yeniden yüklemez.
///
/// `onPlaceTapped` verilirse haritadaki yer simgelerine (hastane, müze, AVM…) dokunuş, yerin adı ve simgenin
/// koordinatıyla `RoutePoint` olarak bildirilir; adı olmayan simge yok sayılır.
///
/// `places` yer araması sonuçlarıdır: pin ve ad etiketiyle stil katmanında çizilir (`MapPlaceLayer`, ana sayfa
/// haritasıyla ortak); pine
/// dokunuş yerin kimliğiyle `onSearchPlaceTapped`'e bildirilir.
///
/// Rotanın geçilmemiş durakları SDK'nın beyaz daireleri yerine `NavigationStopLayer` ile çizilir: kullanıcının ara
/// durakları numaralı, planın şarj durakları yeşil şimşekli. Numaralı işarete dokunuş durağın
/// `NavigationRequest.stops` sırasıyla `onRouteStopTapped`'e bildirilir; verilmezse (araç ekranı) işaretler dokunulmaz.
///
/// `ornaments: .mapOnly` araç ekranı içindir: Apple'ın kuralı gereği pencerede yalnızca harita çizilir; pusula ve
/// ölçek çubuğu gizlenir, Mapbox logosu ve kaynak gösterimi kalır (CLAUDE.md 7).
///
/// `followingLift` takip kamerasında aracın, kapalı alanın alt kenarından ne kadar yukarıda duracağıdır; görünür
/// alanın (güvenli alan ve kapalı alan dışı) yüksekliğine oranla. Araç ekranında alt kenarda kapatan bir sayfa yoktur
/// ve SDK oku alanın alt kenarına koyar; ok taşmasın diye görünür alanın alt üçte birine alınır. Süsler (logo, kaynak
/// gösterimi) bundan etkilenmez. Telefonda 0'dır: alt sayfa zaten payı verir.
public struct NavigationMap: UIViewRepresentable {
    /// Haritanın süsleri: telefonda pusula dahil hepsi, araç ekranında yalnızca kaynak gösterimi.
    public enum Ornaments: Sendable {
        case standard
        case mapOnly
    }

    private let session: NavigationSession
    private let camera: NavigationCameraControl
    private let onInteraction: () -> Void
    private let onPlaceTapped: ((RoutePoint) -> Void)?
    private let places: [MapPlace]
    private let onSearchPlaceTapped: ((String) -> Void)?
    private let onRouteStopTapped: ((Int) -> Void)?
    /// Haritanın üstünü ve altını kapatan alan, ekranın kenarından ölçülür; kamera konumu ve haritanın süsleri
    /// (pusula, Mapbox logosu ve kaynak gösterimi, CLAUDE.md 7) bunların arasında kalır.
    private let obscuredInsets: SwiftUI.EdgeInsets
    private let ornaments: Ornaments
    private let followingLift: CGFloat

    public init(
        session: NavigationSession,
        camera: NavigationCameraControl,
        obscuredInsets: SwiftUI.EdgeInsets = EdgeInsets(),
        ornaments: Ornaments = .standard,
        followingLift: CGFloat = 0,
        places: [MapPlace] = [],
        onInteraction: @escaping () -> Void = {},
        onPlaceTapped: ((RoutePoint) -> Void)? = nil,
        onSearchPlaceTapped: ((String) -> Void)? = nil,
        onRouteStopTapped: ((Int) -> Void)? = nil
    ) {
        self.onRouteStopTapped = onRouteStopTapped
        self.onPlaceTapped = onPlaceTapped
        self.places = places
        self.onSearchPlaceTapped = onSearchPlaceTapped
        self.session = session
        self.camera = camera
        self.obscuredInsets = obscuredInsets
        self.ornaments = ornaments
        self.followingLift = followingLift
        self.onInteraction = onInteraction
    }

    /// UI testlerinin haritayı bulduğu kimlik.
    public static let accessibilityIdentifier = "onsarj.navigationMap"

    public func makeUIView(context: Context) -> NavigationMapContainer {
        let container = NavigationMapContainer()
        container.ornaments = ornaments
        container.accessibilityIdentifier = Self.accessibilityIdentifier
        return container
    }

    public func updateUIView(_ container: NavigationMapContainer, context: Context) {
        container.onInteraction = onInteraction
        container.onPlaceTapped = onPlaceTapped
        container.onSearchPlaceTapped = onSearchPlaceTapped
        container.onRouteStopTapped = onRouteStopTapped
        if container.camera !== camera {
            container.camera = camera
            camera.target = container
        }
        container.isDark = context.environment.colorScheme == .dark
        if let core = session.core { container.attach(core, initialCenter: session.initialMapCenter) }
        container.showPlaces(places)
        container.showStops(session.stopMarkers)
        container.viewportPadding = UIEdgeInsets(
            top: obscuredInsets.top, left: obscuredInsets.leading, bottom: obscuredInsets.bottom,
            right: obscuredInsets.trailing)
        container.followingLift = followingLift
    }
}

/// `NavigationMap`'in barındırdığı görünüm; SDK haritasını bir kez kurar, oturumun rotasını izler ve
/// `NavigationCameraControl`'ün komutlarını uygular.
public final class NavigationMapContainer: UIView {
    /// Serbest gezinmede "+" / "−" yakınlık geçişinin süresi.
    static let zoomAnimationDuration: TimeInterval = 0.3
    /// Bir noktaya odaklanırken yakınlık (durağın çevresindeki sokaklar görünür) ve geçişin süresi.
    static let focusZoom: CGFloat = 15
    static let focusAnimationDuration: TimeInterval = 0.6
    /// Noktalar ekrana sığdırılırken kapalı alanın dışında bırakılan pay (pt). Ad etiketi pinin sağında durduğu için
    /// sağ pay en geniş etiketi sığdırır; kenardaki pinin adı kesilmez.
    static let fitMargin = UIEdgeInsets(
        top: Spacing.xxl, left: Spacing.xxl, bottom: Spacing.xxl,
        right: MapPlaceLayer.labelMaximumWidth + Spacing.xl)
    /// Haritanın açılış yakınlığı: takip kamerasının yakınlığına yakın; geçiş kısa ve karolar baştan bu düzeyde.
    private static let initialZoom: CGFloat = 15

    private(set) var mapView: NavigationMapView?
    private var subscriptions = Set<AnyCancellable>()
    weak var camera: NavigationCameraControl?
    var onInteraction: () -> Void = {}
    var onPlaceTapped: ((RoutePoint) -> Void)?
    var onSearchPlaceTapped: ((String) -> Void)?
    var onRouteStopTapped: ((Int) -> Void)?
    private var placeTap: AnyCancelable?
    /// Yer araması sonuçlarının katmanı; harita kurulunca eklenir.
    private var placeLayer: MapPlaceLayer?
    /// Harita kurulmadan verilen yerler; kurulunca katmana geçer.
    private var pendingPlaces: [MapPlace] = []
    /// Rotanın durak katmanı; harita kurulunca eklenir.
    private var stopLayer: NavigationStopLayer?
    /// Harita kurulmadan verilen durak işaretleri; kurulunca katmana geçer.
    private var pendingStops: [NavigationStopMarker] = []
    private var styleLoads: AnyCancelable?
    /// Standard stili kök stil olarak yüklendiğinde yapılandırmasının içe aktarım kimliği.
    private static let basemapImport = "basemap"
    private let log = Log(.navigation)
    var ornaments: NavigationMap.Ornaments = .standard
    /// Süren harita hareketleri ve bu dokunuş dizisinde görülen türler (`gestureChanged`).
    private var activeGestures = Set<ObjectIdentifier>()
    private var sequenceHadZoom = false
    private var sequenceHadBrowse = false

    /// Koyu tema; haritanın ışığı buna göre değişir (`applyLightPreset`).
    var isDark = false {
        didSet {
            guard isDark != oldValue else { return }
            applyLightPreset()
        }
    }

    /// Kapalı alan, ekranın kenarından ölçülür (haritanın kendi kamerası da böyle ölçer).
    var viewportPadding: UIEdgeInsets = .zero {
        didSet {
            guard viewportPadding != oldValue else { return }
            applyPadding()
        }
    }

    /// Kapalı alanın güvenli alanın dışında kalan kısmı. SDK'nın takip kamerası (`NavigationMapView.viewportPadding`)
    /// ve harita süsleri boşluğu güvenli alana ekleyerek ölçer; ekran kenarından verilen değer olduğu gibi geçilirse
    /// durum çubuğu ve ana ekran çizgisi iki kez sayılır.
    private var paddingInsideSafeArea: UIEdgeInsets {
        UIEdgeInsets(
            top: max(viewportPadding.top - safeAreaInsets.top, 0),
            left: max(viewportPadding.left - safeAreaInsets.left, 0),
            bottom: max(viewportPadding.bottom - safeAreaInsets.bottom, 0),
            right: max(viewportPadding.right - safeAreaInsets.right, 0))
    }

    /// Takip kamerasında aracın kapalı alanın alt kenarından yüksekliği, görünür alana oranla
    /// (`NavigationMap.followingLift`).
    var followingLift: CGFloat = 0 {
        didSet {
            guard followingLift != oldValue else { return }
            applyPadding()
        }
    }

    /// SDK kamerasının dolgusu: güvenli alanın içindeki kapalı alan ve alttaki yükseklik. `visibleHeight` güvenli
    /// alan ve kapalı alan dışında kalan yüksekliktir; yükseklik onun `lift` oranıdır. Süsler yüksekliği almaz.
    static func cameraPadding(
        insideSafeArea padding: UIEdgeInsets, lift: CGFloat, visibleHeight: CGFloat
    ) -> UIEdgeInsets {
        var camera = padding
        camera.bottom += max(visibleHeight, 0) * min(max(lift, 0), 1)
        return camera
    }

    override public func layoutSubviews() {
        super.layoutSubviews()
        if followingLift > 0 { applyPadding() }
    }

    private func applyPadding() {
        guard let mapView else { return }
        let padding = paddingInsideSafeArea
        let visibleHeight =
            bounds.height - safeAreaInsets.top - safeAreaInsets.bottom - padding.top - padding.bottom
        let camera = Self.cameraPadding(insideSafeArea: padding, lift: followingLift, visibleHeight: visibleHeight)
        if mapView.viewportPadding != camera {
            mapView.viewportPadding = camera
        }
        placeOrnaments(padding)
    }

    /// Pusula üst şeridin, logo ve kaynak gösterimi alt şeridin hemen dışına alınır; yatay boşluklar SDK'nınkidir.
    private func placeOrnaments(_ padding: UIEdgeInsets) {
        guard let map = mapView?.mapView else { return }
        var options = map.ornaments.options
        options.compass.margins.y = padding.top
        options.logo.margins.y = padding.bottom
        options.attributionButton.margins.y = padding.bottom
        if ornaments == .mapOnly {
            options.compass.visibility = .hidden
            options.scaleBar.visibility = .hidden
        }
        guard options != map.ornaments.options else { return }
        map.ornaments.options = options
    }

    override public func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        applyPadding()
    }

    /// Standard stilinin ışığını temaya uydurur. Stil yeniden kurulmaz (`mapStyle` atamak SDK'nın navigasyon
    /// katmanlarını ve takip kamerasını bozuyordu); yalnızca Standard'ın yapılandırması (`basemap` içe aktarımı)
    /// değişir. Stil henüz yüklenmediyse yüklenince uygulanır (`observeStyleLoads`).
    private func applyLightPreset() {
        guard let map = mapView?.mapView.mapboxMap, map.isStyleLoaded else { return }
        let preset = isDark ? StandardLightPreset.night : .day
        do {
            try map.setStyleImportConfigProperty(for: Self.basemapImport, config: "lightPreset", value: preset.rawValue)
        } catch {
            log.notice("Harita ışığı değiştirilemedi: \(error)")
        }
    }

    /// Her stil yüklemesinde ışık temaya göre yeniden uygulanır.
    private func observeStyleLoads(on map: MapboxMap) {
        styleLoads = AnyCancelable(map.onStyleLoaded.observe { [weak self] _ in self?.applyLightPreset() })
    }

    /// SDK haritasını bir kez kurar. `initialCenter` verilirse kamera oraya hemen yerleşir; verilmezse SDK'nın
    /// varsayılan kamerası (dünya görünümü) kalır ve takip kamerası ilk konumla oradan iner.
    func attach(_ core: MapboxNavigation, initialCenter: GeoCoordinate?) {
        guard mapView == nil else { return }
        let navigation = core.navigation()
        let mapView = NavigationMapView(
            location: navigation.locationMatching.map(\.enhancedLocation).eraseToAnyPublisher(),
            routeProgress: navigation.routeProgress.map { $0?.routeProgress }.eraseToAnyPublisher(),
            routeRefreshing: navigation.routeRefreshing)
        mapView.showsAlternatives = false
        mapView.showsIntermediateWaypoints = false
        if let initialCenter {
            mapView.mapView.mapboxMap.setCamera(
                to: CameraOptions(
                    center: initialCenter.clCoordinate, padding: viewportPadding, zoom: Self.initialZoom))
        }
        mapView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(mapView)
        NSLayoutConstraint.activate([
            mapView.leadingAnchor.constraint(equalTo: leadingAnchor),
            mapView.trailingAnchor.constraint(equalTo: trailingAnchor),
            mapView.topAnchor.constraint(equalTo: topAnchor),
            mapView.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        self.mapView = mapView
        observeStyleLoads(on: mapView.mapView.mapboxMap)
        applyLightPreset()
        applyPadding()
        observeGestures(on: mapView.mapView)
        observeRoutes(of: core, on: mapView)
        observePlaceTaps(on: mapView.mapView.mapboxMap)
        addStopLayer(to: mapView.mapView)
        addPlaceLayer(to: mapView.mapView)
    }

    /// Rotanın durak katmanı; yer araması pinlerinden önce eklenir ve onların altında kalır.
    private func addStopLayer(to map: MapboxMaps.MapView) {
        let layer = NavigationStopLayer(mapView: map, displayScale: traitCollection.displayScale)
        layer.onStopTapped = { [weak self] index in self?.onRouteStopTapped?(index) }
        layer.update(pendingStops)
        stopLayer = layer
    }

    /// Geçilmemiş durakların işaretlerini haritada gösterir; boş liste işaretleri kaldırır.
    func showStops(_ markers: [NavigationStopMarker]) {
        pendingStops = markers
        stopLayer?.update(markers)
    }

    /// Yer araması sonuçlarının katmanı; harita kurulmadan verilen yerler hemen gösterilir.
    private func addPlaceLayer(to map: MapboxMaps.MapView) {
        let layer = MapPlaceLayer(mapView: map, displayScale: traitCollection.displayScale)
        layer.onPlaceTapped = { [weak self] id in self?.onSearchPlaceTapped?(id) }
        layer.update(pendingPlaces)
        placeLayer = layer
    }

    /// Yer araması sonuçlarını haritada gösterir; boş liste pinleri kaldırır.
    func showPlaces(_ places: [MapPlace]) {
        pendingPlaces = places
        placeLayer?.update(places)
    }

    /// Yer simgesine dokunuş; ekran dinlemiyorsa ya da simgenin adı yoksa dokunuş haritaya geçer.
    private func observePlaceTaps(on map: MapboxMap) {
        placeTap = AnyCancelable(
            map.addInteraction(
                TapInteraction(.standardPoi) { [weak self] poi, _ in
                    guard let onPlaceTapped = self?.onPlaceTapped,
                        let name = poi.name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty
                    else { return false }
                    let coordinate = GeoCoordinate(
                        latitude: poi.coordinate.latitude, longitude: poi.coordinate.longitude)
                    onPlaceTapped(RoutePoint(kind: .place(name: name, subtitle: nil, coordinate: coordinate)))
                    return true
                }
            ))
    }

    /// Oturumun rotası değişince haritada gösterilir (yoksa kaldırılır) ve kamera takibe döner.
    private func observeRoutes(of core: MapboxNavigation, on mapView: NavigationMapView) {
        core.tripSession().navigationRoutes
            .sink { [weak self, weak mapView] routes in
                MainActor.assumeIsolated {
                    if let routes {
                        mapView?.show(routes, routeAnnotationKinds: [])
                    } else {
                        mapView?.removeRoutes()
                    }
                    self?.camera?.routeDidChange()
                }
            }
            .store(in: &subscriptions)
    }
}

// MARK: - Hareketler

extension NavigationMapContainer: UIGestureRecognizerDelegate {
    /// SDK her harita hareketinde kamerayı takipten çıkarır. Burada hareketler ikiye ayrılır: kaydırma ve döndürme
    /// serbest gezinmedir. Yakınlaştırma hareketleri (iki parmak, çift dokunuş, dokun-sürükle) ve iki parmakla eğme
    /// bitince takipteyse takip seçilen yakınlıkla sürer; eğim takipte navigasyonun açısına döner. Eğme bu gruptadır,
    /// çünkü yatay tutulan iki parmakla yakınlaştırma eğme hareketini de başlatır. İki parmakla yakınlaştırmanın
    /// kaydırma sayılmaması için yakınlaştırma sırasında kaydırma kapatılır (tek parmakla kaydırma açık kalır).
    /// Döndürme yalnızca serbest gezinmede açıktır: takipte yön zaten gidiş yönüdür ve iki parmak hafifçe dönünce
    /// yakınlaştırma yerine döndürme başlıyordu.
    private func observeGestures(on map: MapboxMaps.MapView) {
        guard let gestures = map.gestures else { return }
        var options = gestures.options
        options.pinchPanEnabled = false
        options.rotateEnabled = false
        gestures.options = options

        for recognizer in [
            gestures.panGestureRecognizer, gestures.rotateGestureRecognizer,
        ] {
            recognizer.addTarget(self, action: #selector(browseGestureChanged(_:)))
        }
        for recognizer in [
            gestures.pinchGestureRecognizer, gestures.quickZoomGestureRecognizer,
            gestures.doubleTapToZoomInGestureRecognizer, gestures.doubleTouchToZoomOutGestureRecognizer,
            gestures.pitchGestureRecognizer,
        ] {
            recognizer.addTarget(self, action: #selector(zoomGestureChanged(_:)))
        }
        let tap = UITapGestureRecognizer(target: self, action: #selector(mapTapped))
        tap.cancelsTouchesInView = false
        tap.delegate = self
        map.addGestureRecognizer(tap)
    }

    @objc private func browseGestureChanged(_ recognizer: UIGestureRecognizer) {
        gestureChanged(recognizer, isZoom: false)
    }

    @objc private func zoomGestureChanged(_ recognizer: UIGestureRecognizer) {
        gestureChanged(recognizer, isZoom: true)
    }

    /// Karar, dokunuş dizisindeki tüm hareketler bitince verilir: dizide yakınlaştırma varsa yakınlaştırmadır (iki
    /// parmaktan biri önce değince tek parmakla kaydırma da başlar), yoksa serbest gezinmedir. Takibe dönüş SDK'nın
    /// aynı harekette kamerayı boşa almasının ardından yapılır (hedeflerin çağrılma sırası UIKit'te garanti değildir).
    private func gestureChanged(_ recognizer: UIGestureRecognizer, isZoom: Bool) {
        let id = ObjectIdentifier(recognizer)
        switch recognizer.state {
        case .began:
            activeGestures.insert(id)
        case .ended, .cancelled, .failed:
            activeGestures.remove(id)
        default:
            return
        }
        if recognizer.state != .failed {
            if isZoom { sequenceHadZoom = true } else { sequenceHadBrowse = true }
            onInteraction()
        }
        guard activeGestures.isEmpty, sequenceHadZoom || sequenceHadBrowse else { return }
        let wasZoom = sequenceHadZoom
        sequenceHadZoom = false
        sequenceHadBrowse = false
        Task { @MainActor [weak self] in
            guard let self, let camera else { return }
            if wasZoom {
                camera.userDidZoom()
            } else {
                camera.userDidBrowse()
                setRotationEnabled(true)
            }
        }
    }

    @objc private func mapTapped() {
        onInteraction()
    }

    public func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }
}
