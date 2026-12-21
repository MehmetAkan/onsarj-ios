import Combine
import MapboxNavigationCore
import SwiftUI
import UIKit

/// Navigasyon haritası: oturumun rotasını, konum göstergesini ve takip kamerasını SDK'nın navigasyon haritasıyla
/// çizer. Dışarıya Mapbox tipi açılmaz (CLAUDE.md 5.3 kural 3). Mapbox kaynak gösterimi haritada kalır (7).
///
/// Oturum henüz kurulmadıysa (rota hesaplanmadan önce) boş görünüm durur; kurulunca harita eklenir.
public struct NavigationMap: UIViewRepresentable {
    private let session: NavigationSession
    /// Haritanın üstünü ve altını kapatan şeritler; kamera konumu ve haritanın süsleri (pusula, Mapbox logosu ve
    /// kaynak gösterimi, CLAUDE.md 7) bunların arasında kalır.
    private let obscuredInsets: EdgeInsets

    public init(session: NavigationSession, obscuredInsets: EdgeInsets = EdgeInsets()) {
        self.session = session
        self.obscuredInsets = obscuredInsets
    }

    /// UI testlerinin haritayı bulduğu kimlik.
    public static let accessibilityIdentifier = "onsarj.navigationMap"

    public func makeUIView(context: Context) -> NavigationMapContainer {
        let container = NavigationMapContainer()
        container.accessibilityIdentifier = Self.accessibilityIdentifier
        return container
    }

    public func updateUIView(_ container: NavigationMapContainer, context: Context) {
        if let core = session.core { container.attach(core) }
        container.viewportPadding = UIEdgeInsets(
            top: obscuredInsets.top, left: obscuredInsets.leading, bottom: obscuredInsets.bottom,
            right: obscuredInsets.trailing)
    }
}

/// `NavigationMap`'in barındırdığı görünüm; SDK haritasını bir kez kurar ve oturumun rotasını izler.
public final class NavigationMapContainer: UIView {
    private var mapView: NavigationMapView?
    private var subscriptions = Set<AnyCancellable>()

    var viewportPadding: UIEdgeInsets = .zero {
        didSet {
            guard viewportPadding != oldValue else { return }
            mapView?.viewportPadding = viewportPadding
            placeOrnaments()
        }
    }

    /// Pusula üst şeridin, logo ve kaynak gösterimi alt şeridin hemen dışına alınır; yatay boşluklar SDK'nınkidir.
    private func placeOrnaments() {
        guard let map = mapView?.mapView else { return }
        var options = map.ornaments.options
        options.compass.margins.y = viewportPadding.top
        options.logo.margins.y = viewportPadding.bottom
        options.attributionButton.margins.y = viewportPadding.bottom
        map.ornaments.options = options
    }

    func attach(_ core: MapboxNavigation) {
        guard mapView == nil else { return }
        let navigation = core.navigation()
        let mapView = NavigationMapView(
            location: navigation.locationMatching.map(\.enhancedLocation).eraseToAnyPublisher(),
            routeProgress: navigation.routeProgress.map { $0?.routeProgress }.eraseToAnyPublisher(),
            routeRefreshing: navigation.routeRefreshing)
        mapView.showsAlternatives = false
        mapView.viewportPadding = viewportPadding
        mapView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(mapView)
        NSLayoutConstraint.activate([
            mapView.leadingAnchor.constraint(equalTo: leadingAnchor),
            mapView.trailingAnchor.constraint(equalTo: trailingAnchor),
            mapView.topAnchor.constraint(equalTo: topAnchor),
            mapView.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        mapView.localizeLabels(locale: .current)
        self.mapView = mapView
        placeOrnaments()
        observeRoutes(of: core, on: mapView)
    }

    /// Oturumun rotası değişince haritada gösterilir (yoksa kaldırılır) ve kamera takibe döner.
    private func observeRoutes(of core: MapboxNavigation, on mapView: NavigationMapView) {
        core.tripSession().navigationRoutes
            .sink { [weak mapView] routes in
                MainActor.assumeIsolated {
                    if let routes {
                        mapView?.show(routes, routeAnnotationKinds: [])
                    } else {
                        mapView?.removeRoutes()
                    }
                    mapView?.update(navigationCameraState: .following)
                }
            }
            .store(in: &subscriptions)
    }
}
