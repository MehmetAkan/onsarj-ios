import Foundation
import NavigationEngine
import OnsarjDomain
import Testing

@testable import NavigationFeature

/// Araç ekranının okuduğu karar (`NavigationDecision`) ve araçtan verilen kararlar: telefondaki kartlarla aynı durum,
/// aynı işlevler.
@Suite("Navigasyon: araç ekranından kararlar")
@MainActor
struct NavigationDecisionTests {
    private static let pastKonya = GeoCoordinate(latitude: 37.87, longitude: 32.54)

    @Test("Durağa varış kararı; araçtan \"Şarja başla\" şarj kararına geçirir")
    func startCharging() async {
        let repository = RecordingJourneys(journey: NavigationDepartureTests.journey(.atCharger))
        let model = Self.model(.atCharger, repository: repository)
        #expect(model.decision == .arrivedAtCharger(stopIndex: 0, name: "Konya", chargeMinutes: nil))
        await model.startChargingFromCar()
        #expect(model.decision == .charging(stopIndex: 0, name: "Konya", batteryPercent: 80))
        #expect(await repository.performed == [.startCharging])
    }

    @Test("Araçtan \"Durağı atla\": durak kapanır, eylem gönderilir")
    func skipStop() async {
        let repository = RecordingJourneys(journey: NavigationDepartureTests.journey(.atCharger))
        let model = Self.model(.atCharger, repository: repository)
        await model.skipStopFromCar()
        #expect(model.decision == nil)
        #expect(await repository.performed == [.skipCharger])
    }

    @Test("Araçtan \"Şarj bitti\": seçilen batarya telefonda çubukla verilmiş gibi işlenir")
    func finishCharging() async {
        let repository = RecordingJourneys(journey: NavigationDepartureTests.journey(.charging))
        let model = Self.model(.charging, repository: repository)
        model.setBattery(65)
        #expect(model.decision == .charging(stopIndex: 0, name: "Konya", batteryPercent: 65))
        await model.finishChargingFromCar(batteryPercent: 90)
        #expect(model.decision == nil)
        #expect(await repository.performed.map(\.kind) == [.finishCharging])
    }

    @Test("Batarya sorusu araçta yanıtlanır: değer ölçülmüş seviye olarak bildirilir")
    func batteryCheck() async {
        let repository = RecordingJourneys(journey: NavigationDepartureTests.journey(.atCharger))
        let model = Self.model(.atCharger, repository: repository)
        await model.checkDeparture(at: Self.pastKonya)
        #expect(model.decision == .batteryCheck(stopIndex: 0, departed: true, percent: 22))
        await model.confirmBatteryCheckFromCar(percent: 40)
        #expect(model.decision == nil)
        #expect(await repository.reportedBatteries == [BatteryLevel(percent: 40)])
    }

    @Test("Batarya sorusu araçta geçilir: bildirim gitmez")
    func dismissBatteryCheck() async {
        let repository = RecordingJourneys(journey: NavigationDepartureTests.journey(.atCharger))
        let model = Self.model(.atCharger, repository: repository)
        await model.checkDeparture(at: Self.pastKonya)
        model.dismissBatteryCheckFromCar()
        #expect(model.decision == nil)
        #expect(await repository.reportedBatteries.isEmpty)
    }

    @Test("Durak kararı batarya sorusundan, batarya sorusu yeni plandan önce gelir (telefondaki alt şerit sırası)")
    func priority() {
        let repository = RecordingJourneys(journey: NavigationDepartureTests.journey(.atCharger))
        let model = Self.model(.atCharger, repository: repository)
        model.batteryCheck = BatteryCheck(reason: .estimateUnavailable, stopIndex: 0, percent: 30)
        model.proposal = NavigationDepartureTests.plan
        #expect(model.decision == .arrivedAtCharger(stopIndex: 0, name: "Konya", chargeMinutes: nil))
        model.leaveStop()
        #expect(model.decision == .batteryCheck(stopIndex: 0, departed: false, percent: 30))
        model.batteryCheck = nil
        #expect(
            model.decision
                == .proposal(planID: RoutePlan.ID("p1"), arrival: nil, deltaMinutes: nil, chargeStops: 1))
    }

    @Test("Yeni plan araçta reddedilir: navigasyon mevcut planla sürer")
    func dismissProposal() {
        let repository = RecordingJourneys(journey: NavigationDepartureTests.journey(.navigating))
        let model = Self.model(.navigating, repository: repository)
        model.proposal = NavigationDepartureTests.plan
        model.dismissProposalFromCar()
        #expect(model.decision == nil)
    }

    private static func model(_ state: JourneyState, repository: RecordingJourneys) -> NavigationScreenModel {
        NavigationScreenModel(
            session: NavigationSession(mode: .simulated), plan: NavigationDepartureTests.plan,
            journey: NavigationDepartureTests.journey(state), journeys: repository, replanner: OfflineReplanner(),
            liveUpdates: SilentLiveUpdates(), onPlanApplied: { _ in }, onClose: {})
    }
}

/// Bu testlerde yeni plan alınamaz.
private struct OfflineReplanner: JourneyReplanning {
    func pendingPlan(_ id: RoutePlan.ID) async throws -> RoutePlan {
        throw RoutePlanError.unavailable
    }

    func replan(_ request: JourneyReplanRequest) async throws -> RoutePlan {
        throw RoutePlanError.offline
    }
}
