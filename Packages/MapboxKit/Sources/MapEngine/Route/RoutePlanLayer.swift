import DesignSystem
import MapboxMaps
import OnsarjDomain
import SwiftUI
import UIKit

/// Haritadaki plan sonucu: alternatif çizgileri, seçili rota, şarj durağı noktaları ve balonlar. Hepsi stil
/// katmanıdır (GeoJSON kaynağı + çizgi ve sembol katmanları); görünüm olarak çizilmez (CLAUDE.md 5.4).
///
/// **Katman sırası** (aşağıdan yukarı): diğer alternatifler (açık mavi, ince) → dokunma şeridi (görünmez, geniş)
/// → seçili rotanın çerçevesi → seçili rota (koyu mavi) → [ön rota katmanları, `RouteLayer`] → şarj durağı
/// noktaları → balonlar → hedef balonu → [istasyon pinleri, konum noktası]. Çizgiler ön rotanın altına
/// (`RouteLayer.lowestLayerID`), noktalar ve balonlar istasyon pinlerinin altına eklenir.
///
/// **Balonlar:** her balonun görseli metnine göre bir kez çizilir ve stile eklenir. Durak ve karşılaştırma
/// balonları çakışınca Mapbox'ın yerleşim kuralıyla gizlenir (`icon-allow-overlap: false`); hedef balonu kendi
/// katmanında, üstte ve çakışmaya izinli durur, her zaman görünür ve diğerleri ondan kaçar.
///
/// **Dokunma:** seçili olmayan alternatifin çizgisine (geniş görünmez şerit) veya karşılaştırma balonuna dokununca
/// `onAlternativeTapped`; şarj durağı noktasına veya balonuna dokununca `onChargeStopTapped`.
@MainActor
final class RoutePlanLayer {
    var onAlternativeTapped: ((RoutePlan.ID) -> Void)?
    var onChargeStopTapped: ((Station) -> Void)?

    private enum ID {
        static let puck = "puck"
        static let alternativesSource = "onsarj-plan-alternatives"
        static let selectedSource = "onsarj-plan-selected"
        static let chargeStopsSource = "onsarj-plan-charge-stops"
        static let balloonsSource = "onsarj-plan-balloons"
        static let destinationSource = "onsarj-plan-destination"
        static let alternatives = "onsarj-plan-alternatives-layer"
        static let alternativesHit = "onsarj-plan-alternatives-hit"
        static let selectedCasing = "onsarj-plan-selected-casing"
        static let selected = "onsarj-plan-selected-layer"
        static let chargeStops = "onsarj-plan-charge-stops-layer"
        static let balloons = "onsarj-plan-balloons-layer"
        static let destination = "onsarj-plan-destination-layer"
        static let chargeStopImage = "onsarj-plan-charge-stop"
        static let balloonPrefix = "onsarj-plan-balloon-"
    }

    private enum Property {
        static let image = "image"
        static let planID = "planID"
        static let stationID = "stationID"
    }

    /// Çizgilerin kalınlığı (pt).
    enum Metrics {
        static let alternativeWidth: Double = 4
        static let selectedWidth: Double = 6
        static let selectedCasingWidth: Double = 9
        /// Alternatif çizgisinin dokunma şeridi: ince çizgiye parmakla dokunulabilsin.
        static let hitWidth: Double = Double(Spacing.minTapTarget) / 2
        /// Görünmez şeridin opaklığı; sıfır olursa Mapbox dokunmayı bulamayabilir.
        static let hitOpacity: Double = 0.01
    }

    private weak var mapView: MapboxMaps.MapView?
    private let displayScale: CGFloat
    private var plan: MapRoutePlan?
    private var colorScheme: ColorScheme = .light
    private var stationsByID: [String: Station] = [:]
    private var cancelables: [AnyCancelable] = []

    init(mapView: MapboxMaps.MapView, displayScale: CGFloat) {
        self.mapView = mapView
        self.displayScale = displayScale
        mapView.mapboxMap.onStyleLoaded.observe { [weak self] _ in self?.install() }.store(in: &cancelables)
        addInteractions(to: mapView.mapboxMap)
    }

    /// Planı haritaya verir; `nil` ise plan katmanları boşalır.
    func update(_ plan: MapRoutePlan?, colorScheme: ColorScheme) {
        if colorScheme != self.colorScheme {
            self.colorScheme = colorScheme
            applyColors()
        }
        guard plan != self.plan else { return }
        self.plan = plan
        pushData()
    }

    // MARK: - Stil

    /// Stil her yüklendiğinde (tema ve harita türü değişimi dahil) kaynaklar ve katmanlar yeniden kurulur.
    private func install() {
        guard let map = mapView?.mapboxMap, !map.sourceExists(withId: ID.alternativesSource) else { return }
        let sources = [
            ID.alternativesSource, ID.selectedSource, ID.chargeStopsSource, ID.balloonsSource, ID.destinationSource,
        ]
        for id in sources {
            var source = GeoJSONSource(id: id)
            source.data = .featureCollection(FeatureCollection(features: []))
            try? map.addSource(source)
        }
        if let image = render(ChargeStopMarkerView()) {
            try? map.addImage(image, id: ID.chargeStopImage)
        }
        let linePosition: LayerPosition? =
            map.layerExists(withId: RouteLayer.lowestLayerID) ? .below(RouteLayer.lowestLayerID) : topPosition(in: map)
        for layer in [
            lineLayer(id: ID.alternatives, source: ID.alternativesSource, width: Metrics.alternativeWidth),
            hitLayer(),
            lineLayer(id: ID.selectedCasing, source: ID.selectedSource, width: Metrics.selectedCasingWidth),
            lineLayer(id: ID.selected, source: ID.selectedSource, width: Metrics.selectedWidth),
        ] {
            try? map.addLayer(layer, layerPosition: linePosition)
        }
        for layer in [
            chargeStopLayer(), balloonLayer(id: ID.balloons, source: ID.balloonsSource, overlaps: false),
            balloonLayer(id: ID.destination, source: ID.destinationSource, overlaps: true),
        ] {
            try? map.addLayer(layer, layerPosition: topPosition(in: map))
        }
        applyColors()
        pushData()
    }

    /// İstasyon pinlerinin altı; pinler yoksa konum noktasının altı, o da yoksa en üst.
    private func topPosition(in map: MapboxMap) -> LayerPosition? {
        if map.layerExists(withId: StationLayer.lowestLayerID) { return .below(StationLayer.lowestLayerID) }
        return map.layerExists(withId: ID.puck) ? .below(ID.puck) : nil
    }

    private func lineLayer(id: String, source: String, width: Double) -> LineLayer {
        var layer = LineLayer(id: id, source: source)
        layer.lineWidth = .constant(width)
        layer.lineJoin = .constant(.round)
        layer.lineCap = .constant(.round)
        layer.lineEmissiveStrength = .constant(1)
        return layer
    }

    private func hitLayer() -> LineLayer {
        var layer = lineLayer(id: ID.alternativesHit, source: ID.alternativesSource, width: Metrics.hitWidth)
        layer.lineOpacity = .constant(Metrics.hitOpacity)
        return layer
    }

    private func chargeStopLayer() -> SymbolLayer {
        var layer = SymbolLayer(id: ID.chargeStops, source: ID.chargeStopsSource)
        layer.iconImage = .constant(.name(ID.chargeStopImage))
        layer.iconAllowOverlap = .constant(true)
        layer.iconIgnorePlacement = .constant(true)
        layer.iconEmissiveStrength = .constant(1)
        return layer
    }

    /// Balon katmanı: görsel alt kenarından noktaya bağlanır, kutu boşluğu kadar aşağı kayar (okun ucu noktada).
    private func balloonLayer(id: String, source: String, overlaps: Bool) -> SymbolLayer {
        var layer = SymbolLayer(id: id, source: source)
        layer.iconImage = .expression(Exp(.get) { Property.image })
        layer.iconAnchor = .constant(.bottom)
        layer.iconOffset = .constant([0, Double(RouteBalloonView.Metrics.boxPadding)])
        layer.iconAllowOverlap = .constant(overlaps)
        layer.iconIgnorePlacement = .constant(false)
        layer.iconEmissiveStrength = .constant(1)
        return layer
    }

    /// Çizgi renkleri temaya göre çözülür. Diğer alternatifler ön rotanın açık mavisidir (`routeEstimate`).
    private func applyColors() {
        guard let map = mapView?.mapboxMap else { return }
        let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
        let color = { (color: Color) in StyleColor(UIColor(color).resolvedColor(with: traits)) }
        let colors = [
            (ID.alternatives, color(Theme.routeEstimate)), (ID.alternativesHit, color(Theme.routeEstimate)),
            (ID.selectedCasing, color(Theme.routePlannedCasing)), (ID.selected, color(Theme.routePlanned)),
        ]
        for (id, value) in colors {
            try? map.updateLayer(withId: id, type: LineLayer.self) { $0.lineColor = .constant(value) }
        }
    }

    // MARK: - Veri

    private func pushData() {
        guard let map = mapView?.mapboxMap, map.sourceExists(withId: ID.alternativesSource) else { return }
        let alternatives = plan?.alternatives ?? []
        let selected = alternatives.filter { $0.id == plan?.selectedID }
        let others = alternatives.filter { $0.id != plan?.selectedID }
        stationsByID = Dictionary((plan?.chargeStops ?? []).map { ($0.station.id.rawValue, $0.station) }) { first, _ in
            first
        }
        update(map, ID.alternativesSource, others.compactMap(lineFeature))
        update(map, ID.selectedSource, selected.compactMap(lineFeature))
        update(map, ID.chargeStopsSource, (plan?.chargeStops ?? []).map(chargeStopFeature))
        let stopBalloons = (plan?.balloons ?? []).filter { $0.kind != .destination }
        let comparisons = others.compactMap(comparisonFeature)
        update(map, ID.balloonsSource, stopBalloons.compactMap { balloonFeature($0, in: map) } + comparisons)
        let destination = (plan?.balloons ?? []).filter { $0.kind == .destination }
        update(map, ID.destinationSource, destination.compactMap { balloonFeature($0, in: map) })
    }

    private func update(_ map: MapboxMap, _ source: String, _ features: [Feature]) {
        map.updateGeoJSONSource(withId: source, geoJSON: .featureCollection(FeatureCollection(features: features)))
    }

    private func lineFeature(_ alternative: MapRoutePlan.Alternative) -> Feature? {
        guard alternative.geometry.count >= 2 else { return nil }
        var feature = Feature(geometry: LineString(alternative.geometry.map(Self.location)))
        feature.properties = [Property.planID: .string(alternative.id.rawValue)]
        return feature
    }

    private func chargeStopFeature(_ stop: MapRoutePlan.ChargeStop) -> Feature {
        var feature = Feature(geometry: Point(Self.location(stop.coordinate)))
        feature.properties = [Property.stationID: .string(stop.station.id.rawValue)]
        return feature
    }

    private func balloonFeature(_ balloon: MapRoutePlan.Balloon, in map: MapboxMap) -> Feature? {
        guard let image = image(for: .stop(balloon.kind, text: balloon.text), in: map) else { return nil }
        var feature = Feature(geometry: Point(Self.location(balloon.coordinate)))
        feature.properties = [Property.image: .string(image)]
        if let stationID = balloon.stationID {
            feature.properties?[Property.stationID] = .string(stationID.rawValue)
        }
        return feature
    }

    /// Karşılaştırma balonu alternatif çizgisinin ortasına konur.
    private func comparisonFeature(_ alternative: MapRoutePlan.Alternative) -> Feature? {
        guard let map = mapView?.mapboxMap, let comparison = alternative.comparison,
            let midpoint = RouteLayer.midpoint(of: alternative.geometry),
            let image = image(for: .comparison(comparison), in: map)
        else { return nil }
        var feature = Feature(geometry: Point(Self.location(midpoint)))
        feature.properties = [Property.image: .string(image), Property.planID: .string(alternative.id.rawValue)]
        return feature
    }

    /// Balonun görsel adı; görsel stilde yoksa çizilip eklenir. Ad içerikten türetilir.
    private func image(for content: RouteBalloonView.Content, in map: MapboxMap) -> String? {
        let name =
            ID.balloonPrefix
            + String(describing: content).unicodeScalars.map { String($0.value, radix: 16) }
            .joined(separator: "-")
        if !map.imageExists(withId: name) {
            guard let image = render(RouteBalloonView(content: content)) else { return nil }
            try? map.addImage(image, id: name)
        }
        return name
    }

    // MARK: - Dokunma

    private func addInteractions(to map: MapboxMap) {
        for layer in [ID.chargeStops, ID.balloons] {
            cancelables.append(
                AnyCancelable(
                    map.addInteraction(
                        TapInteraction(.layer(layer)) { [weak self] feature, _ in
                            self?.handleTap(on: feature.properties) ?? false
                        }
                    )))
        }
        cancelables.append(
            AnyCancelable(
                map.addInteraction(
                    TapInteraction(.layer(ID.alternativesHit)) { [weak self] feature, _ in
                        self?.handleTap(on: feature.properties) ?? false
                    }
                )))
    }

    /// Önce şarj durağı, sonra alternatif; tanınmayan özellik dokunmayı tüketmez.
    private func handleTap(on properties: JSONObject) -> Bool {
        if case .string(let id)? = properties[Property.stationID], let station = stationsByID[id] {
            onChargeStopTapped?(station)
            return true
        }
        if case .string(let id)? = properties[Property.planID] {
            onAlternativeTapped?(RoutePlan.ID(id))
            return true
        }
        return false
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
