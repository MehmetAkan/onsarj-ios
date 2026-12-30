import MapEngine
import OnsarjDomain
import SwiftUI

/// Araçta "Başlat"tan önce önizlenen planlar (`CPMapTemplate.showTripPreviews`): haritada tüm seçeneklerin çizgileri,
/// seçili olanın şarj durakları ve noktaları. Telefondaki plan sonucunun katmanıyla çizilir (`MapRoutePlan`); araç
/// ekranında balon yoktur, özet Apple'ın kartındadır. Haritaya dokunulmaz, işaretler dokunuş beklemez.
public struct CarPlayTripPreview: Equatable {
    public let plans: [RoutePlan]
    /// Kartta seçili seçenek; bilinmeyen kimlik verilirse ilk plan.
    public private(set) var selectedID: RoutePlan.ID?
    /// Plan kullanıcının konumundan başlıyor mu; başlıyorsa başlangıç işareti çizilmez (konum göstergesi vardır).
    public let startsAtCurrentLocation: Bool

    public init(plans: [RoutePlan], startsAtCurrentLocation: Bool) {
        self.plans = plans
        self.startsAtCurrentLocation = startsAtCurrentLocation
        selectedID = plans.first?.id
    }

    /// Kartta başka bir seçenek seçildi; listede olmayan kimlik yok sayılır.
    public mutating func select(_ id: RoutePlan.ID) {
        guard plans.contains(where: { $0.id == id }) else { return }
        selectedID = id
    }

    var selected: RoutePlan? {
        plans.first { $0.id == selectedID } ?? plans.first
    }

    /// Haritanın önizlemesi. `obscured` aracın kapalı alanıdır (gezinme çubuğu, yolculuk kartı); kamera rotayı
    /// bunun dışına sığdırır.
    func mapPreview(obscured: EdgeInsets) -> MapRoutePreview {
        let stops = selected?.stops ?? []
        return MapRoutePreview(
            geometry: [],
            markers: stops.compactMap(marker),
            obscuredBottom: obscured.bottom,
            obscuredTop: obscured.top,
            obscuredLeading: obscured.leading,
            obscuredTrailing: obscured.trailing,
            plan: MapRoutePlan(
                alternatives: plans.map { MapRoutePlan.Alternative(id: $0.id, geometry: $0.geometry, comparison: nil) },
                selectedID: selected?.id,
                balloons: [],
                chargeStops: stops.compactMap { stop in
                    stop.station.map { MapRoutePlan.ChargeStop(station: $0, coordinate: stop.coordinate) }
                })
        )
    }

    /// Başlangıç (konum değilse), ara durak ve hedef işaretleri; şarj durakları plan katmanında çizilir.
    private func marker(for stop: RoutePlanStop) -> MapRoutePreview.Marker? {
        switch stop.kind {
        case .origin:
            startsAtCurrentLocation ? nil : MapRoutePreview.Marker(coordinate: stop.coordinate, kind: .origin)
        case .waypoint: MapRoutePreview.Marker(coordinate: stop.coordinate, kind: .stop)
        case .destination: MapRoutePreview.Marker(coordinate: stop.coordinate, kind: .destination)
        case .charge: nil
        }
    }
}
