import MapboxMaps
import MapboxNavigationCore
import OnsarjDomain
import UIKit

/// `NavigationCameraControl`'ün komutları navigasyon haritasında.
extension NavigationMapContainer: NavigationCameraTarget {
    var currentZoom: Double? {
        mapView.map { Double($0.mapView.mapboxMap.cameraState.zoom) }
    }

    func follow(zoom: Double?) {
        guard let mapView else { return }
        setRotationEnabled(false)
        let navigationCamera = mapView.navigationCamera
        if let source = navigationCamera.viewportDataSource as? MobileViewportDataSource {
            // SDK manevraya yaklaşırken merkezi manevraya kaydırıp eğimi sıfırlar ve bunu yakınlığı ayarlayarak
            // sığdırır. Yakınlık sabitken bu kaydırma aracı ekrandan çıkarır; seçilen yakınlıkta merkez araçtır,
            // eğim navigasyonun açısında kalır.
            source.options.followingCameraOptions.zoomUpdatesAllowed = zoom == nil
            source.options.followingCameraOptions.pitchNearManeuver.enabled = zoom == nil
            if let zoom {
                source.currentNavigationCameraOptions.followingCamera.zoom = CGFloat(zoom)
            }
        }
        mapView.update(navigationCameraState: .following)
    }

    func setRotationEnabled(_ isEnabled: Bool) {
        mapView?.mapView.gestures?.options.rotateEnabled = isEnabled
    }

    func showRoute() {
        setRotationEnabled(true)
        mapView?.update(navigationCameraState: .overview)
    }

    func show(zoom: Double) {
        mapView?.mapView.camera
            .ease(
                to: CameraOptions(zoom: CGFloat(zoom)), duration: Self.zoomAnimationDuration)
    }

    func pan(byX dx: Double, y dy: Double) {
        guard let mapView, let map = mapView.mapView.mapboxMap else { return }
        setRotationEnabled(true)
        mapView.navigationCamera.stop()
        let size = mapView.bounds.size
        let center = map.coordinate(for: CGPoint(x: size.width / 2 - dx, y: size.height / 2 - dy))
        map.setCamera(to: CameraOptions(center: center))
    }

    var viewSize: CGSize { bounds.size }

    func focus(on coordinate: GeoCoordinate) {
        guard let mapView else { return }
        setRotationEnabled(true)
        mapView.navigationCamera.stop()
        mapView.mapView.camera.ease(
            to: CameraOptions(
                center: coordinate.clCoordinate, padding: viewportPadding, zoom: Self.focusZoom, pitch: 0),
            duration: Self.focusAnimationDuration)
    }

    func fit(_ coordinates: [GeoCoordinate]) {
        guard let mapView, !coordinates.isEmpty, let map = mapView.mapView.mapboxMap else { return }
        // Takip kamerasının dolgusu (aracı alt sınıra koyan büyük üst/alt pay) sıfırlanır; yoksa harita onu
        // `coordinatesPadding`'e ekler ve toplam pay ekranı aşınca hesap hata verir.
        guard
            let camera = try? map.camera(
                for: coordinates.map(\.clCoordinate), camera: CameraOptions(padding: .zero, bearing: 0, pitch: 0),
                coordinatesPadding: fitPadding, maxZoom: Self.focusZoom, offset: nil)
        else { return }
        setRotationEnabled(true)
        mapView.navigationCamera.stop()
        mapView.mapView.camera.ease(to: camera, duration: Self.focusAnimationDuration)
    }

    /// Sığdırmada kapalı alan ve kenar payı.
    private var fitPadding: UIEdgeInsets {
        let margin = Self.fitMargin
        return UIEdgeInsets(
            top: viewportPadding.top + margin.top, left: viewportPadding.left + margin.left,
            bottom: viewportPadding.bottom + margin.bottom, right: viewportPadding.right + margin.right)
    }
}
