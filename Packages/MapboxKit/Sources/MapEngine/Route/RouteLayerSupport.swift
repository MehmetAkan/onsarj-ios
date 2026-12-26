import MapboxMaps
import OnsarjDomain
import SwiftUI
import UIKit

/// Rota katmanlarının (`RouteLayer`, `RouteAlternativesLayer`, `RoutePlanLayer`; görsel çizimi navigasyonun durak
/// katmanı da kullanır) ortak parçaları: çizgi ve balon
/// katmanı ayarları, balon görselleri, katman konumu ve koordinat çevirisi.
@MainActor
package enum RouteLayerSupport {
    nonisolated static let puckLayerID = "puck"
    nonisolated static let imageProperty = "image"
    nonisolated private static let balloonImagePrefix = "onsarj-plan-balloon-"

    /// İstasyon pinlerinin altı; pinler yoksa konum noktasının altı, o da yoksa en üst.
    static func topPosition(in map: MapboxMap) -> LayerPosition? {
        if map.layerExists(withId: StationLayer.lowestLayerID) { return .below(StationLayer.lowestLayerID) }
        return map.layerExists(withId: puckLayerID) ? .below(puckLayerID) : nil
    }

    /// Rota balonlarının yeri: istasyon pinlerinin üstü (pin balonun yazısını kapatmasın), konum noktasının altı;
    /// pinler yoksa `topPosition`.
    static func balloonPosition(in map: MapboxMap) -> LayerPosition? {
        if map.layerExists(withId: StationLayer.highestLayerID) { return .above(StationLayer.highestLayerID) }
        return topPosition(in: map)
    }

    /// Boş GeoJSON kaynakları; veri sonradan verilir.
    static func addEmptySources(_ ids: [String], to map: MapboxMap) {
        for id in ids {
            var source = GeoJSONSource(id: id)
            source.data = .featureCollection(FeatureCollection(features: []))
            try? map.addSource(source)
        }
    }

    /// Yuvarlak uçlu, haritanın ışığından etkilenmeyen çizgi katmanı.
    static func lineLayer(id: String, source: String, width: Double) -> LineLayer {
        var layer = LineLayer(id: id, source: source)
        layer.lineWidth = .constant(width)
        layer.lineJoin = .constant(.round)
        layer.lineCap = .constant(.round)
        layer.lineEmissiveStrength = .constant(1)
        return layer
    }

    /// Balon katmanı: görsel özelliğin `image` değerinden gelir, alt kenarından noktaya bağlanır ve kutu boşluğu
    /// kadar aşağı kayar (okun ucu noktada). `overlaps` değilse çakışan balon Mapbox'ın yerleşim kuralıyla gizlenir.
    static func balloonLayer(id: String, source: String, overlaps: Bool) -> SymbolLayer {
        var layer = SymbolLayer(id: id, source: source)
        layer.iconImage = .expression(Exp(.get) { imageProperty })
        layer.iconAnchor = .constant(.bottom)
        layer.iconOffset = .constant([0, Double(RouteBalloonView.Metrics.boxPadding)])
        layer.iconAllowOverlap = .constant(overlaps)
        layer.iconIgnorePlacement = .constant(false)
        layer.iconEmissiveStrength = .constant(1)
        return layer
    }

    /// Balonun görsel adı; görsel stilde yoksa çizilip eklenir. Ad içerikten türetilir.
    static func balloonImage(
        for content: RouteBalloonView.Content, in map: MapboxMap, displayScale: CGFloat
    ) -> String? {
        let name =
            balloonImagePrefix
            + String(describing: content).unicodeScalars.map { String($0.value, radix: 16) }
            .joined(separator: "-")
        if !map.imageExists(withId: name) {
            guard let image = render(RouteBalloonView(content: content), displayScale: displayScale) else {
                return nil
            }
            try? map.addImage(image, id: name)
        }
        return name
    }

    /// Görseller açık temada ve varsayılan yazı boyutunda çizilir (istasyon pinleriyle aynı ilke).
    package static func render(_ view: some View, displayScale: CGFloat) -> UIImage? {
        let renderer = ImageRenderer(
            content: view.environment(\.colorScheme, .light).environment(\.dynamicTypeSize, .large))
        renderer.scale = displayScale
        renderer.isOpaque = false
        return renderer.uiImage
    }

    static func location(_ coordinate: GeoCoordinate) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    /// Temaya göre çözülmüş stil rengi.
    static func styleColor(_ color: Color, _ colorScheme: ColorScheme) -> StyleColor {
        let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
        return StyleColor(UIColor(color).resolvedColor(with: traits))
    }
}
