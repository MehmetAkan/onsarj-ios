import Combine
import CoreLocation
import DesignSystem
import MapboxMaps
import OnsarjDomain
import SwiftUI

/// Mapbox haritasının SwiftUI sarmalayıcısı.
///
/// Dışarıya Mapbox tipi açılmaz (CLAUDE.md 5.3 kural 3): görünüm, içinde Mapbox haritasını
/// barındıran sade bir `UIView` döndürür; stil, kamera ve konum `MapEngine`'in kendi
/// tipleriyle verilir.
///
/// - **Stil:** Ortamın renk temasına göre seçilir ve tema değişince kendiliğinden değişir.
/// - **Konum göstergesi:** `userLocation` verildikçe çizilir; `nil` iken gizlenir. Harita kendi
///   konum yöneticisini çalıştırmaz ve konum izni istemez; izin akışı uygulamanın işidir.
/// - **Kaynak gösterimi:** Mapbox logosu ve bilgi butonu kaldırılmaz (CLAUDE.md bölüm 7). Logo Mapbox'ın
///   varsayılan yerindedir (sol alt). `controlsLayout` verilirse bilgi butonu, pusula ve ölçek çubuğu ekranın
///   butonlarına göre dizilir (`MapControlsLayout`); verilmezse Mapbox'ın varsayılan yerlerindedir.
/// - **İstasyonlar:** `stations` (`MapStations`) stil katmanı olarak, kümelenerek çizilir (CLAUDE.md 5.4).
///   Seçim dışarıdan verilir; seçim değişince harita seçili pini, `obscuredBottom` ile kapanan alt şeridin
///   üstünde kalan alanın ortasına yumuşakça getirir.
/// - **Yerler:** `stations.onPlaceTapped` verilirse Mapbox'ın yer simgelerine dokunuş bildirilir (`PlaceTapLayer`);
///   istasyon pinleri önceliklidir.
/// - **Yer araması:** `places` (`MapPlaces`) pin ve ad etiketiyle stil katmanında, istasyonların üstünde çizilir
///   (`MapPlaceLayer`); `MapCamera.show(_:)` sonuçları kapanan alt şeridin üstüne sığdırır.
/// - **Rota:** `route` (`MapRoutePreview`) verilirse çizgi, nokta işaretleri ve etiket stil katmanı olarak çizilir
///   (`RouteLayer`); çizgi değişince kamera rotanın tamamını kapanan alt şeridin üstüne sığdırır. Plan sonucu
///   (`MapRoutePlan`) alternatif çizgileri, şarj durakları ve balonlarla çizilir (`RoutePlanLayer`).
public struct MapView: UIViewRepresentable {
    private let style: MapStyle
    private let camera: MapCamera
    private let userLocation: CLLocation?
    private let controlsLayout: MapControlsLayout?
    private let stations: MapStations
    private let route: MapRoutePreview?
    private let places: MapPlaces
    private let ornaments: MapOrnaments

    /// - Parameters:
    ///   - style: Haritanın stili.
    ///   - camera: Başlangıç konumu ve kamera istekleri.
    ///   - userLocation: Kullanıcının son konumu; bilinmiyorsa veya izin yoksa `nil`.
    ///   - controlsLayout: Ekranın üst buton sırası; Mapbox öğeleri ona göre dizilir.
    ///   - stations: Haritadaki istasyonlar, seçim ve dokunma bildirimleri.
    ///   - route: Önizlenen rota; `nil` ise rota çizilmez.
    ///   - places: Yer türü aramasının sonuçları; boşsa pin çizilmez.
    ///   - ornaments: Mapbox öğelerinin düzeni (`MapOrnaments`).
    public init(
        style: MapStyle = .standard,
        camera: MapCamera,
        userLocation: CLLocation?,
        controlsLayout: MapControlsLayout? = nil,
        stations: MapStations = MapStations(),
        route: MapRoutePreview? = nil,
        places: MapPlaces = MapPlaces(),
        ornaments: MapOrnaments = .standard
    ) {
        self.style = style
        self.camera = camera
        self.userLocation = userLocation
        self.controlsLayout = controlsLayout
        self.stations = stations
        self.route = route
        self.places = places
        self.ornaments = ornaments
    }

    /// Haritanın erişilebilirlik kimliği; UI testleri haritaya yakınlaştırma ve kaydırma hareketlerini bununla
    /// yapar.
    public static let accessibilityIdentifier = "onsarj.map"

    public func makeCoordinator() -> Coordinator {
        Coordinator(camera: camera)
    }

    public func makeUIView(context: Context) -> UIView {
        let options = MapInitOptions(
            mapStyle: style.mapboxStyle(for: context.environment.colorScheme),
            locationDataModel: LocationDataModel(location: context.coordinator.locations.eraseToAnyPublisher())
        )
        let mapView = MapboxMaps.MapView(frame: .zero, mapInitOptions: options)
        mapView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        mapView.accessibilityIdentifier = Self.accessibilityIdentifier

        let container = LayoutReportingView()
        container.addSubview(mapView)
        let coordinator = context.coordinator
        let ornaments = ornaments
        container.onLayout = {
            coordinator.applyInitialCameraIfNeeded()
            coordinator.apply(coordinator.appliedControlsLayout)
            if ornaments == .mapOnly { coordinator.applyMapOnlyOrnaments() }
        }
        coordinator.attach(to: mapView, displayScale: context.environment.displayScale)
        coordinator.apply(controlsLayout)
        coordinator.apply(stations)
        coordinator.apply(route, colorScheme: context.environment.colorScheme)
        coordinator.apply(places)
        return container
    }

    public func updateUIView(_ container: UIView, context: Context) {
        context.coordinator.apply(style.mapboxStyle(for: context.environment.colorScheme))
        context.coordinator.show(userLocation)
        context.coordinator.apply(controlsLayout)
        context.coordinator.apply(stations)
        context.coordinator.apply(route, colorScheme: context.environment.colorScheme)
        context.coordinator.apply(places)
    }

    /// `MapView` ile harita arasındaki köprü. Dışarıdan kullanılmaz.
    @MainActor
    public final class Coordinator {
        /// Konum göstergesini besleyen akış. Mapbox ana iş parçacığında teslim bekler;
        /// değerler yalnızca `@MainActor` üzerinden gönderilir.
        let locations = CurrentValueSubject<[Location], Never>([])

        private let camera: MapCamera
        private(set) weak var mapView: MapboxMaps.MapView?
        /// İstasyon katmanı ve son verilen istasyon içeriği (`MapView+Stations`).
        var stationLayer: StationLayer?
        /// Yer simgelerine dokunma (`MapView+Stations`).
        var placeTapLayer: PlaceTapLayer?
        var stations = MapStations()
        var lastIdleBox: GeoBoundingBox?
        var lastFollowingReport: Date?
        var cancelables: [AnyCancelable] = []
        /// Rota katmanı ve son verilen rota (`MapView+Route`).
        var routeLayer: RouteLayer?
        var routeAlternativesLayer: RouteAlternativesLayer?
        var routePlanLayer: RoutePlanLayer?
        var stopEditLayer: StopEditLayer?
        var route: MapRoutePreview?
        /// Yer araması katmanı ve son verilen yerler (`MapView+Places`).
        var placeLayer: MapPlaceLayer?
        var places = MapPlaces()
        private var appliedStyle: MapboxMaps.MapStyle?
        private(set) var appliedControlsLayout: MapControlsLayout?
        /// Mapbox'ın alt uzaklıkları güvenli alan kılavuzunun alt kenarından ölçülür; kenar değişince (ör. harita
        /// pencereye girince) öğeler yeniden dizilir.
        private var appliedSafeAreaBottomY: CGFloat?

        /// İlk kamera, harita boyutu belli olunca bir kez uygulanır. Bölgeyi ekrana sığdırmak
        /// için boyut gerekir; o ana kadar gelen kamera istekleri bekler.
        private var isInitialCameraApplied = false
        /// Kullanıcı izlenirken kullanılan yakınlaştırma; düğmelerle değişir.
        var followZoom = MapCamera.followZoom

        init(camera: MapCamera) {
            self.camera = camera
        }

        func attach(to mapView: MapboxMaps.MapView, displayScale: CGFloat) {
            self.mapView = mapView
            appliedStyle = mapView.mapboxMap.mapStyle
            mapView.viewport.addStatusObserver(self)
            camera.driver = self
            attachStations(to: mapView, displayScale: displayScale)
            attachRoute(to: mapView, displayScale: displayScale)
            attachPlaces(to: mapView, displayScale: displayScale)
        }

        /// Kullanıcı izlenecekse kamera doğrudan konuma gider; bölgeye uğrayıp atlamaz.
        func applyInitialCameraIfNeeded() {
            guard !isInitialCameraApplied, let mapView, mapView.bounds.width > 0, mapView.bounds.height > 0 else {
                return
            }
            isInitialCameraApplied = true
            if camera.isFollowingUser {
                followUser()
            } else if let region = camera.initialRegion {
                show(region, in: mapView)
            }
        }

        /// Bölgeyi kuzey yukarı, düz bakışla ekrana sığdırır. Hesap yapılamazsa harita
        /// Mapbox'ın varsayılan görünümünde (dünya) kalır.
        private func show(_ region: MapCamera.Region, in mapView: MapboxMaps.MapView) {
            // Mapbox sığdırma hesabını haritanın kendi boyutuyla yapar; boyut haritanın kendi
            // yerleşiminde güncellenir.
            mapView.layoutIfNeeded()
            let corners = [
                CLLocationCoordinate2D(latitude: region.south, longitude: region.west),
                CLLocationCoordinate2D(latitude: region.north, longitude: region.east),
            ]
            let inset = UIEdgeInsets(top: Spacing.xl, left: Spacing.xl, bottom: Spacing.xl, right: Spacing.xl)
            let fitted = try? mapView.mapboxMap.camera(
                for: corners,
                camera: CameraOptions(bearing: 0, pitch: 0),
                coordinatesPadding: inset,
                maxZoom: nil,
                offset: nil
            )
            if let fitted {
                mapView.mapboxMap.setCamera(to: fitted)
            }
        }

        /// Stil yalnızca değiştiğinde haritaya verilir; her görünüm güncellemesinde değil.
        func apply(_ style: MapboxMaps.MapStyle) {
            guard style != appliedStyle else { return }
            appliedStyle = style
            mapView?.mapboxMap.mapStyle = style
        }

        /// Bilgi butonu, pusula ve ölçek çubuğunu ekranın butonlarına göre dizer (`MapControlsLayout`); logo
        /// Mapbox'ın varsayılan yerinde kalır. Yalnızca yerleşim veya alt güvenli alan payı değiştiğinde.
        func apply(_ layout: MapControlsLayout?) {
            guard let mapView, let layout else { return }
            // Kılavuzun alt kenarı pencere koordinatına çevrilir; SwiftUI'nin bildirdiği harita çerçevesi güvenli
            // alanı yok sayan haritanın gerçek kenarını vermez.
            let guideBottom = CGPoint(x: 0, y: mapView.safeAreaLayoutGuide.layoutFrame.maxY)
            let safeAreaBottomY = mapView.convert(guideBottom, to: nil).y
            guard layout != appliedControlsLayout || safeAreaBottomY != appliedSafeAreaBottomY else { return }
            appliedControlsLayout = layout
            appliedSafeAreaBottomY = safeAreaBottomY
            let margins = layout.ornamentMargins(safeAreaBottomY: safeAreaBottomY)
            var options = mapView.ornaments.options
            if let attribution = margins.attributionButton {
                options.attributionButton.position = .bottomLeading
                options.attributionButton.margins = attribution
            }
            options.scaleBar.position = .topLeading
            options.scaleBar.margins = margins.scaleBar
            options.compass.position = .topTrailing
            options.compass.margins = margins.compass
            mapView.ornaments.options = options
        }

        /// `MapOrnaments.mapOnly`: ölçek çubuğu ve pusula gizli; bilgi butonu logonun hemen sağında, logoyla aynı
        /// orta hizada. Logonun genişliği yerleşimden sonra belli olur; her yerleşimde yeniden hesaplanır.
        func applyMapOnlyOrnaments() {
            guard let mapView else { return }
            var options = mapView.ornaments.options
            options.scaleBar.visibility = .hidden
            options.compass.visibility = .hidden
            let logo = mapView.ornaments.logoView.bounds.size
            let button = mapView.ornaments.attributionButton.bounds.size
            options.attributionButton.position = .bottomLeading
            options.attributionButton.margins = CGPoint(
                x: options.logo.margins.x + logo.width,
                y: max(0, options.logo.margins.y - (button.height - logo.height) / 2)
            )
            guard options != mapView.ornaments.options else { return }
            mapView.ornaments.options = options
        }

        func show(_ location: CLLocation?) {
            guard let mapView else { return }
            guard let location else {
                mapView.location.options.puckType = nil
                return
            }
            if mapView.location.options.puckType == nil {
                mapView.location.options.puckType = .puck2D(.makeDefault(showBearing: true))
                mapView.location.options.puckBearing = .course
                mapView.location.options.puckBearingEnabled = true
            }
            locations.send([Location(location)])
        }
    }
}

extension MapView.Coordinator: MapCameraDriver {
    func followUser() {
        followUser(animated: true)
    }

    /// `animated` değilse (iki parmak hareketi sürerken) geçiş beklemeden uygulanır.
    private func followUser(animated: Bool) {
        guard isInitialCameraApplied, let viewport = mapView?.viewport else { return }
        // Ana harita kuzey yukarı ve düz bakar; yön ve eğim navigasyon ekranının işidir.
        let state = viewport.makeFollowPuckViewportState(
            options: FollowPuckViewportStateOptions(zoom: followZoom, bearing: nil, pitch: 0)
        )
        if animated {
            viewport.transition(to: state)
        } else {
            viewport.transition(to: state, transition: viewport.makeImmediateViewportTransition())
        }
    }

    func zoom(by delta: Double, animated: Bool) {
        guard let map = mapView?.mapboxMap else { return }
        // İzleme kipinde yakınlık viewport durumunun parçasıdır; kamera elle değiştirilirse durum geri çeker.
        if camera.isFollowingUser {
            followZoom = min(max(followZoom + delta, Self.minimumZoom), Self.maximumZoom)
            followUser(animated: animated)
            return
        }
        move(to: CameraOptions(zoom: map.cameraState.zoom + delta), animated: animated)
    }

    func pan(by offset: MapCamera.PanOffset, animated: Bool) {
        guard let mapView else { return }
        let size = mapView.bounds.size
        let (dx, dy): (Double, Double) =
            switch offset {
            case .fraction(let x, let y): (x * size.width, y * size.height)
            case .points(let x, let y): (x, y)
            }
        // İzleme kipindeki viewport kamerayı geri çekmesin diye önce boşa alınır.
        mapView.viewport.idle()
        let center = CGPoint(x: size.width / 2 - dx, y: size.height / 2 - dy)
        let coordinate = mapView.mapboxMap.coordinate(for: center)
        move(to: CameraOptions(center: coordinate), animated: animated)
    }

    private func move(to options: CameraOptions, animated: Bool) {
        guard let mapView else { return }
        if animated {
            mapView.camera.ease(to: options, duration: Self.cameraStepDuration)
        } else {
            mapView.mapboxMap.setCamera(to: options)
        }
    }

    /// Düğmeyle verilebilecek yakınlaştırma sınırları.
    private static let minimumZoom: Double = 3
    private static let maximumZoom: Double = 20

    /// Düğmeyle verilen kamera adımlarının süresi (saniye).
    private static let cameraStepDuration: TimeInterval = 0.25
}

extension MapView.Coordinator: @preconcurrency ViewportStatusObserver {
    /// Kullanıcı haritayı elle hareket ettirince viewport boşa düşer; kamera izlemeyi bırakır.
    public func viewportStatusDidChange(
        from fromStatus: ViewportStatus,
        to toStatus: ViewportStatus,
        reason: ViewportStatusChangeReason
    ) {
        if case .idle = toStatus {
            camera.isFollowingUser = false
        }
    }
}

/// Yerleşimi tamamlandığında haber veren kap görünüm.
private final class LayoutReportingView: UIView {
    var onLayout: (() -> Void)?

    override func layoutSubviews() {
        super.layoutSubviews()
        onLayout?()
    }
}

extension Location {
    fileprivate convenience init(_ location: CLLocation) {
        self.init(
            coordinate: location.coordinate,
            timestamp: location.timestamp,
            altitude: location.altitude,
            horizontalAccuracy: location.horizontalAccuracy,
            verticalAccuracy: location.verticalAccuracy,
            speed: location.speed >= 0 ? location.speed : nil,
            bearing: location.course >= 0 ? location.course : nil
        )
    }
}
