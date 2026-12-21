import DesignSystem
import MapboxMaps
import OnsarjDomain
import SwiftUI
import UIKit

/// Hedefler haritasında seçili olmayan tahmini rotalar: açık ve ince çizgiler, ortalarına yakın fark balonları.
/// Hepsi stil katmanıdır (GeoJSON kaynağı + çizgi ve sembol katmanları); görünüm olarak çizilmez (CLAUDE.md 5.4).
/// Seçili rota `RouteLayer`'ın çerçeveli çizgisidir.
///
/// **Katman sırası** (aşağıdan yukarı): alternatif çizgileri → dokunma şeridi (görünmez, geniş) → [ön rota
/// katmanları] → fark balonları → [istasyon pinleri, konum noktası]. Çakışan balon Mapbox'ın yerleşim kuralıyla
/// gizlenir; çizgisi dokunulabilir kalır.
///
/// **Balon** alternatifin seçili rotadan en uzak noktasındadır (`MapRouteEstimates.balloonCoordinate(for:)`).
///
/// **Dokunma:** çizgiye veya balona dokununca `onSelect(index)`. **VoiceOver:** her alternatif, balonunun noktasında
/// bir düğmedir (`accessibilityIdentifier`); etkinleştirince seçilir. Konumu her sorguda o anki kameradan hesaplanır.
@MainActor
final class RouteAlternativesLayer {
    /// Alternatif düğmelerinin erişilebilirlik kimliği (UI testleri).
    static let accessibilityIdentifier = "onsarj.map.routeAlternative"

    var onSelect: ((Int) -> Void)?

    private enum ID {
        static let lineSource = "onsarj-estimate-alternatives"
        static let balloonSource = "onsarj-estimate-alternative-balloons"
        static let line = "onsarj-estimate-alternatives-layer"
        static let hit = "onsarj-estimate-alternatives-hit"
        static let balloons = "onsarj-estimate-alternative-balloons-layer"
    }

    private enum Property {
        static let index = "estimateIndex"
    }

    /// Çizginin kalınlığı ve opaklığı: seçili rotadan (`RouteLayer.Metrics`) ince ve açık.
    enum Metrics {
        static let lineWidth: Double = 4
        static let lineOpacity: Double = 0.6
        /// Dokunma şeridi: ince çizgiye parmakla dokunulabilsin.
        static let hitWidth: Double = Double(Spacing.minTapTarget) / 2
        /// Görünmez şeridin opaklığı; sıfır olursa Mapbox dokunmayı bulamayabilir.
        static let hitOpacity: Double = 0.01
    }

    private weak var mapView: MapboxMaps.MapView?
    private let displayScale: CGFloat
    private let accessibilityView = RouteAlternativesAccessibilityView()
    private var estimates: MapRouteEstimates?
    private var colorScheme: ColorScheme = .light
    private var cancelables: [AnyCancelable] = []

    init(mapView: MapboxMaps.MapView, displayScale: CGFloat) {
        self.mapView = mapView
        self.displayScale = displayScale
        accessibilityView.frame = mapView.bounds
        accessibilityView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        accessibilityView.onActivate = { [weak self] index in self?.onSelect?(index) }
        accessibilityView.point = { [weak mapView] coordinate in
            mapView?.mapboxMap.point(for: RouteLayerSupport.location(coordinate))
        }
        mapView.addSubview(accessibilityView)
        mapView.mapboxMap.onStyleLoaded.observe { [weak self] _ in self?.install() }.store(in: &cancelables)
        addInteractions(to: mapView.mapboxMap)
    }

    /// Tahmini rotaları haritaya verir; `nil` ise alternatifler kalkar.
    func update(_ estimates: MapRouteEstimates?, colorScheme: ColorScheme) {
        if colorScheme != self.colorScheme {
            self.colorScheme = colorScheme
            applyColors()
        }
        guard estimates != self.estimates else { return }
        self.estimates = estimates
        pushData()
        updateAccessibility()
    }

    // MARK: - Stil

    /// Stil her yüklendiğinde (tema ve harita türü değişimi dahil) kaynaklar ve katmanlar yeniden kurulur.
    private func install() {
        guard let map = mapView?.mapboxMap, !map.sourceExists(withId: ID.lineSource) else { return }
        RouteLayerSupport.addEmptySources([ID.lineSource, ID.balloonSource], to: map)
        let linePosition: LayerPosition? =
            map.layerExists(withId: RouteLayer.lowestLayerID)
            ? .below(RouteLayer.lowestLayerID) : RouteLayerSupport.topPosition(in: map)
        var line = RouteLayerSupport.lineLayer(id: ID.line, source: ID.lineSource, width: Metrics.lineWidth)
        line.lineOpacity = .constant(Metrics.lineOpacity)
        var hit = RouteLayerSupport.lineLayer(id: ID.hit, source: ID.lineSource, width: Metrics.hitWidth)
        hit.lineOpacity = .constant(Metrics.hitOpacity)
        try? map.addLayer(line, layerPosition: linePosition)
        try? map.addLayer(hit, layerPosition: linePosition)
        try? map.addLayer(
            RouteLayerSupport.balloonLayer(id: ID.balloons, source: ID.balloonSource, overlaps: false),
            layerPosition: RouteLayerSupport.balloonPosition(in: map))
        applyColors()
        pushData()
    }

    /// Alternatifler ön rotanın rengindedir (`routeEstimate`), çerçevesiz ve opaklığı düşük.
    private func applyColors() {
        guard let map = mapView?.mapboxMap else { return }
        let color = RouteLayerSupport.styleColor(Theme.routeEstimate, colorScheme)
        for id in [ID.line, ID.hit] {
            try? map.updateLayer(withId: id, type: LineLayer.self) { $0.lineColor = .constant(color) }
        }
    }

    // MARK: - Veri

    private func pushData() {
        guard let map = mapView?.mapboxMap, map.sourceExists(withId: ID.lineSource) else { return }
        let others = estimates?.others ?? []
        let lines = others.compactMap { other -> Feature? in
            guard other.route.geometry.count >= 2 else { return nil }
            var feature = Feature(geometry: LineString(other.route.geometry.map(RouteLayerSupport.location)))
            feature.properties = [Property.index: .number(Double(other.index))]
            return feature
        }
        let balloons = others.compactMap { other -> Feature? in
            guard let point = estimates?.balloonCoordinate(for: other.route),
                let image = RouteLayerSupport.balloonImage(
                    for: .comparison(.init(delta: other.route.difference, advantage: nil, advantageText: nil)),
                    in: map, displayScale: displayScale)
            else { return nil }
            var feature = Feature(geometry: Point(RouteLayerSupport.location(point)))
            feature.properties = [
                RouteLayerSupport.imageProperty: .string(image), Property.index: .number(Double(other.index)),
            ]
            return feature
        }
        map.updateGeoJSONSource(withId: ID.lineSource, geoJSON: .featureCollection(FeatureCollection(features: lines)))
        map.updateGeoJSONSource(
            withId: ID.balloonSource, geoJSON: .featureCollection(FeatureCollection(features: balloons)))
    }

    // MARK: - Dokunma ve erişilebilirlik

    private func addInteractions(to map: MapboxMap) {
        for layer in [ID.balloons, ID.hit] {
            cancelables.append(
                AnyCancelable(
                    map.addInteraction(
                        TapInteraction(.layer(layer)) { [weak self] feature, _ in
                            self?.handleTap(on: feature.properties) ?? false
                        }
                    )))
        }
    }

    private func handleTap(on properties: JSONObject) -> Bool {
        guard case .number(let value)? = properties[Property.index] else { return false }
        onSelect?(Int(value))
        return true
    }

    /// Her alternatifin düğmesi balonunun okunun ucundadır (çizginin üstünde).
    private func updateAccessibility() {
        let others = estimates?.others ?? []
        accessibilityView.items = others.compactMap { other in
            guard let coordinate = estimates?.balloonCoordinate(for: other.route) else { return nil }
            return .init(index: other.index, label: other.route.accessibilityLabel, coordinate: coordinate)
        }
    }
}

/// Alternatif düğmelerini VoiceOver'a ve UI testlerine açan saydam katman. Dokunmayı haritaya bırakır. Düğmenin
/// çerçevesi her sorguda noktanın o anki ekran konumundan hesaplanır; kamera kayınca bayat kalmaz. Nokta ekran
/// dışındaysa düğme gizlenir.
@MainActor
final class RouteAlternativesAccessibilityView: UIView {
    struct Item: Equatable {
        let index: Int
        let label: String
        let coordinate: GeoCoordinate
    }

    var onActivate: ((Int) -> Void)?
    /// Koordinatın bu görünümdeki noktası (harita ile aynı koordinat düzlemi).
    var point: ((GeoCoordinate) -> CGPoint?)?

    var items: [Item] = [] {
        didSet {
            guard items != oldValue else { return }
            accessibilityElements = items.map(makeElement)
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
    }

    required init?(coder: NSCoder) {
        nil
    }

    /// Noktayı ortalayan, en küçük dokunma alanı boyutunda kare; nokta ekran dışındaysa `nil`.
    fileprivate func frame(for coordinate: GeoCoordinate) -> CGRect? {
        guard let center = point?(coordinate), bounds.contains(center) else { return nil }
        let side = Spacing.minTapTarget
        let rect = CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side)
        return UIAccessibility.convertToScreenCoordinates(rect, in: self)
    }

    private func makeElement(_ item: Item) -> UIAccessibilityElement {
        let element = Element(accessibilityContainer: self)
        element.coordinate = item.coordinate
        element.accessibilityLabel = item.label
        element.accessibilityTraits = .button
        element.accessibilityIdentifier = RouteAlternativesLayer.accessibilityIdentifier
        element.onActivate = { [weak self] in self?.onActivate?(item.index) }
        return element
    }

    private final class Element: UIAccessibilityElement {
        var onActivate: (() -> Void)?
        var coordinate: GeoCoordinate?

        override var accessibilityFrame: CGRect {
            get {
                guard let coordinate, let container = accessibilityContainer as? RouteAlternativesAccessibilityView
                else { return .zero }
                return container.frame(for: coordinate) ?? .zero
            }
            set { super.accessibilityFrame = newValue }
        }

        override var isAccessibilityElement: Bool {
            get { accessibilityFrame != .zero }
            set { super.isAccessibilityElement = newValue }
        }

        override func accessibilityActivate() -> Bool {
            onActivate?()
            return true
        }
    }
}
