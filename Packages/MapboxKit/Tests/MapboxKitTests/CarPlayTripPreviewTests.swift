import OnsarjDomain
import SwiftUI
import Testing

@testable import CarPlayKit

/// Araçta "Başlat"tan önceki önizleme: tüm seçeneklerin çizgileri, seçili plan, işaretler ve kapalı alan.
@MainActor
struct CarPlayTripPreviewTests {
    private static let origin = GeoCoordinate(latitude: 36.88, longitude: 30.70)
    private static let via = GeoCoordinate(latitude: 37.20, longitude: 31.20)
    private static let target = GeoCoordinate(latitude: 37.87, longitude: 32.48)

    @Test func firstPlanIsSelectedAndUnknownSelectionIsIgnored() {
        var preview = CarPlayTripPreview(plans: [Self.plan("a"), Self.plan("b")], startsAtCurrentLocation: true)
        #expect(preview.selectedID == RoutePlan.ID("a"))
        preview.select(RoutePlan.ID("b"))
        #expect(preview.selectedID == RoutePlan.ID("b"))
        preview.select(RoutePlan.ID("z"))
        #expect(preview.selectedID == RoutePlan.ID("b"))
    }

    @Test func mapPreviewDrawsAllAlternativesWithSelectionAndObscuredArea() {
        var preview = CarPlayTripPreview(plans: [Self.plan("a"), Self.plan("b")], startsAtCurrentLocation: true)
        preview.select(RoutePlan.ID("b"))
        let map = preview.mapPreview(obscured: EdgeInsets(top: 40, leading: 300, bottom: 10, trailing: 60))
        #expect(map.plan?.alternatives.map(\.id) == [RoutePlan.ID("a"), RoutePlan.ID("b")])
        #expect(map.plan?.selectedID == RoutePlan.ID("b"))
        #expect(map.plan?.balloons.isEmpty == true)
        #expect(map.geometry.isEmpty)
        #expect(map.obscuredTop == 40)
        #expect(map.obscuredLeading == 300)
        #expect(map.obscuredBottom == 10)
        #expect(map.obscuredTrailing == 60)
    }

    @Test func originMarkerOnlyWhenPlanDoesNotStartAtCurrentLocation() {
        let fromHere = CarPlayTripPreview(plans: [Self.plan("a")], startsAtCurrentLocation: true)
        #expect(fromHere.mapPreview(obscured: EdgeInsets()).markers.map(\.kind) == [.stop, .destination])
        let fromPlace = CarPlayTripPreview(plans: [Self.plan("a")], startsAtCurrentLocation: false)
        #expect(fromPlace.mapPreview(obscured: EdgeInsets()).markers.map(\.kind) == [.origin, .stop, .destination])
    }

    private static func plan(_ id: String) -> RoutePlan {
        let place = RoutePoint(kind: .place(name: "Konya", subtitle: nil, coordinate: target))
        return RoutePlan(
            id: RoutePlan.ID(id), label: .recommended, totalDurationMinutes: 180, drivingMinutes: 160,
            chargingMinutes: 20, distanceKm: 300, energyKwh: 50, geometry: [origin, via, target], deltaMinutes: nil,
            advantage: nil,
            stops: [
                stop("o", .origin, origin, battery: nil),
                stop("w", .waypoint(place), via, battery: 60),
                stop("d", .destination(place), target, battery: 23),
            ])
    }

    private static func stop(
        _ id: String, _ kind: RoutePlanStop.Kind, _ coordinate: GeoCoordinate, battery: Int?
    ) -> RoutePlanStop {
        RoutePlanStop(
            id: RoutePlanStop.ID(id), kind: kind, coordinate: coordinate, arrivalTime: nil, departureTime: nil,
            arrivalBatteryPercent: battery, departureBatteryPercent: nil, charging: nil, legToNext: nil)
    }
}
