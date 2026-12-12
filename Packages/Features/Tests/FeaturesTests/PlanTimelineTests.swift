import DesignSystem
import Foundation
import OnsarjDomain
import Testing

@testable import RoutePlanningFeature

@Suite("Plan durak listesi: toplamlar, sıra, bacak satırı, yüzde rengi ve saat")
struct PlanTimelineTests {
    private static let turkish = Locale(identifier: "tr_TR")

    /// Gece yarısını geçen örnek plan: kalkış 16:09, Karaman 22:02, sonraki şarj 00:19 (Gün 2), hedef 06:30.
    private static let plan = PreviewTimelinePlan.plan

    private static var timeline: PlanTimeline {
        PlanTimeline(plan: plan)
    }

    private static func span(of kind: (RoutePlanStop.Kind) -> Bool) -> PlanTimeline.Span? {
        for case .stop(let item) in timeline.rows where kind(item.stop.kind) {
            return item.span
        }
        return nil
    }

    @Test("Ara durakta başlangıçtan toplam: bacaklar ve aradaki şarj süreleri, mesafe")
    func waypointSpanFromOrigin() throws {
        let span = try #require(Self.span { if case .waypoint = $0 { true } else { false } })
        // Bacaklar 111 + 161 + 1 dk, şarjlar 21 + 49 dk; mesafe 132 + 183 + 0,7 km.
        #expect(span.minutes == 343)
        #expect(abs(span.distanceKm - 315.7) < 0.001)
        #expect(span.reference == .origin)
    }

    @Test("Hedefte önceki ara duraktan toplam; ara durak yoksa başlangıçtan")
    func destinationSpan() throws {
        let span = try #require(Self.span { if case .destination = $0 { true } else { false } })
        // Bacaklar 137 + 148 + 158 dk, şarjlar 20 + 35 dk; mesafe 202 + 212 + 238 km.
        #expect(span.minutes == 498)
        #expect(span.distanceKm == 652)
        guard case .waypoint(let point) = span.reference else {
            Issue.record("Referans ara durak olmalı")
            return
        }
        #expect(point.displayName == "Karaman")
        #expect(PlanTimelineText.span(span, locale: Self.turkish).contains("Karaman"))

        let withoutWaypoint = Self.plan.stops.filter { if case .waypoint = $0.kind { false } else { true } }
        let direct = PlanTimeline.span(
            from: 0, to: withoutWaypoint.count - 1, in: withoutWaypoint, reference: .origin)
        #expect(direct?.reference == .origin)
    }

    @Test("Bir bacak eksikse toplam yazılmaz")
    func missingLegHasNoSpan() {
        var stops = Self.plan.stops
        let first = stops[0]
        stops[0] = RoutePlanStop(
            id: first.id, kind: first.kind, coordinate: first.coordinate, arrivalTime: nil,
            departureTime: first.departureTime, arrivalBatteryPercent: nil,
            departureBatteryPercent: first.departureBatteryPercent, charging: nil, legToNext: nil)
        #expect(PlanTimeline.span(from: 0, to: 3, in: stops, reference: .origin) == nil)
    }

    @Test("Sıra: duraklar ve aralarında bacaklar; gün ayracı ve gün eki yok")
    func rowOrder() {
        let ids = Self.timeline.rows.map(\.id)
        let stops = Self.plan.stops.map(\.id.rawValue)
        var expected = ["stop-\(stops[0])"]
        for id in stops.dropFirst() {
            expected += ["leg-\(id)", "stop-\(id)"]
        }
        #expect(ids == expected)
        let legs = Self.timeline.rows.compactMap { row -> PlanTimeline.Leg? in
            if case .leg(let leg) = row { leg } else { nil }
        }
        // Gece yarısını geçen bacak da yalnızca süre ve mesafedir.
        for leg in legs {
            let text = PlanTimelineText.leg(leg, locale: Self.turkish)
            #expect(text.contains("km") && !text.contains("Gün") && !text.contains("Day"))
        }
    }

    @Test("Yüzde rengi batarya bandından: ≤ %20 düşük, %21–50 orta, üstü yüksek")
    func batteryColorBand() {
        #expect(PlanSummaryCard.batteryColor(20) == Theme.batteryLow)
        #expect(PlanSummaryCard.batteryColor(21) == Theme.batteryMedium)
        #expect(PlanSummaryCard.batteryColor(50) == Theme.batteryMedium)
        #expect(PlanSummaryCard.batteryColor(51) == Theme.batteryHigh)
    }

    @Test("Saat iki basamaklı: Türkçe 00:30 ve 08:05; İngilizce dilin 12 saat kuralıyla 08:05 AM")
    func twoDigitHours() throws {
        let zone = try #require(TimeZone(identifier: "Europe/Istanbul"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let midnight = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 10, hour: 0, minute: 30)))
        let morning = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 12, day: 10, hour: 8, minute: 5)))
        let tr = Locale(identifier: "tr_TR")
        #expect(PlanTimelineText.time(midnight, locale: tr, timeZone: zone) == "00:30")
        #expect(PlanTimelineText.time(morning, locale: tr, timeZone: zone) == "08:05")
        let english = PlanTimelineText.time(morning, locale: Locale(identifier: "en_US"), timeZone: zone)
        #expect(english.hasPrefix("08:05") && english.hasSuffix("AM"))
    }
}
