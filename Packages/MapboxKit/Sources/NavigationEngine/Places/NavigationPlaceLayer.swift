import DesignSystem
import MapboxMaps
import OnsarjDomain
import SwiftUI
import UIKit

/// Navigasyon haritasındaki yer araması sonuçları (CLAUDE.md 5.4): GeoJSON kaynağı ve iki sembol katmanı. Pin ve ad
/// etiketi görünüm olarak değil, stile eklenen görsellerle çizilir.
///
/// - **Pin katmanı:** her yer renkli daire içinde türünün simgesi; hiçbiri gizlenmez (çakışma yok sayılır).
/// - **Etiket katmanı:** pinin sağında adı. Etiketler çakışınca önce rotanın üzerindekiler, sonra listedeki sırayla
///   (yakından uzağa) yerleşir; sığmayan etiket gizlenir, pini kalır.
/// - Rotanın üzerinde olmayan yerin pini ve etiketi soluktur (`NavigationMapPlace.isEmphasized`).
/// - Katmanlar stilin en üstüne, varsa konum noktasının (`puck`) altına eklenir; araç işareti pinlerin altında kalmaz.
/// - Pine ya da etikete dokununca `onPlaceTapped` yerin kimliğiyle çağrılır.
@MainActor
final class NavigationPlaceLayer {
    var onPlaceTapped: ((String) -> Void)?

    private enum ID {
        static let puck = "puck"
        static let source = "onsarj-navigation-places"
        static let markers = "onsarj-navigation-place-markers"
        static let labels = "onsarj-navigation-place-labels"
    }

    private enum Property {
        static let placeID = "placeID"
        static let marker = "marker"
        static let label = "label"
        static let emphasized = "emphasized"
        static let sortKey = "sortKey"
    }

    /// Rotanın dışındaki yerin pin ve etiket saydamlığı.
    private static let fadedOpacity = 0.45
    /// Etiketin pinin merkezinden uzaklığı (pt): dairenin yarıçapı, küçük bir boşluk eksi etiket görselinin kenar payı.
    private static var labelOffsetX: Double {
        Double(
            NavigationPlaceMarkerView.Metrics.circleDiameter / 2 + Spacing.xs - NavigationPlaceLabelView.Metrics.margin)
    }

    private weak var mapView: MapboxMaps.MapView?
    private let images: NavigationPlaceImages
    private var places: [NavigationMapPlace] = []
    private var cancelables: [AnyCancelable] = []

    init(mapView: MapboxMaps.MapView, displayScale: CGFloat) {
        self.mapView = mapView
        images = NavigationPlaceImages(displayScale: displayScale)
        mapView.mapboxMap.onStyleLoaded.observe { [weak self] _ in self?.install() }.store(in: &cancelables)
        addInteractions(to: mapView.mapboxMap)
        install()
    }

    /// Yerleri haritaya verir; liste değişmediyse bir şey yapmaz.
    func update(_ places: [NavigationMapPlace]) {
        guard places != self.places else { return }
        self.places = places
        push()
    }

    // MARK: - Stil

    private func install() {
        guard let map = mapView?.mapboxMap, map.isStyleLoaded, !map.sourceExists(withId: ID.source) else { return }
        var source = GeoJSONSource(id: ID.source)
        source.data = .featureCollection(FeatureCollection(features: []))
        try? map.addSource(source)
        let position: LayerPosition? = map.layerExists(withId: ID.puck) ? .below(ID.puck) : nil
        try? map.addLayer(labelLayer(), layerPosition: position)
        try? map.addLayer(markerLayer(), layerPosition: position)
        push()
    }

    private func markerLayer() -> SymbolLayer {
        var layer = SymbolLayer(id: ID.markers, source: ID.source)
        layer.iconImage = .expression(Exp(.get) { Property.marker })
        layer.iconAnchor = .constant(.center)
        layer.iconAllowOverlap = .constant(true)
        layer.iconIgnorePlacement = .constant(true)
        layer.iconOpacity = .expression(Self.opacity)
        layer.symbolSortKey = .expression(Exp(.get) { Property.sortKey })
        layer.iconEmissiveStrength = .constant(1)
        return layer
    }

    private func labelLayer() -> SymbolLayer {
        var layer = SymbolLayer(id: ID.labels, source: ID.source)
        layer.iconImage = .expression(Exp(.get) { Property.label })
        layer.iconAnchor = .constant(.left)
        layer.iconOffset = .constant([Self.labelOffsetX, 0])
        layer.iconAllowOverlap = .constant(false)
        layer.iconIgnorePlacement = .constant(false)
        layer.iconOpacity = .expression(Self.opacity)
        layer.symbolSortKey = .expression(Exp(.get) { Property.sortKey })
        layer.iconEmissiveStrength = .constant(1)
        return layer
    }

    private static var opacity: Exp {
        Exp(.switchCase) {
            Exp(.get) { Property.emphasized }
            1.0
            fadedOpacity
        }
    }

    // MARK: - Veri

    private func push() {
        guard let map = mapView?.mapboxMap, map.sourceExists(withId: ID.source) else { return }
        let features = places.enumerated().map { feature(for: $0.element, index: $0.offset, on: map) }
        map.updateGeoJSONSource(withId: ID.source, geoJSON: .featureCollection(FeatureCollection(features: features)))
    }

    private func feature(for place: NavigationMapPlace, index: Int, on map: MapboxMap) -> Feature {
        let marker = images.markerName(for: place.icon)
        let label = images.labelName(for: place)
        addImageIfNeeded(named: marker, to: map) { images.marker(for: place.icon) }
        addImageIfNeeded(named: label, to: map) { images.label(for: place.name) }
        var feature = Feature(geometry: Point(place.coordinate.clCoordinate))
        feature.identifier = .string(place.id)
        feature.properties = [
            Property.placeID: .string(place.id),
            Property.marker: .string(marker),
            Property.label: .string(label),
            Property.emphasized: .boolean(place.isEmphasized),
            // Küçük anahtar önce yerleşir: rotanın üzerindekiler, sonra listedeki sıra.
            Property.sortKey: .number(Double(index + (place.isEmphasized ? 0 : places.count))),
        ]
        return feature
    }

    private func addImageIfNeeded(named name: String, to map: MapboxMap, render: () -> UIImage?) {
        guard !map.imageExists(withId: name), let image = render() else { return }
        try? map.addImage(image, id: name)
    }

    // MARK: - Dokunma

    private func addInteractions(to map: MapboxMap) {
        for layer in [ID.markers, ID.labels] {
            cancelables.append(
                AnyCancelable(
                    map.addInteraction(
                        TapInteraction(.layer(layer)) { [weak self] feature, _ in
                            guard case .string(let id)? = feature.properties[Property.placeID] else { return false }
                            self?.onPlaceTapped?(id)
                            return true
                        }
                    )))
        }
    }
}

/// Yer pinlerinin ve ad etiketlerinin görselleri; SwiftUI ile bir kez çizilir ve önbellekte tutulur. Pin görseli
/// simge başına, etiket görseli ad başına birdir. Görseller açık temada ve varsayılan yazı boyutunda çizilir: harita
/// öğelerinin ölçüsü sabittir ve renkleri iki temada aynıdır (istasyon pinleriyle aynı yaklaşım).
@MainActor
final class NavigationPlaceImages {
    private let displayScale: CGFloat
    private var cache: [String: UIImage] = [:]

    init(displayScale: CGFloat) {
        self.displayScale = displayScale
    }

    func markerName(for icon: AppIcon) -> String {
        "onsarj-navigation-place-marker-\(icon)"
    }

    /// Etiket görselinin adı; aynı adlı yerler aynı görseli kullanır.
    func labelName(for place: NavigationMapPlace) -> String {
        "onsarj-navigation-place-label-\(place.name)"
    }

    func marker(for icon: AppIcon) -> UIImage? {
        cached(markerName(for: icon)) { NavigationPlaceMarkerView(icon: icon) }
    }

    func label(for name: String) -> UIImage? {
        cached("onsarj-navigation-place-label-\(name)") { NavigationPlaceLabelView(name: name) }
    }

    private func cached(_ name: String, _ view: () -> some View) -> UIImage? {
        if let image = cache[name] { return image }
        let renderer = ImageRenderer(
            content:
                view()
                .environment(\.colorScheme, .light)
                .environment(\.dynamicTypeSize, .large)
        )
        renderer.scale = displayScale
        renderer.isOpaque = false
        let image = renderer.uiImage
        cache[name] = image
        return image
    }
}
