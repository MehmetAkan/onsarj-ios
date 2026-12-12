import Foundation
import OnsarjDomain

/// Plan sonucunun durak listesi (büyük kademe): `RoutePlan.stops` sırasıyla duraklar, aralarında bacaklar. Yalnızca
/// hesap yapar; görünüm `PlanTimelineView`'dadır. Gün bilgisi gösterilmez (proje sahibinin kararı, 2026-12-10).
///
/// - **Bacak:** önceki durağın `legToNext`'i (süre ve mesafe).
/// - **Toplam:** ara durakta başlangıçtan, hedefte önceki ara duraktan (yoksa başlangıçtan) o durağa kadar
///   süre (bacaklar ve aradaki şarj süreleri) ve mesafe.
struct PlanTimeline: Equatable {
    enum Row: Equatable, Identifiable {
        case leg(Leg)
        case stop(Stop)

        var id: String {
            switch self {
            case .leg(let leg): "leg-\(leg.toStopID.rawValue)"
            case .stop(let stop): "stop-\(stop.stop.id.rawValue)"
            }
        }
    }

    /// İki durak arasındaki yol.
    struct Leg: Equatable {
        let durationMinutes: Int
        let distanceKm: Double
        let toStopID: RoutePlanStop.ID
    }

    /// Bir durak.
    struct Stop: Equatable {
        let stop: RoutePlanStop
        /// Ara durakta ve hedefte, referanstan bu durağa toplam; diğerlerinde veya bacak eksikse `nil`.
        let span: Span?
    }

    /// Bir referans noktasından durağa toplam süre ve mesafe.
    struct Span: Equatable {
        enum Reference: Equatable {
            case origin
            /// Önceki ara durak.
            case waypoint(RoutePoint)
        }

        let minutes: Int
        let distanceKm: Double
        let reference: Reference
    }

    let rows: [Row]

    init(plan: RoutePlan) {
        var rows: [Row] = []
        var lastWaypoint: Int?
        for (index, stop) in plan.stops.enumerated() {
            if index > 0, let leg = plan.stops[index - 1].legToNext {
                rows.append(
                    .leg(Leg(durationMinutes: leg.durationMinutes, distanceKm: leg.distanceKm, toStopID: stop.id)))
            }
            rows.append(.stop(Stop(stop: stop, span: Self.span(to: index, in: plan.stops, lastWaypoint: lastWaypoint))))
            if case .waypoint = stop.kind { lastWaypoint = index }
        }
        self.rows = rows
    }

    /// Ara durakta başlangıçtan, hedefte önceki ara duraktan (yoksa başlangıçtan) toplam; diğerlerinde `nil`.
    private static func span(to index: Int, in stops: [RoutePlanStop], lastWaypoint: Int?) -> Span? {
        switch stops[index].kind {
        case .waypoint:
            return span(from: 0, to: index, in: stops, reference: .origin)
        case .destination:
            guard let lastWaypoint, case .waypoint(let point) = stops[lastWaypoint].kind else {
                return span(from: 0, to: index, in: stops, reference: .origin)
            }
            return span(from: lastWaypoint, to: index, in: stops, reference: .waypoint(point))
        case .origin, .charge:
            return nil
        }
    }

    /// `start` durağından `end` durağına: aradaki bacaklar ve aradaki şarj durakları. Bir bacak eksikse `nil`.
    static func span(from start: Int, to end: Int, in stops: [RoutePlanStop], reference: Span.Reference) -> Span? {
        guard start < end, stops.indices.contains(start), stops.indices.contains(end) else { return nil }
        var minutes = 0
        var distance = 0.0
        for index in start..<end {
            guard let leg = stops[index].legToNext else { return nil }
            minutes += leg.durationMinutes
            distance += leg.distanceKm
            if index > start { minutes += stops[index].charging?.chargeMinutes ?? 0 }
        }
        return Span(minutes: minutes, distanceKm: distance, reference: reference)
    }
}
