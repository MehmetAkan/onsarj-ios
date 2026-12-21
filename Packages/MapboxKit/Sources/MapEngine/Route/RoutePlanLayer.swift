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
/// `onAlternativeTapped`; şarj durağı noktasına veya balonuna dokununca `onChargeStopTapped`, uzun basınca
/// `onChargeStopLongPressed` (Mapbox `LongPressInteraction`; kısa dokunma ayrı kalır).
///
/// **Durağı düzenle** (`MapRoutePlan.stopEdit`): seçili rota kalır; diğer alternatiflerin çizgileri ve
/// karşılaştırma balonları gizlenir, şarj durağı noktaları ve balonlar sönükleşir. İşaretleri `StopEditLayer` çizer.
///
/// **Haritada plan** (`MapRoutePlan.stopFocus`): diğer alternatifler ve karşılaştırma balonları yine gizlenir; durak
/// noktaları ve balonlar tam opak ve dokunmaya açık kalır. Seçili şarj durağının işaretini `StopEditLayer` çizer.
@MainActor
final class RoutePlanLayer {
    var onAlternativeTapped: ((RoutePlan.ID) -> Void)?
    var onChargeStopTapped: ((Station) -> Void)?
    var onChargeStopLongPressed: ((Station) -> Void)?

    private enum ID {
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
    }

    private enum Property {
        static let image = RouteLayerSupport.imageProperty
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
        /// "Durağı düzenle" açıkken durak noktalarının ve balonların opaklığı.
        static let dimmedOpacity: Double = 0.35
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
        RouteLayerSupport.addEmptySources(
            [ID.alternativesSource, ID.selectedSource, ID.chargeStopsSource, ID.balloonsSource, ID.destinationSource],
            to: map)
        if let image = RouteLayerSupport.render(ChargeStopMarkerView(), displayScale: displayScale) {
            try? map.addImage(image, id: ID.chargeStopImage)
        }
        let linePosition: LayerPosition? =
            map.layerExists(withId: RouteLayer.lowestLayerID)
            ? .below(RouteLayer.lowestLayerID) : RouteLayerSupport.topPosition(in: map)
        for layer in [
            RouteLayerSupport.lineLayer(
                id: ID.alternatives, source: ID.alternativesSource, width: Metrics.alternativeWidth),
            hitLayer(),
            RouteLayerSupport.lineLayer(
                id: ID.selectedCasing, source: ID.selectedSource, width: Metrics.selectedCasingWidth),
            RouteLayerSupport.lineLayer(id: ID.selected, source: ID.selectedSource, width: Metrics.selectedWidth),
        ] {
            try? map.addLayer(layer, layerPosition: linePosition)
        }
        try? map.addLayer(chargeStopLayer(), layerPosition: RouteLayerSupport.topPosition(in: map))
        // Balonlar istasyon pinlerinin üstünde. Her katman pinlerin hemen üstüne eklendiği için hedef balonu önce
        // eklenir; böylece diğer balonların üstünde kalır.
        for layer in [
            RouteLayerSupport.balloonLayer(id: ID.destination, source: ID.destinationSource, overlaps: true),
            RouteLayerSupport.balloonLayer(id: ID.balloons, source: ID.balloonsSource, overlaps: false),
        ] {
            try? map.addLayer(layer, layerPosition: RouteLayerSupport.balloonPosition(in: map))
        }
        applyColors()
        pushData()
    }

    private func hitLayer() -> LineLayer {
        var layer = RouteLayerSupport.lineLayer(
            id: ID.alternativesHit, source: ID.alternativesSource, width: Metrics.hitWidth)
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

    /// Çizgi renkleri temaya göre çözülür. Diğer alternatifler ön rotanın açık mavisidir (`routeEstimate`).
    private func applyColors() {
        guard let map = mapView?.mapboxMap else { return }
        let color = { (color: Color) in RouteLayerSupport.styleColor(color, self.colorScheme) }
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
        let isEditing = plan?.stopEdit != nil
        let hidesOthers = isEditing || plan?.stopFocus != nil
        applyDimming(isEditing, in: map)
        update(map, ID.alternativesSource, hidesOthers ? [] : others.compactMap(lineFeature))
        update(map, ID.selectedSource, selected.compactMap(lineFeature))
        update(map, ID.chargeStopsSource, (plan?.chargeStops ?? []).map(chargeStopFeature))
        let stopBalloons = (plan?.balloons ?? []).filter { $0.kind != .destination }
        let comparisons = hidesOthers ? [] : others.compactMap(comparisonFeature)
        update(map, ID.balloonsSource, stopBalloons.compactMap { balloonFeature($0, in: map) } + comparisons)
        let destination = (plan?.balloons ?? []).filter { $0.kind == .destination }
        update(map, ID.destinationSource, destination.compactMap { balloonFeature($0, in: map) })
    }

    /// Durak noktaları ve balonlar "Durağı düzenle" açıkken sönük, değilse tam opak.
    private func applyDimming(_ isDimmed: Bool, in map: MapboxMap) {
        let opacity = isDimmed ? Metrics.dimmedOpacity : 1
        for id in [ID.chargeStops, ID.balloons, ID.destination] {
            try? map.updateLayer(withId: id, type: SymbolLayer.self) { $0.iconOpacity = .constant(opacity) }
        }
    }

    private func update(_ map: MapboxMap, _ source: String, _ features: [Feature]) {
        map.updateGeoJSONSource(withId: source, geoJSON: .featureCollection(FeatureCollection(features: features)))
    }

    private func lineFeature(_ alternative: MapRoutePlan.Alternative) -> Feature? {
        guard alternative.geometry.count >= 2 else { return nil }
        var feature = Feature(geometry: LineString(alternative.geometry.map(RouteLayerSupport.location)))
        feature.properties = [Property.planID: .string(alternative.id.rawValue)]
        return feature
    }

    private func chargeStopFeature(_ stop: MapRoutePlan.ChargeStop) -> Feature {
        var feature = Feature(geometry: Point(RouteLayerSupport.location(stop.coordinate)))
        feature.properties = [Property.stationID: .string(stop.station.id.rawValue)]
        return feature
    }

    private func balloonFeature(_ balloon: MapRoutePlan.Balloon, in map: MapboxMap) -> Feature? {
        guard
            let image = RouteLayerSupport.balloonImage(
                for: .stop(balloon.kind, text: balloon.text), in: map, displayScale: displayScale)
        else { return nil }
        var feature = Feature(geometry: Point(RouteLayerSupport.location(balloon.coordinate)))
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
            let image = RouteLayerSupport.balloonImage(
                for: .comparison(comparison), in: map, displayScale: displayScale)
        else { return nil }
        var feature = Feature(geometry: Point(RouteLayerSupport.location(midpoint)))
        feature.properties = [Property.image: .string(image), Property.planID: .string(alternative.id.rawValue)]
        return feature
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
            cancelables.append(
                AnyCancelable(
                    map.addInteraction(
                        LongPressInteraction(.layer(layer)) { [weak self] feature, _ in
                            self?.handleLongPress(on: feature.properties) ?? false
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

    /// Yalnızca şarj durağı; tanınmayan özellik (karşılaştırma balonu) basmayı tüketmez.
    private func handleLongPress(on properties: JSONObject) -> Bool {
        guard plan?.stopEdit == nil, case .string(let id)? = properties[Property.stationID],
            let station = stationsByID[id]
        else {
            return false
        }
        onChargeStopLongPressed?(station)
        return true
    }

    /// Önce şarj durağı, sonra alternatif; tanınmayan özellik dokunmayı tüketmez. "Durağı düzenle" açıkken sönük
    /// duraklar dokunmayı almaz (işaretler `StopEditLayer`'dadır).
    private func handleTap(on properties: JSONObject) -> Bool {
        guard plan?.stopEdit == nil else { return false }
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
}
