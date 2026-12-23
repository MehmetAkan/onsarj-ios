import Foundation
import NavigationEngine
import OnsarjDomain
import Testing

@testable import NavigationFeature

/// Bağlantı yokken biriken eylemlerin cihazda saklanması ve sürücü düğmeye basmadan şarj durağından ayrılınca
/// durağın temkinli kapatılması.
@Suite("Navigasyon: bekleyen eylemler ve duraktan ayrılma")
@MainActor
struct NavigationDepartureTests {
    private static let antalya = GeoCoordinate(latitude: 36.88, longitude: 30.70)
    private static let konya = GeoCoordinate(latitude: 37.87, longitude: 32.48)
    private static let gaziantep = GeoCoordinate(latitude: 37.07, longitude: 37.38)
    /// Konya'ya yaklaşırken (sıradaki durak Konya).
    static let nearKonya = GeoCoordinate(latitude: 37.869, longitude: 32.479)
    /// Konya'dan ~5 km uzakta.
    private static let pastKonya = GeoCoordinate(latitude: 37.87, longitude: 32.54)

    @Test("Bağlantı yokken eylem cihaza yazılır; yeniden açılışta geri gelir ve gönderilir")
    func pendingActionsSurviveRestart() async {
        let repository = RecordingJourneys(journey: NavigationFeatureTests.journey(.navigating))
        await repository.setOnline(false)
        let sync = JourneySync(journey: NavigationFeatureTests.journey(.navigating), repository: repository)
        await sync.send(.arriveAtCharger, when: { $0 == .navigating })
        #expect(await repository.kept == [.arriveAtCharger])
        await repository.setOnline(true)
        let reopened = JourneySync(journey: NavigationFeatureTests.journey(.navigating), repository: repository)
        await reopened.restore()
        #expect(await repository.performed == [.arriveAtCharger])
        #expect(await repository.kept.isEmpty)
        #expect(reopened.journey.state == .atCharger)
    }

    @Test("Durakta düğmeye basılmadan ayrılınca şarj edilmemiş sayılır; varış bataryası sorulur")
    func departWithoutCharging() async {
        let repository = RecordingJourneys(journey: Self.journey(.atCharger))
        let model = Self.model(.atCharger, repository: repository)
        #expect(model.stopState == .arrivedAtCharger(stopIndex: 0))
        await model.checkDeparture(at: Self.nearKonya)
        #expect(model.stopState == .arrivedAtCharger(stopIndex: 0))
        await model.checkDeparture(at: Self.pastKonya)
        #expect(model.stopState == .none)
        #expect(await repository.performed == [.skipCharger])
        #expect(model.batteryCheck == BatteryCheck(reason: .departed, stopIndex: 0, percent: 22))
    }

    @Test("Şarjdayken ayrılınca şarj biter; batarya sorulur, girilen değer ölçülmüş seviye olarak bildirilir")
    func departWhileCharging() async {
        let repository = RecordingJourneys(journey: Self.journey(.charging))
        let model = Self.model(.charging, repository: repository)
        await model.checkDeparture(at: Self.pastKonya)
        #expect(await repository.performed.map(\.kind) == [.finishCharging])
        #expect(model.batteryCheck?.percent == 22)
        model.setCheckedBattery(27)
        await model.confirmBatteryCheck()
        #expect(model.batteryCheck == nil)
        #expect(await repository.reportedBatteries == [BatteryLevel(percent: 27)])
    }

    @Test("Çubuktan ayarlanan batarya sınıra çekilir ve bildirilir")
    func setFromGauge() async {
        let repository = RecordingJourneys(journey: Self.journey(.charging))
        let model = Self.model(.charging, repository: repository)
        await model.checkDeparture(at: Self.pastKonya)
        model.setCheckedBattery(140)
        #expect(model.batteryCheck?.percent == 100)
        model.setCheckedBattery(63)
        await model.confirmBatteryCheck()
        #expect(await repository.reportedBatteries == [BatteryLevel(percent: 63)])
    }

    @Test("Geç: kart kapanır, batarya bildirilmez")
    func dismiss() async {
        let repository = RecordingJourneys(journey: Self.journey(.atCharger))
        let model = Self.model(.atCharger, repository: repository)
        await model.checkDeparture(at: Self.pastKonya)
        model.dismissBatteryCheck()
        #expect(model.batteryCheck == nil)
        #expect(await repository.reportedBatteries.isEmpty)
    }

    // MARK: - Yardımcılar

    static func journey(_ state: JourneyState) -> Journey {
        let checkpoint = JourneyCheckpoint(
            sequence: 1,
            position: JourneyPosition(
                coordinate: nearKonya, horizontalAccuracyMeters: nil, battery: nil, recordedAt: .distantPast))
        return Journey(
            id: Journey.ID("j1"), state: state, activePlanID: RoutePlan.ID("p1"), pendingPlanID: nil, version: 1,
            lastCheckpoint: checkpoint, createdAt: .distantPast, updatedAt: .distantPast, endedAt: nil)
    }

    private static func model(_ state: JourneyState, repository: RecordingJourneys) -> NavigationScreenModel {
        NavigationScreenModel(
            session: NavigationSession(mode: .simulated), plan: plan, journey: journey(state), journeys: repository,
            replanner: FailingReplanner(), liveUpdates: SilentLiveUpdates(), onPlanApplied: { _ in }, onClose: {})
    }

    /// Antalya → Konya (şarj, varış %22) → Gaziantep.
    static let plan: RoutePlan = {
        let origin = RoutePlanStop(
            id: RoutePlanStop.ID("o"), kind: .origin, coordinate: antalya, arrivalTime: nil, departureTime: nil,
            arrivalBatteryPercent: nil, departureBatteryPercent: 80, charging: nil,
            legToNext: RouteLeg(durationMinutes: 180, distanceKm: 300))
        let station = Station(
            id: Station.ID("s1"), name: "Konya", network: nil, coordinate: konya, availability: .available)
        let charge = RoutePlanStop(
            id: RoutePlanStop.ID("c"), kind: .charge(station), coordinate: konya, arrivalTime: nil,
            departureTime: nil, arrivalBatteryPercent: 22, departureBatteryPercent: 80, charging: nil,
            legToNext: RouteLeg(durationMinutes: 300, distanceKm: 450))
        let end = RoutePlanStop(
            id: RoutePlanStop.ID("d"),
            kind: .destination(RoutePoint(kind: .place(name: "Gaziantep", subtitle: nil, coordinate: gaziantep))),
            coordinate: gaziantep, arrivalTime: nil, departureTime: nil, arrivalBatteryPercent: 20,
            departureBatteryPercent: nil, charging: nil, legToNext: nil)
        return RoutePlan(
            id: RoutePlan.ID("p1"), label: nil, totalDurationMinutes: 480, drivingMinutes: 480, chargingMinutes: 0,
            distanceKm: 750, energyKwh: 100, geometry: [], deltaMinutes: nil, advantage: nil,
            stops: [origin, charge, end], basis: nil)
    }()
}

/// Bu testlerde yeni plan alınamaz.
private struct FailingReplanner: JourneyReplanning {
    func pendingPlan(_ id: RoutePlan.ID) async throws -> RoutePlan {
        throw RoutePlanError.unavailable
    }

    func replan(_ request: JourneyReplanRequest) async throws -> RoutePlan {
        throw RoutePlanError.offline
    }
}
