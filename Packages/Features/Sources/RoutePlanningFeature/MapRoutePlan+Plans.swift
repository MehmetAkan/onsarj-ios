import Foundation
import MapEngine
import OnsarjDomain

extension MapRoutePlan {
    /// Planların haritadaki hali: tüm alternatiflerin çizgileri, seçili alternatifin balonları ve şarj durakları.
    /// Seçili olmayan alternatifler süre farkı ve avantajla karşılaştırma balonu taşır.
    init(
        plans: [RoutePlan],
        selectedID: RoutePlan.ID?,
        locale: Locale = .current,
        onAlternativeTapped: @escaping (RoutePlan.ID) -> Void,
        onChargeStopTapped: @escaping (Station) -> Void,
        onChargeStopLongPressed: @escaping (Station) -> Void = { _ in },
        stopEdit: StopEdit? = nil,
        stopFocus: StopFocus? = nil,
        onStopEditMarkerTapped: @escaping (Station.ID) -> Void = { _ in }
    ) {
        let selected = plans.first { $0.id == selectedID } ?? plans.first
        self.init(
            alternatives: plans.map { plan in
                Alternative(id: plan.id, geometry: plan.geometry, comparison: Self.comparison(of: plan, locale: locale))
            },
            selectedID: selected?.id,
            balloons: selected?.stops.compactMap { Self.balloon(for: $0, locale: locale) } ?? [],
            chargeStops: selected?.stops
                .compactMap { stop in
                    stop.station.map { ChargeStop(station: $0, coordinate: stop.coordinate) }
                } ?? [],
            onAlternativeTapped: onAlternativeTapped,
            onChargeStopTapped: onChargeStopTapped,
            onChargeStopLongPressed: onChargeStopLongPressed,
            stopEdit: stopEdit,
            stopFocus: stopFocus,
            onStopEditMarkerTapped: onStopEditMarkerTapped
        )
    }

    private static func comparison(of plan: RoutePlan, locale: Locale) -> Comparison? {
        guard let delta = plan.deltaMinutes else { return nil }
        return Comparison(
            delta: PlanFormat.delta(minutes: delta, locale: locale),
            advantage: plan.advantage,
            advantageText: plan.advantage.map { PlanFormat.advantage($0, locale: locale) }
        )
    }

    /// Şarj durağı: şimşekler ve şarj süresi. Ara durak ve hedef: varış yüzdesi. Başlangıçta balon yoktur.
    private static func balloon(for stop: RoutePlanStop, locale: Locale) -> Balloon? {
        switch stop.kind {
        case .origin:
            return nil
        case .charge(let station):
            guard let charging = stop.charging else { return nil }
            return Balloon(
                kind: .charge(charging.speed),
                text: PlanFormat.duration(minutes: charging.chargeMinutes, locale: locale),
                coordinate: stop.coordinate, stationID: station.id)
        case .waypoint:
            guard let percent = stop.arrivalBatteryPercent else { return nil }
            return Balloon(
                kind: .waypoint, text: PlanFormat.percent(percent, locale: locale), coordinate: stop.coordinate)
        case .destination:
            guard let percent = stop.arrivalBatteryPercent else { return nil }
            return Balloon(
                kind: .destination, text: PlanFormat.percent(percent, locale: locale), coordinate: stop.coordinate)
        }
    }
}
