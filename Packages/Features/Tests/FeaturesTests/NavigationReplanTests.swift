import Foundation
import OnsarjDomain
import Testing

@testable import NavigationFeature

/// Yolda yeniden plan: batarya tahmini, geçilmemiş ara noktalar, en son isteğin geçerli olması ve planın uygulanması.
@Suite("Yolda yeniden plan")
@MainActor
struct NavigationReplanTests {
    private static let antalya = GeoCoordinate(latitude: 36.88, longitude: 30.70)
    private static let konya = GeoCoordinate(latitude: 37.87, longitude: 32.48)
    private static let gaziantep = GeoCoordinate(latitude: 37.07, longitude: 37.38)

    /// Antalya (çıkış %80) → Konya şarj (varış %40, çıkış %90) → Karaman ara nokta → Gaziantep.
    private static let stops = [
        stop("o", .origin, arrival: nil, departure: 80, legKm: 300),
        stop("c", .charge(station()), arrival: 40, departure: 90, legKm: 100),
        stop("w", .waypoint(place("Karaman")), arrival: 75, departure: 75, legKm: 350),
        stop("d", .destination(place("Gaziantep")), arrival: 20, departure: nil, legKm: nil),
    ]

    @Test("Batarya bulunulan bacakta gidilen yolla doğru orantılı iner; uzaklık bilinmezse bacağın başı")
    func estimatedBattery() {
        let atStart = ReplanInput.estimatedBattery(stops: Self.stops, nextStopIndex: 0, distanceToNextStopMeters: nil)
        #expect(atStart?.percent == 80)
        let halfway = ReplanInput.estimatedBattery(
            stops: Self.stops, nextStopIndex: 0, distanceToNextStopMeters: 150_000)
        #expect(halfway?.percent == 60)
        let afterCharge = ReplanInput.estimatedBattery(
            stops: Self.stops, nextStopIndex: 1, distanceToNextStopMeters: 25_000)
        #expect(afterCharge?.percent == 79)
        #expect(ReplanInput.estimatedBattery(stops: Self.stops, nextStopIndex: 3, distanceToNextStopMeters: 0) == nil)
    }

    @Test("Yalnızca geçilmemiş kullanıcı ara noktaları gönderilir; şarj durakları ve hedef gönderilmez")
    func remainingWaypoints() {
        let all = ReplanInput.remainingWaypoints(stops: Self.stops, fromStop: 0)
        #expect(all.map(\.name) == ["Karaman"])
        #expect(ReplanInput.remainingWaypoints(stops: Self.stops, fromStop: 2).isEmpty)
    }

    @Test("Rotadan çıkar: çıkarılan durak gönderilmez; şarj durağının sırası çıkarmayı etkilemez")
    func remainingWaypointsExcluding() {
        #expect(ReplanInput.remainingWaypoints(stops: Self.stops, fromStop: 0, excluding: 1).isEmpty)
        #expect(ReplanInput.remainingWaypoints(stops: Self.stops, fromStop: 0, excluding: 0).map(\.name) == ["Karaman"])
    }

    @Test("Yeni istek öncekini geçersiz kılar; hata sessizce nil döner")
    func latestRequestWins() async {
        let replanner = SlowReplanner()
        let journey = NavigationFeatureTests.journey(.navigating)
        let journeys = RecordingJourneys(journey: journey)
        let sync = JourneySync(journey: journey, repository: journeys)
        let updater = PlanUpdater(replanner: replanner, journeys: journeys, sync: sync)
        async let first = updater.replan(Self.request(battery: 50))
        try? await Task.sleep(for: .milliseconds(20))
        let second = await updater.replan(Self.request(battery: 60))
        #expect(await first == nil)
        #expect(second?.id == RoutePlan.ID("plan_60"))
        #expect(await updater.replan(Self.request(battery: 0)) == nil)
    }

    @Test("Uygulanan plan yolculuğun etkin planı olur; uygulanamazsa mevcut yolculuk sürer")
    func apply() async {
        let journeys = RecordingJourneys(journey: NavigationFeatureTests.journey(.navigating))
        let sync = JourneySync(journey: NavigationFeatureTests.journey(.navigating), repository: journeys)
        let updater = PlanUpdater(replanner: SlowReplanner(), journeys: journeys, sync: sync)
        #expect(await updater.apply(Self.plan("plan_new")))
        #expect(sync.journey.activePlanID == RoutePlan.ID("plan_new"))
        await journeys.setOnline(false)
        #expect(await updater.apply(Self.plan("plan_other")) == false)
        #expect(sync.journey.activePlanID == RoutePlan.ID("plan_new"))
    }

    @Test("Öneri kartında varış farkı işaretli gösterilir")
    func proposalDelta() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        #expect(ReplanProposalCard.deltaMinutes(from: now, to: now.addingTimeInterval(12 * 60 + 20)) == 12)
        #expect(ReplanProposalCard.deltaMinutes(from: now, to: now.addingTimeInterval(-5 * 60)) == -5)
        let later = ReplanProposalCard.signedDuration(minutes: 12)
        let earlier = ReplanProposalCard.signedDuration(minutes: -5)
        #expect(later.hasPrefix("+") && later.contains("12"))
        #expect(earlier.hasPrefix("\u{2212}") && earlier.contains("5"))
    }

    // MARK: - Yardımcılar

    private static func request(battery: Int) -> JourneyReplanRequest {
        JourneyReplanRequest(
            journeyID: Journey.ID("j1"), position: konya, battery: BatteryLevel(percent: battery), via: [])
    }

    nonisolated static func plan(_ id: String) -> RoutePlan {
        RoutePlan(
            id: RoutePlan.ID(id), label: nil, totalDurationMinutes: 300, drivingMinutes: 270, chargingMinutes: 30,
            distanceKm: 450, energyKwh: 80, geometry: [], deltaMinutes: nil, advantage: nil, stops: [])
    }

    private static func place(_ name: String) -> RoutePoint {
        RoutePoint(kind: .place(name: name, subtitle: nil, coordinate: gaziantep))
    }

    private static func station() -> Station {
        Station(id: Station.ID("konya"), name: "Konya", network: nil, coordinate: konya, availability: .available)
    }

    private static func stop(
        _ id: String, _ kind: RoutePlanStop.Kind, arrival: Int?, departure: Int?, legKm: Double?
    ) -> RoutePlanStop {
        RoutePlanStop(
            id: RoutePlanStop.ID(id), kind: kind, coordinate: antalya, arrivalTime: nil, departureTime: nil,
            arrivalBatteryPercent: arrival, departureBatteryPercent: departure, charging: nil,
            legToNext: legKm.map { RouteLeg(durationMinutes: Int($0), distanceKm: $0) })
    }
}

/// Bataryaya göre plan veren yavaş planlayıcı: %0 hata verir; iptal edilen hesap iptal hatası fırlatır.
private struct SlowReplanner: JourneyReplanning {
    func pendingPlan(_ id: RoutePlan.ID) async throws -> RoutePlan {
        throw RoutePlanError.unavailable
    }

    func replan(_ request: JourneyReplanRequest) async throws -> RoutePlan {
        guard let battery = request.battery, battery.percent > 0 else { throw RoutePlanError.unavailable }
        try await Task.sleep(for: .milliseconds(100))
        return NavigationReplanTests.plan("plan_\(battery.percent)")
    }
}
