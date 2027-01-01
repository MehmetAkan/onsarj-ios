import Foundation
import OnsarjDomain
import Testing

@testable import RoutePlanningFeature

@MainActor
@Suite("Plan sonucu: hata ayrımı, aşamalar ve uyarılar")
struct PlanResultFeedbackTests {
    /// Sırayla verilen sonuçları dönen, istekleri sayan plan kaynağı. Sonuçlar bitince son sonuç tekrarlanır.
    private actor ScriptedPlanner: RoutePlanning {
        enum Step {
            case plans([RoutePlan])
            case failure(RoutePlanError)
        }

        private(set) var count = 0
        private let steps: [Step]
        private let stages: [RoutePlanStage]
        private let delay: Duration?

        init(_ steps: [Step], stages: [RoutePlanStage] = [], delay: Duration? = nil) {
            self.steps = steps
            self.stages = stages
            self.delay = delay
        }

        func plan(
            _ request: RoutePlanRequest, onStage: @escaping @Sendable (RoutePlanStage) async -> Void
        ) async throws -> [RoutePlan] {
            let step = steps[min(count, steps.count - 1)]
            count += 1
            for stage in stages { await onStage(stage) }
            if let delay { try await Task.sleep(for: delay) }
            switch step {
            case .plans(let plans): return plans
            case .failure(let error): throw error
            }
        }

        func alternatives(
            for stopIndex: Int, in plan: RoutePlan, request: RoutePlanRequest
        ) async throws -> [StopAlternative] { [] }
    }

    private static let destination = RoutePoint(
        kind: .place(
            name: "Gaziantep", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.0662, longitude: 37.3833)))

    private func requested(_ planner: ScriptedPlanner) throws -> PlanResultModel {
        let model = PlanResultModel(
            planner: planner, vehicleRepository: PlanTestVehicles(vehicles: [TestVehicles.dolphin()]),
            batteryStore: PlanTestBattery(percent: 64))
        let draft = try #require(RouteDraft(fromCurrentLocationTo: Self.destination))
        model.request(.init(draft: draft, preferences: .default), currentLocation: nil)
        return model
    }

    /// Modellerin süren plan isteklerinin bitmesini bekler.
    private func settle(_ models: PlanResultModel...) async {
        for model in models { await model.waitForPendingRequest() }
    }

    private static func plan(_ id: String, warnings: [RoutePlanWarning] = []) -> RoutePlan {
        RoutePlan(
            id: RoutePlan.ID(id), label: .recommended, totalDurationMinutes: 600, drivingMinutes: 500,
            chargingMinutes: 100, distanceKm: 800, energyKwh: 150, geometry: [], deltaMinutes: nil, advantage: nil,
            stops: [], warnings: warnings)
    }

    @Test(
        "Plan hatası ekrandaki duruma eşlenir",
        arguments: [
            (
                RoutePlanError.noRoute(NoRoadRoute(reason: .tooFarFromRoad, pointIndex: 1)),
                PlanResultModel.Failure.noRoute(NoRoadRoute(reason: .tooFarFromRoad, pointIndex: 1), pointCount: 2)
            ),
            (.offline, .offline),
            (.rateLimited(retryAfter: .seconds(30)), .rateLimited),
            (.unreachable, .unreachable),
            (.failed(retryable: true), .other),
            (.unavailable, .other),
        ])
    func failureMapping(error: RoutePlanError, expected: PlanResultModel.Failure) async throws {
        let model = try requested(ScriptedPlanner([.failure(error)]))
        await settle(model)
        #expect(model.state == .failed(expected))
    }

    @Test("Planın süresi dolduysa bir kez sessizce yeniden istenir; ikinci kez dolarsa hata görünür")
    func expiredRetriesOnce() async throws {
        let recovering = ScriptedPlanner([.failure(.expired), .plans([Self.plan("p1")])])
        let model = try requested(recovering)
        let expiring = ScriptedPlanner([.failure(.expired)])
        let failing = try requested(expiring)
        await settle(model, failing)
        #expect(model.state == .loaded([Self.plan("p1")]))
        #expect(await recovering.count == 2)
        #expect(failing.state == .failed(.other))
        #expect(await expiring.count == 2)
    }

    @Test("Bildirilen aşama hesap sürerken görünür; yeni istek aşamayı sıfırlar")
    func stages() async throws {
        let planner = ScriptedPlanner(
            [.plans([Self.plan("p1")])], stages: [.routing, .optimizing], delay: .milliseconds(400))
        let model = try requested(planner)
        #expect(model.stage == nil)
        for _ in 0..<200 where model.stage != .optimizing { try await Task.sleep(for: .milliseconds(5)) }
        #expect(model.state == .loading)
        #expect(model.stage == .optimizing)
        await settle(model)
        #expect(model.state == .loaded([Self.plan("p1")]))
        model.retry()
        #expect(model.stage == nil)
    }

    @Test("Her planın sorun anlatan uyarısı bir kez bildirilir; bilgi uyarıları bildirilmez")
    func warnings() async throws {
        let plans = [
            Self.plan("p1", warnings: [.weatherNotModeled, .slowChargersUsed]),
            Self.plan("p2", warnings: [.weatherNotModeled, .liveAvailabilityUnknown]),
            Self.plan("p3", warnings: [.slowChargersUsed, .startBelowReserve]),
        ]
        let model = try requested(ScriptedPlanner([.plans(plans)]))
        await settle(model)
        #expect(model.warning?.kind == .slowChargers)
        model.dismissWarning()

        model.select(plans[1].id)
        model.noticeWarning()
        #expect(model.warning == nil)
        model.select(plans[2].id)
        model.noticeWarning()
        #expect(model.warning?.kind == .startBelowReserve)
        model.dismissWarning()
        model.select(plans[0].id)
        model.noticeWarning()
        #expect(model.warning == nil, "Aynı planın uyarısı ikinci kez bildirilmez")
    }

    @Test("Varsayım ve sınır uyarıları gösterilmez")
    func informationalWarnings() {
        let informational: [RoutePlanWarning] = [
            .weatherNotModeled, .vehicleDataEstimated, .liveAvailabilityUnknown, .elevationUnavailable,
            .searchBudgetExhausted,
        ]
        #expect(PlanWarningNotice(informational) == nil)
        #expect(PlanWarningNotice([.vehicleDataIncomplete])?.kind == .vehicleDataIncomplete)
    }
}
