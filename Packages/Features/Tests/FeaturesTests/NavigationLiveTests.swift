import Foundation
import NavigationEngine
import OnsarjDomain
import Testing

@testable import NavigationFeature

/// Yolculuğun canlı hali: sunucu tahmininin alt şeride yansıması, rezerv uyarısı, sunucunun bekleyen planı ve yolda
/// yeniden planda bataryanın sunucuya bırakılması.
@Suite("Navigasyon: canlı yolculuk")
@MainActor
struct NavigationLiveTests {
    private static let now = Date(timeIntervalSince1970: 1_796_817_600)

    @Test("Tahmin varış saatini ve sıradaki durağın bataryasını verir; tahminde durak yoksa plan değeri kalır")
    func summaryUsesForecast() {
        let stops = NavigationDepartureTests.plan.stops.filter { $0.kind != .origin }
        let status = NavigationStatus(phase: .guiding, nextStopIndex: 0, drivingTimeRemaining: 3600)
        let forecast = Self.forecast(stopBattery: 31, belowReserve: false)
        let live = NavigationSummary(status: status, stops: stops, forecast: forecast, now: Self.now)
        #expect(live.arrival == Self.now.addingTimeInterval(7200))
        #expect(live.remainingTime == 7200)
        #expect(live.nextStopBatteryPercent == 31)
        let planned = NavigationSummary(status: status, stops: stops, now: Self.now)
        #expect(planned.arrival == Self.now.addingTimeInterval(3600))
        #expect(planned.nextStopBatteryPercent == 22)
        let atDestination = NavigationStatus(phase: .guiding, nextStopIndex: 1, drivingTimeRemaining: 3600)
        let last = NavigationSummary(status: atDestination, stops: stops, forecast: forecast, now: Self.now)
        #expect(last.nextStopBatteryPercent == 12)
    }

    @Test("Tahmin gelmeyince son tahmin beş dakika kullanılır; başka plana ait tahmin kullanılmaz")
    func forecastLifetime() {
        var live = LiveJourney()
        live.forecast = Self.forecast(stopBattery: 31, belowReserve: false)
        live.receivedAt = Self.now
        let planID = NavigationDepartureTests.plan.id
        #expect(live.forecast(for: planID, now: Self.now.addingTimeInterval(299)) != nil)
        #expect(live.forecast(for: planID, now: Self.now.addingTimeInterval(301)) == nil)
        #expect(live.forecast(for: RoutePlan.ID("baska"), now: Self.now) == nil)
    }

    @Test("Rezerv altı tahmin plan başına bir kez yeni plan ister; batarya sunucuya bırakılır, sonuç öneridir")
    func belowReserveProposesOnce() async {
        let replanner = LiveReplanner()
        let model = Self.model(.navigating, replanner: replanner)
        await model.receive(.forecast(Self.forecast(stopBattery: 5, belowReserve: true)))
        #expect(await replanner.requests.map(\.battery) == [nil])
        #expect(model.proposal?.id == RoutePlan.ID("plan_new"))
        model.dismissProposal()
        await model.receive(.forecast(Self.forecast(stopBattery: 4, belowReserve: true)))
        #expect(await replanner.requests.count == 1)
        #expect(model.proposal == nil)
    }

    @Test("Sunucunun yazdığı bekleyen plan öneri kartında sunulur; reddedilen plan bir daha sunulmaz")
    func serverPendingPlan() async {
        let replanner = LiveReplanner()
        let model = Self.model(.navigating, replanner: replanner)
        let pending = Self.journey(version: 2, pendingPlanID: RoutePlan.ID("plan_server"))
        await model.receive(.journey(pending))
        #expect(model.proposal?.id == RoutePlan.ID("plan_server"))
        #expect(model.plan.id == NavigationDepartureTests.plan.id)
        model.dismissProposal()
        await model.receive(.journey(Self.journey(version: 3, pendingPlanID: RoutePlan.ID("plan_server"))))
        #expect(model.proposal == nil)
        #expect(await replanner.fetched == [RoutePlan.ID("plan_server")])
    }

    @Test("Başka bir kart açıkken sunucunun planı sunulmaz; kart kapanınca sonraki olayda sunulur")
    func serverPlanWaitsForOpenCard() async {
        let model = Self.model(.atCharger, replanner: LiveReplanner())
        await model.receive(.journey(Self.journey(version: 2, pendingPlanID: RoutePlan.ID("plan_server"))))
        #expect(model.proposal == nil)
        model.leaveStop()
        await model.receive(.journey(Self.journey(version: 3, pendingPlanID: RoutePlan.ID("plan_server"))))
        #expect(model.proposal?.id == RoutePlan.ID("plan_server"))
    }

    @Test("Durağı atla: batarya gönderilmez; sunucu tahmin edemezse batarya kartı açılır, onayla yeniden plan")
    func skipAsksBatteryWhenServerCannot() async {
        let replanner = LiveReplanner(needsBattery: true)
        let model = Self.model(.atCharger, replanner: replanner)
        await model.skipStop()
        #expect(await replanner.requests.map(\.battery) == [nil])
        #expect(model.batteryCheck == BatteryCheck(reason: .estimateUnavailable, stopIndex: 0, percent: 22))
        await model.confirmBatteryCheck()
        #expect(await replanner.requests.last?.battery == BatteryLevel(percent: 22))
        #expect(model.proposal?.id == RoutePlan.ID("plan_new"))
    }

    @Test("Rezerv uyarısında sunucu tahmin edemezse tahminin bataryasıyla sessizce bir kez yinelenir")
    func reserveFallsBackToForecastBattery() async {
        let replanner = LiveReplanner(needsBattery: true)
        let model = Self.model(.navigating, replanner: replanner)
        await model.receive(.forecast(Self.forecast(stopBattery: 5, belowReserve: true)))
        #expect(await replanner.requests.map(\.battery) == [nil, BatteryLevel(percent: 40)])
        #expect(model.proposal?.id == RoutePlan.ID("plan_new"))
        #expect(model.batteryCheck == nil)
    }

    // MARK: - Yardımcılar

    /// Konya'ya (nokta 1) varış `stopBattery`, Gaziantep'e (nokta 2) %12; hedefe iki saat.
    private static func forecast(stopBattery: Int, belowReserve: Bool) -> JourneyForecast {
        JourneyForecast(
            planID: NavigationDepartureTests.plan.id, sequence: 4, isOnRoute: true, isBatteryMeasured: false,
            currentBattery: BatteryLevel(percent: 40), remainingDistanceKm: 600, remainingDuration: 7200,
            chargeStops: [
                .init(
                    stationID: Station.ID("s1"), waypointIndex: 1, arrivalBattery: BatteryLevel(percent: stopBattery),
                    arrival: now.addingTimeInterval(1800), isBelowReserve: belowReserve)
            ],
            destination: .init(
                stationID: nil, waypointIndex: 2, arrivalBattery: BatteryLevel(percent: 12),
                arrival: now.addingTimeInterval(7200), isBelowReserve: false))
    }

    private static func journey(version: Int, pendingPlanID: RoutePlan.ID?) -> Journey {
        let base = NavigationDepartureTests.journey(.navigating)
        return Journey(
            id: base.id, state: base.state, activePlanID: base.activePlanID, pendingPlanID: pendingPlanID,
            version: version, lastCheckpoint: base.lastCheckpoint, createdAt: base.createdAt,
            updatedAt: base.updatedAt, endedAt: nil)
    }

    @Test("Bağlantı kesilince tahmin güncel değil sayılır, gelince güncel; ekran kapanınca izleme durur")
    func offlineMarksStale() async {
        let (connectivity, link) = AsyncStream<Bool>.makeStream()
        let journey = NavigationDepartureTests.journey(.navigating)
        let model = NavigationScreenModel(
            session: NavigationSession(mode: .simulated), plan: NavigationDepartureTests.plan, journey: journey,
            journeys: RecordingJourneys(journey: journey), replanner: LiveReplanner(),
            liveUpdates: SilentLiveUpdates(), connectivity: { connectivity }, onPlanApplied: { _ in }, onClose: {})
        model.startLive()
        link.yield(false)
        await Self.waitUntil { model.isOffline }
        #expect(model.isOffline)
        link.yield(true)
        await Self.waitUntil { !model.isOffline }
        #expect(!model.isOffline)
        model.stopLive()
        #expect(model.connectivityTask == nil)
    }

    /// Ana aktördeki görevin değeri işlemesini bekler (en çok birkaç yüz tur).
    private static func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<500 where !condition() {
            await Task.yield()
        }
    }

    private static func model(_ state: JourneyState, replanner: LiveReplanner) -> NavigationScreenModel {
        let journey = NavigationDepartureTests.journey(state)
        return NavigationScreenModel(
            session: NavigationSession(mode: .simulated), plan: NavigationDepartureTests.plan, journey: journey,
            journeys: RecordingJourneys(journey: journey), replanner: replanner, liveUpdates: SilentLiveUpdates(),
            onPlanApplied: { _ in }, onClose: {})
    }
}

/// İstekleri kaydeden planlayıcı; istenirse bataryasız isteği `batteryRequired` ile reddeder.
private actor LiveReplanner: JourneyReplanning {
    private let needsBattery: Bool
    private(set) var requests: [JourneyReplanRequest] = []
    private(set) var fetched: [RoutePlan.ID] = []

    init(needsBattery: Bool = false) {
        self.needsBattery = needsBattery
    }

    func replan(_ request: JourneyReplanRequest) async throws -> RoutePlan {
        requests.append(request)
        if needsBattery, request.battery == nil { throw RoutePlanError.batteryRequired }
        return NavigationReplanTests.plan("plan_new")
    }

    func pendingPlan(_ id: RoutePlan.ID) async throws -> RoutePlan {
        fetched.append(id)
        return NavigationReplanTests.plan(id.rawValue)
    }
}
