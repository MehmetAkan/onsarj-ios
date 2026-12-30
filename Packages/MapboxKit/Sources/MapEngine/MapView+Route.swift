import DesignSystem
import MapboxMaps
import OnsarjDomain
import SwiftUI
import UIKit

extension MapView.Coordinator {
    /// Rotaya sığdırma geçişinin süresi (sn).
    private static let routeFitDuration: TimeInterval = 0.6
    /// Sığdırmada hesaba katılan en büyük kapanan oran; sayfa bundan büyükse rota bu oranın üstüne sığdırılır.
    private static let maximumRouteObscuredFraction: CGFloat = 0.7
    /// Kapanan alt kısımdaki, rotayı yeniden sığdıran en küçük değişiklik (pt); ölçüm titreşimini yok sayar.
    private static let routeInsetChangeThreshold: CGFloat = 1
    /// Plan balonlarına sığdırmada ayrılan ek pay (pt). Balonlar noktanın üstüne, ortalanarak çizilir: üstte bir
    /// balon yüksekliği, yanlarda yarım balon genişliği kadar yer gerekir; yoksa kenardaki balon (ör. hedef)
    /// kesilir.
    private static let balloonClearance = UIEdgeInsets(
        top: Spacing.xxxl, left: Spacing.xxxl, bottom: 0, right: Spacing.xxxl)

    func attachRoute(to mapView: MapboxMaps.MapView, displayScale: CGFloat) {
        routeLayer = RouteLayer(mapView: mapView, displayScale: displayScale)
        let alternativesLayer = RouteAlternativesLayer(mapView: mapView, displayScale: displayScale)
        alternativesLayer.onSelect = { [weak self] index in self?.route?.estimates?.onSelect(index) }
        routeAlternativesLayer = alternativesLayer
        let planLayer = RoutePlanLayer(mapView: mapView, displayScale: displayScale)
        planLayer.onAlternativeTapped = { [weak self] id in self?.route?.plan?.onAlternativeTapped(id) }
        planLayer.onChargeStopTapped = { [weak self] station in self?.route?.plan?.onChargeStopTapped(station) }
        planLayer.onChargeStopLongPressed = { [weak self] station in
            self?.route?.plan?.onChargeStopLongPressed(station)
        }
        routePlanLayer = planLayer
        let stopEditLayer = StopEditLayer(mapView: mapView, displayScale: displayScale)
        stopEditLayer.onTap = { [weak self] id in self?.route?.plan?.onStopEditMarkerTapped(id) }
        self.stopEditLayer = stopEditLayer
    }

    /// Rota önizlemesini katmanlara verir. Odak (`focus`) yeni bir noktaya geçtiyse ya da odak sürerken haritanın
    /// kapanan alt kısmı değiştiyse kamera o noktayı ortalar. Aksi halde sığdırılan çizgi (ön rota ya da planın tüm
    /// alternatifleri) değiştiyse, kapanan alt kısım değiştiyse ya da durak sayfaları ("Durağı düzenle", "Haritada
    /// plan") kapandıysa rotayı sığdırır. Alternatif seçimi kamerayı oynatmaz. Önizleme kalkınca kameraya dokunulmaz.
    func apply(_ route: MapRoutePreview?, colorScheme: ColorScheme) {
        let previous = self.route
        self.route = route
        routeLayer?.update(route, colorScheme: colorScheme)
        routeAlternativesLayer?.update(route?.estimates, colorScheme: colorScheme)
        routePlanLayer?.update(route?.plan, colorScheme: colorScheme)
        stopEditLayer?.update(route?.plan?.stopEdit, focus: route?.plan?.stopFocus)
        stationLayer?.setHidden(route?.plan != nil)
        guard let route, route.fittedGeometry.count >= 2 else { return }
        let geometryChanged = route.fittedGeometry != previous?.fittedGeometry
        let insetChanged = Self.obscuredAreaChanged(from: previous, to: route)
        if let focus = route.focus, focus != previous?.focus || insetChanged {
            moveCamera(to: focus, obscuredBottom: route.obscuredBottom)
            return
        }
        guard geometryChanged || insetChanged || Self.stopPagesClosed(from: previous?.plan, to: route.plan) else {
            return
        }
        fit(route)
    }

    /// Kapalı alanlardan biri eşikten fazla değişti.
    private static func obscuredAreaChanged(from previous: MapRoutePreview?, to route: MapRoutePreview) -> Bool {
        let pairs: [(CGFloat, CGFloat?)] = [
            (route.obscuredBottom, previous?.obscuredBottom), (route.obscuredTop, previous?.obscuredTop),
            (route.obscuredLeading, previous?.obscuredLeading), (route.obscuredTrailing, previous?.obscuredTrailing),
        ]
        return pairs.contains { abs($0 - ($1 ?? 0)) >= routeInsetChangeThreshold }
    }

    /// Durak sayfalarının ("Durağı düzenle", "Haritada plan") sonuncusu kapandı; biri diğerine geçtiyse kapanmış
    /// sayılmaz (kamera odakta kalır).
    private static func stopPagesClosed(from previous: MapRoutePlan?, to current: MapRoutePlan?) -> Bool {
        let wasOpen = previous?.stopEdit != nil || previous?.stopFocus != nil
        let isOpen = current?.stopEdit != nil || current?.stopFocus != nil
        return wasOpen && !isOpen
    }

    /// Rotanın tamamını, üst buton sırasının altında ve kapanan alt kısmın üstünde kalan bölgeye sığdırır. Üstte ve
    /// yanlarda güvenli alan ile verilen kapalı alanın büyüğü sayılır (ikisi aynı şeridi anlatabilir, toplanmaz).
    ///
    /// Yakınlaşma ve merkez Merkatör düzleminde hesaplanır. Mapbox'ın `camera(for:coordinatesPadding:)` hesabı
    /// rota ekrandan genişken alt ve üst dolgu farkını merkeze yansıtmıyor; rota kapanan şeridin içine düşüyordu
    /// (iOS 26.3'te ölçüldü).
    private func fit(_ route: MapRoutePreview) {
        guard let mapView, mapView.bounds.width > 0, mapView.bounds.height > 0 else { return }
        let topRow = appliedControlsLayout.map { $0.top + $0.rowHeight } ?? 0
        let bottom = min(route.obscuredBottom, mapView.bounds.height * Self.maximumRouteObscuredFraction)
        let clearance = route.hasBalloons ? Self.balloonClearance : .zero
        let padding = UIEdgeInsets(
            top: max(mapView.safeAreaInsets.top, route.obscuredTop) + topRow + Spacing.xl + clearance.top,
            left: max(mapView.safeAreaInsets.left, route.obscuredLeading) + Spacing.xl + clearance.left,
            bottom: bottom + Spacing.xl + clearance.bottom,
            right: max(mapView.safeAreaInsets.right, route.obscuredTrailing) + Spacing.xl + clearance.right
        )
        guard let camera = Self.camera(fitting: route.fittedGeometry, padding: padding, size: mapView.bounds.size)
        else {
            return
        }
        mapView.viewport.idle()
        mapView.camera.ease(to: camera, duration: Self.routeFitDuration)
    }

    /// Noktayı, üst buton sırasının altında ve kapanan alt kısmın üstünde kalan bölgenin ortasına getirir;
    /// yakınlaşma odakta verilmişse o düzeye geçer ("Hareketi azalt" açıkken animasyonsuz), yoksa değişmez. Merkez
    /// `fit` gibi Merkatör düzleminde hesaplanır: Mapbox'ın tek noktalı `camera(for:coordinatesPadding:maxZoom:)`
    /// hesabı yakınlaşma sınıra takılınca dolguyu yok sayıp noktayı ekranın ortasına getiriyordu (iOS 27'de ölçüldü).
    private func moveCamera(to focus: MapRoutePreview.Focus, obscuredBottom: CGFloat) {
        guard let mapView, mapView.bounds.height > 0 else { return }
        let coordinate = focus.coordinate
        let topRow = appliedControlsLayout.map { $0.top + $0.rowHeight } ?? 0
        let top = mapView.safeAreaInsets.top + topRow
        let bottom = min(obscuredBottom, mapView.bounds.height * Self.maximumRouteObscuredFraction)
        let zoom = focus.zoom ?? mapView.mapboxMap.cameraState.zoom
        let worldSize = Self.tileSize * pow(2, zoom)
        let centerY = Self.mercatorY(latitude: coordinate.latitude) - Double(top - bottom) / 2 / worldSize
        let center = CLLocationCoordinate2D(
            latitude: Self.latitude(mercatorY: centerY), longitude: coordinate.longitude)
        let duration = focus.zoom != nil && UIAccessibility.isReduceMotionEnabled ? 0 : Self.routeFitDuration
        mapView.viewport.idle()
        mapView.camera.ease(to: CameraOptions(center: center, zoom: zoom), duration: duration)
    }

    /// Mapbox'ın bir karodaki nokta sayısı; dünyanın `zoom` düzeyindeki genişliği `tileSize * 2^zoom` noktadır.
    private static let tileSize: Double = 512

    /// Çizginin sınır kutusunu (Merkatör düzleminde) dolgulu alana sığdıran kamera: kutu alanın ortasına gelir.
    /// Dolgulu alan boşsa `nil`.
    static func camera(fitting line: [GeoCoordinate], padding: UIEdgeInsets, size: CGSize) -> CameraOptions? {
        let availableWidth = Double(size.width - padding.left - padding.right)
        let availableHeight = Double(size.height - padding.top - padding.bottom)
        guard availableWidth > 0, availableHeight > 0, !line.isEmpty else { return nil }
        // Dünya genişliğine oranla (0...1) koordinatlar.
        let xs = line.map { ($0.longitude + 180) / 360 }
        let ys = line.map { mercatorY(latitude: $0.latitude) }
        let minX = xs.min() ?? 0
        let maxX = xs.max() ?? 0
        let minY = ys.min() ?? 0
        let maxY = ys.max() ?? 0
        let widthZoom = log2(availableWidth / max((maxX - minX) * tileSize, .ulpOfOne))
        let heightZoom = log2(availableHeight / max((maxY - minY) * tileSize, .ulpOfOne))
        let zoom = min(widthZoom, heightZoom, MapCamera.followZoom)
        let worldSize = tileSize * pow(2, zoom)
        // Dolgulu alanın ortası ile ekranın ortası arasındaki fark (nokta): kamera merkezi o kadar ters yöne kayar.
        let shiftX = Double(padding.left - padding.right) / 2
        let shiftY = Double(padding.top - padding.bottom) / 2
        let centerX = (minX + maxX) / 2 - shiftX / worldSize
        let centerY = (minY + maxY) / 2 - shiftY / worldSize
        return CameraOptions(
            center: CLLocationCoordinate2D(latitude: latitude(mercatorY: centerY), longitude: centerX * 360 - 180),
            zoom: zoom,
            bearing: 0,
            pitch: 0
        )
    }

    /// Enlemin Merkatör düzlemindeki yeri, 0 (kuzey ucu) ile 1 (güney ucu) arasında.
    private static func mercatorY(latitude: Double) -> Double {
        let radians = latitude * .pi / 180
        return (1 - log(tan(radians) + 1 / cos(radians)) / .pi) / 2
    }

    private static func latitude(mercatorY: Double) -> Double {
        atan(sinh(.pi * (1 - 2 * mercatorY))) * 180 / .pi
    }
}
