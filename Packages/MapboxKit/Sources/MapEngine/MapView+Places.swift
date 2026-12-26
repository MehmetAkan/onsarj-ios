import DesignSystem
import MapboxMaps
import OnsarjDomain
import UIKit

extension MapView.Coordinator {
    /// Yerler ekrana sığdırılırken kameranın geçiş süresi (sn).
    private static let placesFitDuration: TimeInterval = 0.6
    /// Kapanan alt kısmın hesaba katılan en büyük oranı; sayfa çok yüksekse yerler bunun üstüne sığdırılır.
    private static let maximumPlacesObscuredFraction: CGFloat = 0.7

    func attachPlaces(to mapView: MapboxMaps.MapView, displayScale: CGFloat) {
        let layer = MapPlaceLayer(mapView: mapView, displayScale: displayScale)
        layer.onPlaceTapped = { [weak self] id in self?.places.onPlaceTapped(id) }
        placeLayer = layer
    }

    func apply(_ places: MapPlaces) {
        self.places = places
        placeLayer?.update(places.places)
    }

    /// Noktaları, üst buton sırasının altında ve kapanan alt kısmın (`MapStations.obscuredBottom`) üstünde kalan
    /// bölgeye sığdırır. Ad etiketi pinin sağında durduğu için sağda en geniş etiket kadar pay bırakılır. Tek nokta
    /// sokak düzeyinde gösterilir (`MapCamera.followZoom`).
    func fit(_ coordinates: [GeoCoordinate]) {
        guard let mapView, mapView.bounds.width > 0, mapView.bounds.height > 0, !coordinates.isEmpty else { return }
        let topRow = appliedControlsLayout.map { $0.top + $0.rowHeight } ?? 0
        let bottom = min(stations.obscuredBottom, mapView.bounds.height * Self.maximumPlacesObscuredFraction)
        let padding = UIEdgeInsets(
            top: mapView.safeAreaInsets.top + topRow + Spacing.xl,
            left: Spacing.xl,
            bottom: bottom + Spacing.xl,
            right: MapPlaceLayer.labelMaximumWidth + Spacing.xl
        )
        guard let camera = Self.camera(fitting: coordinates, padding: padding, size: mapView.bounds.size) else {
            return
        }
        mapView.viewport.idle()
        mapView.camera.ease(to: camera, duration: Self.placesFitDuration)
    }
}
