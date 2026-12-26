import MapEngine
import MapboxMaps
import OnsarjDomain
import SwiftUI
import UIKit

/// Navigasyon haritasında rotanın geçilmemiş durakları (CLAUDE.md 5.4): GeoJSON kaynağı ve bir sembol katmanı.
/// SDK'nın ara durak daireleri kapatılır (`NavigationMapView.showsIntermediateWaypoints`); yerine kullanıcının ara
/// durakları numarayla, planın şarj durakları yeşil şimşekle (`ChargeStopMarkerView`, plan haritasıyla aynı) çizilir.
///
/// - Katman konum noktasının (`puck`) altına eklenir; yer araması pinleri (`MapPlaceLayer`) sonra eklendiği için
///   üstte kalır.
/// - Yalnızca numaralı işarete dokunuş `onStopTapped`'e durağın `NavigationRequest.stops` sırasıyla bildirilir;
///   şarj durağına dokunuş haritaya geçer.
@MainActor
final class NavigationStopLayer {
    var onStopTapped: ((Int) -> Void)?

    private enum ID {
        static let puck = "puck"
        static let source = "onsarj-navigation-stops"
        static let markers = "onsarj-navigation-stop-markers"
        static let chargeImage = "onsarj-navigation-stop-charge"
        static let numberImagePrefix = "onsarj-navigation-stop-number-"
    }

    private enum Property {
        static let stopIndex = "stopIndex"
        static let image = "image"
        static let tappable = "tappable"
    }

    private weak var mapView: MapboxMaps.MapView?
    private let displayScale: CGFloat
    private var markers: [NavigationStopMarker] = []
    private var cancelables: [AnyCancelable] = []

    init(mapView: MapboxMaps.MapView, displayScale: CGFloat) {
        self.mapView = mapView
        self.displayScale = displayScale
        mapView.mapboxMap.onStyleLoaded.observe { [weak self] _ in self?.install() }.store(in: &cancelables)
        addInteraction(to: mapView.mapboxMap)
        install()
    }

    /// İşaretleri haritaya verir; liste değişmediyse bir şey yapmaz.
    func update(_ markers: [NavigationStopMarker]) {
        guard markers != self.markers else { return }
        self.markers = markers
        push()
    }

    // MARK: - Stil

    private func install() {
        guard let map = mapView?.mapboxMap, map.isStyleLoaded, !map.sourceExists(withId: ID.source) else { return }
        var source = GeoJSONSource(id: ID.source)
        source.data = .featureCollection(FeatureCollection(features: []))
        try? map.addSource(source)
        let position: LayerPosition? = map.layerExists(withId: ID.puck) ? .below(ID.puck) : nil
        try? map.addLayer(markerLayer(), layerPosition: position)
        push()
    }

    private func markerLayer() -> SymbolLayer {
        var layer = SymbolLayer(id: ID.markers, source: ID.source)
        layer.iconImage = .expression(Exp(.get) { Property.image })
        layer.iconAnchor = .constant(.center)
        layer.iconAllowOverlap = .constant(true)
        layer.iconIgnorePlacement = .constant(true)
        layer.iconEmissiveStrength = .constant(1)
        return layer
    }

    // MARK: - Veri

    private func push() {
        guard let map = mapView?.mapboxMap, map.sourceExists(withId: ID.source) else { return }
        let features = markers.map { feature(for: $0, on: map) }
        map.updateGeoJSONSource(withId: ID.source, geoJSON: .featureCollection(FeatureCollection(features: features)))
    }

    private func feature(for marker: NavigationStopMarker, on map: MapboxMap) -> Feature {
        let image: String
        switch marker.kind {
        case .waypoint(let number):
            image = ID.numberImagePrefix + "\(number)"
            addImageIfNeeded(named: image, to: map) { NavigationStopNumberView(number: number) }
        case .charge:
            image = ID.chargeImage
            addImageIfNeeded(named: image, to: map) { ChargeStopMarkerView() }
        }
        let location = marker.coordinate
        var feature = Feature(
            geometry: Point(CLLocationCoordinate2D(latitude: location.latitude, longitude: location.longitude)))
        feature.properties = [
            Property.stopIndex: .number(Double(marker.stopIndex)),
            Property.image: .string(image),
            Property.tappable: .boolean(marker.kind != .charge),
        ]
        return feature
    }

    private func addImageIfNeeded(named name: String, to map: MapboxMap, view: () -> some View) {
        guard !map.imageExists(withId: name),
            let image = RouteLayerSupport.render(view(), displayScale: displayScale)
        else { return }
        try? map.addImage(image, id: name)
    }

    // MARK: - Dokunma

    private func addInteraction(to map: MapboxMap) {
        cancelables.append(
            AnyCancelable(
                map.addInteraction(
                    TapInteraction(.layer(ID.markers)) { [weak self] feature, _ in
                        guard let onStopTapped = self?.onStopTapped,
                            case .boolean(true)? = feature.properties[Property.tappable],
                            case .number(let index)? = feature.properties[Property.stopIndex]
                        else { return false }
                        onStopTapped(Int(index))
                        return true
                    }
                )))
    }
}
