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
/// - **Kaynak gösterimi:** Mapbox logosu ve bilgi butonu görünür kalır (CLAUDE.md bölüm 7).
///   `controlsLayout` verilirse bilgi butonu, pusula ve ölçek çubuğu ekranın üst buton
///   sırasına göre dizilir (`MapControlsLayout`); verilmezse Mapbox'ın varsayılan yerlerindedir.
/// - **İstasyonlar:** `stations` (`MapStations`) stil katmanı olarak, kümelenerek çizilir (CLAUDE.md 5.4).
///   Seçim dışarıdan verilir; seçim değişince harita seçili pini, `obscuredBottom` ile kapanan alt şeridin
///   üstünde kalan alanın ortasına yumuşakça getirir.
/// - **Rota:** `route` (`MapRoutePreview`) verilirse çizgi, nokta işaretleri ve etiket stil katmanı olarak çizilir
///   (`RouteLayer`); çizgi değişince kamera rotanın tamamını kapanan alt şeridin üstüne sığdırır.
public struct MapView: UIViewRepresentable {
    private let style: MapStyle
    private let camera: MapCamera
    private let userLocation: CLLocation?
    private let controlsLayout: MapControlsLayout?
    private let stations: MapStations
    private let route: MapRoutePreview?

    /// - Parameters:
    ///   - style: Haritanın stili.
    ///   - camera: Başlangıç konumu ve kamera istekleri.
    ///   - userLocation: Kullanıcının son konumu; bilinmiyorsa veya izin yoksa `nil`.
    ///   - controlsLayout: Ekranın üst buton sırası; Mapbox öğeleri ona göre dizilir.
    ///   - stations: Haritadaki istasyonlar, seçim ve dokunma bildirimleri.
    ///   - route: Önizlenen rota; `nil` ise rota çizilmez.
    public init(
        style: MapStyle = .standard,
        camera: MapCamera,
        userLocation: CLLocation?,
        controlsLayout: MapControlsLayout? = nil,
        stations: MapStations = MapStations(),
        route: MapRoutePreview? = nil
    ) {
        self.style = style
        self.camera = camera
        self.userLocation = userLocation
        self.controlsLayout = controlsLayout
        self.stations = stations
        self.route = route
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
        container.onLayout = { coordinator.applyInitialCameraIfNeeded() }
        coordinator.attach(to: mapView, displayScale: context.environment.displayScale)
        coordinator.apply(controlsLayout)
        coordinator.apply(stations)
        coordinator.apply(route, colorScheme: context.environment.colorScheme)
        return container
    }

    public func updateUIView(_ container: UIView, context: Context) {
        context.coordinator.apply(style.mapboxStyle(for: context.environment.colorScheme))
        context.coordinator.show(userLocation)
        context.coordinator.apply(controlsLayout)
        context.coordinator.apply(stations)
        context.coordinator.apply(route, colorScheme: context.environment.colorScheme)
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
        var stations = MapStations()
        var lastIdleBox: GeoBoundingBox?
        var lastFollowingReport: Date?
        var cancelables: [AnyCancelable] = []
        /// Rota katmanı ve son verilen rota (`MapView+Route`).
        var routeLayer: RouteLayer?
        var route: MapRoutePreview?
        private var appliedStyle: MapboxMaps.MapStyle?
        private(set) var appliedControlsLayout: MapControlsLayout?

        /// İlk kamera, harita boyutu belli olunca bir kez uygulanır. Bölgeyi ekrana sığdırmak
        /// için boyut gerekir; o ana kadar gelen kamera istekleri bekler.
        private var isInitialCameraApplied = false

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

        /// Bilgi butonu, pusula ve ölçek çubuğunu üst buton sırasına göre dizer; yalnızca
        /// yerleşim değiştiğinde. Logo varsayılan yerinde kalır.
        func apply(_ layout: MapControlsLayout?) {
            guard let mapView, let layout, layout != appliedControlsLayout else { return }
            appliedControlsLayout = layout
            var options = mapView.ornaments.options
            options.attributionButton.position = .topTrailing
            options.attributionButton.margins = CGPoint(x: layout.horizontalMargin, y: layout.top)
            options.compass.position = .topTrailing
            options.compass.margins = CGPoint(
                x: layout.horizontalMargin,
                y: layout.top + layout.rowHeight + layout.spacing
            )
            options.scaleBar.position = .topLeading
            options.scaleBar.margins = CGPoint(
                x: layout.horizontalMargin + layout.rowHeight + layout.spacing,
                y: layout.top
            )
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
        guard isInitialCameraApplied, let viewport = mapView?.viewport else { return }
        // Ana harita kuzey yukarı ve düz bakar; yön ve eğim navigasyon ekranının işidir.
        let state = viewport.makeFollowPuckViewportState(
            options: FollowPuckViewportStateOptions(zoom: MapCamera.followZoom, bearing: nil, pitch: 0)
        )
        viewport.transition(to: state)
    }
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
