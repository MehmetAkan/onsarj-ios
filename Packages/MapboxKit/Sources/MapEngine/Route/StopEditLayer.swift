import DesignSystem
import MapboxMaps
import OnsarjDomain
import SwiftUI
import UIKit

/// "Durağı düzenle" işaretleri: düzenlenen durak ve numaralı alternatifler (`MapRoutePlan.StopEdit`); "Haritada
/// plan" açıkken yalnızca seçili şarj durağı, düzenlenen durak işaretiyle ve seçili (`MapRoutePlan.StopFocus`). Stil
/// katmanıdır (GeoJSON kaynağı + sembol katmanı; CLAUDE.md 5.4). Her işaretin görseli türüne, müsaitliğine ve
/// seçimine göre bir kez çizilip stile eklenir; seçili işaret en üstte durur (`symbol-sort-key`).
///
/// Katman plan katmanlarının üstüne, istasyon pinlerinin ve konum noktasının altına eklenir. Bir işarete
/// dokununca `onTap` istasyonun kimliğiyle çağrılır.
@MainActor
final class StopEditLayer {
    var onTap: ((Station.ID) -> Void)?

    private enum ID {
        static let source = "onsarj-stop-edit"
        static let layer = "onsarj-stop-edit-layer"
        static let imagePrefix = "onsarj-stop-edit-"
    }

    private enum Property {
        static let image = RouteLayerSupport.imageProperty
        static let stationID = "stationID"
        static let sortKey = "sortKey"
    }

    private weak var mapView: MapboxMaps.MapView?
    private let displayScale: CGFloat
    private var stopEdit: MapRoutePlan.StopEdit?
    private var focus: MapRoutePlan.StopFocus?
    private var cancelables: [AnyCancelable] = []

    init(mapView: MapboxMaps.MapView, displayScale: CGFloat) {
        self.mapView = mapView
        self.displayScale = displayScale
        mapView.mapboxMap.onStyleLoaded.observe { [weak self] _ in self?.install() }.store(in: &cancelables)
        cancelables.append(
            AnyCancelable(
                mapView.mapboxMap.addInteraction(
                    TapInteraction(.layer(ID.layer)) { [weak self] feature, _ in
                        guard case .string(let id)? = feature.properties[Property.stationID] else { return false }
                        self?.onTap?(Station.ID(id))
                        return true
                    }
                )))
    }

    /// İşaretleri haritaya verir; "Durağı düzenle" varsa o, yoksa "Haritada plan"ın seçili şarj durağı çizilir.
    /// İkisi de `nil` ise katman boşalır.
    func update(_ stopEdit: MapRoutePlan.StopEdit?, focus: MapRoutePlan.StopFocus?) {
        guard stopEdit != self.stopEdit || focus != self.focus else { return }
        self.stopEdit = stopEdit
        self.focus = focus
        pushData()
    }

    /// Stil her yüklendiğinde (tema ve harita türü değişimi dahil) kaynak ve katman yeniden kurulur.
    private func install() {
        guard let map = mapView?.mapboxMap, !map.sourceExists(withId: ID.source) else { return }
        RouteLayerSupport.addEmptySources([ID.source], to: map)
        var layer = SymbolLayer(id: ID.layer, source: ID.source)
        layer.iconImage = .expression(Exp(.get) { Property.image })
        layer.iconAllowOverlap = .constant(true)
        layer.iconIgnorePlacement = .constant(true)
        layer.iconEmissiveStrength = .constant(1)
        layer.symbolSortKey = .expression(Exp(.get) { Property.sortKey })
        try? map.addLayer(layer, layerPosition: RouteLayerSupport.topPosition(in: map))
        pushData()
    }

    private func pushData() {
        guard let map = mapView?.mapboxMap, map.sourceExists(withId: ID.source) else { return }
        var features: [Feature] = []
        if let stopEdit {
            features.append(
                contentsOf: stopEdit.alternatives.enumerated()
                    .compactMap { index, marker in
                        feature(
                            marker, kind: .alternative(number: index + 1), selected: stopEdit.selectedStationID, in: map
                        )
                    })
            if let current = feature(stopEdit.current, kind: .current, selected: stopEdit.selectedStationID, in: map) {
                features.append(current)
            }
        } else if let marker = focus?.selected,
            let selected = feature(marker, kind: .current, selected: marker.stationID, in: map)
        {
            features.append(selected)
        }
        map.updateGeoJSONSource(withId: ID.source, geoJSON: .featureCollection(FeatureCollection(features: features)))
    }

    private func feature(
        _ marker: MapRoutePlan.StopEdit.Marker,
        kind: StopEditMarkerView.Kind,
        selected: Station.ID?,
        in map: MapboxMap
    ) -> Feature? {
        let isSelected = marker.stationID == selected
        guard let image = image(kind: kind, availability: marker.availability, isSelected: isSelected, in: map)
        else { return nil }
        var feature = Feature(geometry: Point(RouteLayerSupport.location(marker.coordinate)))
        feature.properties = [
            Property.image: .string(image),
            Property.stationID: .string(marker.stationID.rawValue),
            Property.sortKey: .number(isSelected ? 2 : kind == .current ? 1 : 0),
        ]
        return feature
    }

    /// İşaretin görsel adı; görsel stilde yoksa çizilip eklenir.
    private func image(
        kind: StopEditMarkerView.Kind, availability: StationAvailability, isSelected: Bool, in map: MapboxMap
    ) -> String? {
        let kindName =
            switch kind {
            case .current: "current"
            case .alternative(let number): "alternative-\(number)"
            }
        let name = "\(ID.imagePrefix)\(kindName)-\(availability.rawValue)-\(isSelected ? "selected" : "plain")"
        if !map.imageExists(withId: name) {
            let view = StopEditMarkerView(kind: kind, availability: availability, isSelected: isSelected)
            guard let image = RouteLayerSupport.render(view, displayScale: displayScale) else { return nil }
            try? map.addImage(image, id: name)
        }
        return name
    }
}
