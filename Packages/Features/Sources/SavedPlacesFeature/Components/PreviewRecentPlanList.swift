#if DEBUG
import Foundation
import OnsarjDomain

/// Önizlemelerin son planları: kayıtlı plan örnekleriyle aynı noktalar ya da boş liste; kaldırma başarılıdır.
struct PreviewRecentPlanList: RecentPlans {
    let isEmpty: Bool

    func recentPlans() async throws -> [RecentPlan] {
        guard !isEmpty else { return [] }
        return PreviewSavedPlanList.samples.enumerated()
            .map { index, plan in
                RecentPlan(
                    id: RoutePlan.ID("recent_\(index)"), origin: plan.origin, via: plan.via,
                    destination: plan.destination, vehicleID: plan.vehicleID, startBattery: plan.startBattery,
                    distanceKm: plan.distanceKm, totalDurationMinutes: plan.totalDurationMinutes,
                    chargeStopCount: plan.chargeStopCount, createdAt: plan.createdAt)
            }
    }

    func delete(_ id: RoutePlan.ID) async throws {}
}
#endif
