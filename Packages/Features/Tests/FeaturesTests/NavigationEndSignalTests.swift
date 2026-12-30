import Foundation
import NavigationEngine
import OnsarjDomain
import Testing

@testable import NavigationFeature

/// Sürücünün bitirmesi bildirilir (araçta Planlar listesi bununla açılır); kapatılan navigasyonda bildirilmez.
@Suite("Navigasyon: sürücünün bitirmesi")
@MainActor
struct NavigationEndSignalTests {
    @Test("\"Bitir\" onaylanınca bildirilir")
    func endNotifies() async {
        let recorder = EndRecorder()
        let model = Self.model(recorder)
        await model.end()
        #expect(recorder.ended == 1)
        #expect(recorder.closed == 1)
    }

    @Test("Başlatılamayan ya da araçça kapatılan navigasyon bildirilmez")
    func closeDoesNotNotify() {
        let recorder = EndRecorder()
        let model = Self.model(recorder)
        model.close()
        #expect(recorder.ended == 0)
        #expect(recorder.closed == 1)
    }

    private static func model(_ recorder: EndRecorder) -> NavigationScreenModel {
        let repository = RecordingJourneys(journey: NavigationDepartureTests.journey(.navigating))
        return NavigationScreenModel(
            session: NavigationSession(mode: .simulated), plan: NavigationDepartureTests.plan,
            journey: NavigationDepartureTests.journey(.navigating), journeys: repository,
            replanner: EndSignalReplanner(), liveUpdates: SilentLiveUpdates(), onPlanApplied: { _ in },
            onClose: { recorder.closed += 1 }, onEnded: { recorder.ended += 1 })
    }
}

@MainActor
private final class EndRecorder {
    var ended = 0
    var closed = 0
}

/// Bu testlerde yeni plan alınamaz.
private struct EndSignalReplanner: JourneyReplanning {
    func pendingPlan(_ id: RoutePlan.ID) async throws -> RoutePlan {
        throw RoutePlanError.unavailable
    }

    func replan(_ request: JourneyReplanRequest) async throws -> RoutePlan {
        throw RoutePlanError.offline
    }
}
