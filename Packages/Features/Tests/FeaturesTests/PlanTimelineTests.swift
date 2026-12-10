import DesignSystem
import Foundation
import OnsarjDomain
import Testing

@testable import RoutePlanningFeature

@Suite("Plan durak listesi: toplamlar, gün ayracı, bacak satırı ve yüzde rengi")
struct PlanTimelineTests {
    private static let turkish = Locale(identifier: "tr_TR")

    /// Gece yarısını geçen örnek plan: kalkış 16:09, Karaman 22:02, sonraki şarj 00:19 (Gün 2), hedef 06:30.
    private static let plan = PreviewTimelinePlan.plan

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = PreviewTimelinePlan.timeZone
        return calendar
    }

    private static var timeline: PlanTimeline {
        PlanTimeline(plan: plan, calendar: calendar)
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

    @Test("Gün ayracı gece yarısından sonraki ilk durağın bacağından önce gelir, bir kez")
    func dayHeaderPlacement() throws {
        let ids = Self.timeline.rows.map(\.id)
        let header = try #require(ids.firstIndex(of: "day-1"))
        #expect(ids[header - 1] == "stop-w")
        #expect(ids[header + 1] == "leg-c3")
        #expect(ids[header + 2] == "stop-c3")
        #expect(ids.filter { $0.hasPrefix("day-") } == ["day-1"])
        // "Gün 2" (Türkçe) ya da "Day 2": gün 0'dan sayılır, 1 sonrası gündür.
        #expect(PlanTimelineText.day(1, locale: Self.turkish).hasSuffix("2"))
    }

    @Test("Ertesi güne düşen bacağın satırına '· Gün 2' eklenir, ilk gündekine eklenmez")
    func legDaySuffix() {
        let legs = Self.timeline.rows.compactMap { row -> PlanTimeline.Leg? in
            if case .leg(let leg) = row { leg } else { nil }
        }
        #expect(legs.map(\.dayIndex) == [0, 0, 0, 1, 1, 1])
        for leg in legs {
            let text = PlanTimelineText.leg(leg, locale: Self.turkish)
            let base = PlanTimelineText.leg(
                PlanTimeline.Leg(
                    durationMinutes: leg.durationMinutes, distanceKm: leg.distanceKm, dayIndex: 0,
                    toStopID: leg.toStopID),
                locale: Self.turkish)
            if leg.dayIndex == 0 {
                #expect(text == base)
            } else {
                // Aynı satır, sonunda "· Gün 2".
                #expect(text.hasPrefix(base) && text != base && text.hasSuffix("2"))
            }
        }
    }

    @Test("Yüzde rengi batarya bandından: ≤ %20 düşük, %21–50 orta, üstü yüksek")
    func batteryColorBand() {
        #expect(PlanSummaryCard.batteryColor(20) == Theme.batteryLow)
        #expect(PlanSummaryCard.batteryColor(21) == Theme.batteryMedium)
        #expect(PlanSummaryCard.batteryColor(50) == Theme.batteryMedium)
        #expect(PlanSummaryCard.batteryColor(51) == Theme.batteryHigh)
    }

    @Test("Canlı müsaitlik yoksa soket sayısı yazılır")
    func unknownAvailabilityText() throws {
        let charging = try #require(Self.plan.stops.first { $0.id.rawValue == "c3" }?.charging)
        let unknown = PlanTimelineText.ratio(charging, locale: Self.turkish)
        // "2 soket" ya da "2 connectors": oran yerine soket sayısı.
        #expect(unknown.hasPrefix("2 ") && !unknown.contains("/"))
        let known = try #require(Self.plan.stops.first { $0.id.rawValue == "c1" }?.charging)
        #expect(PlanTimelineText.ratio(known, locale: Self.turkish) == "1/3")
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
