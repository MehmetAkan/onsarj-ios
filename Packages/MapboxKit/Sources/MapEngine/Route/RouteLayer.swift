import DesignSystem
import MapboxMaps
import OnsarjDomain
import SwiftUI
import UIKit

/// Haritadaki rota önizlemesi: çerçeveli çizgi, nokta işaretleri ve çizginin ortasındaki etiket. Hepsi stil
/// katmanıdır (GeoJSON kaynağı + çizgi ve sembol katmanları); görünüm olarak çizilmez.
///
/// **Katman sırası** (aşağıdan yukarı): çerçeve, çizgi, işaretler, etiket. Katmanlar istasyon pinlerinin
/// altına eklenir (`StationLayer.lowestLayerID`); pinler henüz yoksa konum noktasının altına, o da yoksa stilin
/// en üstüne. İstasyon katmanları sonradan kurulursa zaten bunların üstüne eklenir. Böylece çizgi yol adlarının
/// ve harita etiketlerinin üstünde okunur kalır, pinler ve konum noktası çizginin üstündedir.
@MainActor
final class RouteLayer {
    private enum ID {
        static let puck = "puck"
        static let lineSource = "onsarj-route-line"
        static let markerSource = "onsarj-route-markers"
        static let labelSource = "onsarj-route-label"
        static let casing = "onsarj-route-casing"
        static let line = "onsarj-route-line-layer"
        static let markers = "onsarj-route-marker-layer"
        static let label = "onsarj-route-label-layer"
        static let labelImage = "onsarj-route-label"

        static func markerImage(_ kind: MapRoutePreview.Marker.Kind) -> String {
            switch kind {
            case .origin: "onsarj-route-origin"
            case .stop: "onsarj-route-stop"
            case .destination: "onsarj-route-destination"
            }
        }
    }

    /// Rota katmanlarının en alttakinin kimliği; plan çizgileri bunun altına eklenir (`RoutePlanLayer`).
    static let lowestLayerID = ID.casing

    private enum Property {
        static let image = "image"
    }

    /// Çizgi ve çerçevenin kalınlığı (pt).
    enum Metrics {
        static let lineWidth: Double = 5
        static let casingWidth: Double = 8
    }

    private weak var mapView: MapboxMaps.MapView?
    private let displayScale: CGFloat
    private var preview: MapRoutePreview?
    private var colorScheme: ColorScheme = .light
    private var cancelables: [AnyCancelable] = []

    init(mapView: MapboxMaps.MapView, displayScale: CGFloat) {
        self.mapView = mapView
        self.displayScale = displayScale
        mapView.mapboxMap.onStyleLoaded.observe { [weak self] _ in self?.install() }.store(in: &cancelables)
    }

    /// Önizlemeyi haritaya verir; `nil` ise çizgi, işaretler ve etiket kalkar.
    func update(_ preview: MapRoutePreview?, colorScheme: ColorScheme) {
        if colorScheme != self.colorScheme {
            self.colorScheme = colorScheme
            applyColors()
        }
        guard preview != self.preview else { return }
        let labelChanged = preview?.label != self.preview?.label
        self.preview = preview
        if labelChanged { addLabelImage() }
        pushData()
    }

    // MARK: - Stil

    /// Stil her yüklendiğinde (tema değişimi dahil) kaynaklar, görseller ve katmanlar yeniden kurulur.
    private func install() {
        guard let map = mapView?.mapboxMap, !map.sourceExists(withId: ID.lineSource) else { return }
        for id in [ID.lineSource, ID.markerSource, ID.labelSource] {
            var source = GeoJSONSource(id: id)
            source.data = .featureCollection(FeatureCollection(features: []))
            try? map.addSource(source)
        }
        for kind in MapRoutePreview.Marker.Kind.allCases {
            if let image = render(RouteMarkerView(kind: kind)) {
                try? map.addImage(image, id: ID.markerImage(kind))
            }
        }
        addLabelImage()
        let position: LayerPosition? =
            if map.layerExists(withId: StationLayer.lowestLayerID) {
                .below(StationLayer.lowestLayerID)
            } else if map.layerExists(withId: ID.puck) {
                .below(ID.puck)
            } else {
                nil
            }
        try? map.addLayer(lineLayer(id: ID.casing, width: Metrics.casingWidth), layerPosition: position)
        try? map.addLayer(lineLayer(id: ID.line, width: Metrics.lineWidth), layerPosition: position)
        try? map.addLayer(symbolLayer(id: ID.markers, source: ID.markerSource), layerPosition: position)
        var label = symbolLayer(id: ID.label, source: ID.labelSource)
        label.iconImage = .constant(.name(ID.labelImage))
        label.iconAnchor = .constant(.bottom)
        label.iconOffset = .constant([0, -Double(RouteLabelView.Metrics.liftAboveLine)])
        try? map.addLayer(label, layerPosition: position)
        applyColors()
        pushData()
    }

    private func lineLayer(id: String, width: Double) -> LineLayer {
        var layer = LineLayer(id: id, source: ID.lineSource)
        layer.lineWidth = .constant(width)
        layer.lineJoin = .constant(.round)
        layer.lineCap = .constant(.round)
        layer.lineEmissiveStrength = .constant(1)
        return layer
    }

    private func symbolLayer(id: String, source: String) -> SymbolLayer {
        var layer = SymbolLayer(id: id, source: source)
        layer.iconImage = .expression(Exp(.get) { Property.image })
        layer.iconAllowOverlap = .constant(true)
        layer.iconIgnorePlacement = .constant(true)
        layer.iconEmissiveStrength = .constant(1)
        return layer
    }

    /// Çizgi renkleri temaya göre çözülür; harita stili de temayı izler.
    private func applyColors() {
        guard let map = mapView?.mapboxMap else { return }
        let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
        let line = StyleColor(UIColor(Theme.routeEstimate).resolvedColor(with: traits))
        let casing = StyleColor(UIColor(Theme.routeEstimateCasing).resolvedColor(with: traits))
        try? map.updateLayer(withId: ID.line, type: LineLayer.self) { $0.lineColor = .constant(line) }
        try? map.updateLayer(withId: ID.casing, type: LineLayer.self) { $0.lineColor = .constant(casing) }
    }

    /// Etiket görseli metnine göre çizilir; metin değişince yeniden eklenir.
    private func addLabelImage() {
        guard let map = mapView?.mapboxMap, let text = preview?.label, let image = render(RouteLabelView(text: text))
        else { return }
        try? map.addImage(image, id: ID.labelImage)
    }

    // MARK: - Veri

    private func pushData() {
        guard let map = mapView?.mapboxMap, map.sourceExists(withId: ID.lineSource) else { return }
        let geometry = (preview?.geometry ?? []).map(Self.location)
        let line = geometry.count >= 2 ? [Feature(geometry: LineString(geometry))] : []
        let markers = (preview?.markers ?? [])
            .map { marker in
                var feature = Feature(geometry: Point(Self.location(marker.coordinate)))
                feature.properties = [Property.image: .string(ID.markerImage(marker.kind))]
                return feature
            }
        let label =
            preview?.label != nil
            ? Self.midpoint(of: preview?.geometry ?? []).map { [Feature(geometry: Point(Self.location($0)))] } ?? []
            : []
        map.updateGeoJSONSource(withId: ID.lineSource, geoJSON: .featureCollection(FeatureCollection(features: line)))
        map.updateGeoJSONSource(
            withId: ID.markerSource, geoJSON: .featureCollection(FeatureCollection(features: markers)))
        map.updateGeoJSONSource(withId: ID.labelSource, geoJSON: .featureCollection(FeatureCollection(features: label)))
    }

    /// Çizgi üzerinde, başlangıçtan uzunluğun yarısı kadar uzaktaki nokta.
    static func midpoint(of line: [GeoCoordinate]) -> GeoCoordinate? {
        guard line.count >= 2 else { return line.first }
        let segments = zip(line, line.dropFirst()).map { ($0, $1, GeoDistance.kilometers(from: $0, to: $1)) }
        var remaining = segments.reduce(0) { $0 + $1.2 } / 2
        for (start, end, length) in segments {
            guard remaining > length else {
                let fraction = length > 0 ? remaining / length : 0
                return GeoCoordinate(
                    latitude: start.latitude + (end.latitude - start.latitude) * fraction,
                    longitude: start.longitude + (end.longitude - start.longitude) * fraction)
            }
            remaining -= length
        }
        return line.last
    }

    private static func location(_ coordinate: GeoCoordinate) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    /// Görseller açık temada ve varsayılan yazı boyutunda çizilir (istasyon pinleriyle aynı ilke).
    private func render(_ view: some View) -> UIImage? {
        let renderer = ImageRenderer(
            content: view.environment(\.colorScheme, .light).environment(\.dynamicTypeSize, .large))
        renderer.scale = displayScale
        renderer.isOpaque = false
        return renderer.uiImage
    }
}
