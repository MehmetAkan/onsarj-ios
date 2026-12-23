import Foundation
import OnsarjDomain

/// `RecentPlanDTO` → `RecentPlan`. Kimliği, geçerli noktaları ya da tarihi olmayan satır listede atlanır.
enum RecentPlanMapper {
    static func plans(from dto: RecentPlanListDTO) -> [RecentPlan] {
        (dto.plans ?? []).compactMap(plan(from:))
    }

    static func plan(from dto: RecentPlanDTO) -> RecentPlan? {
        guard let id = RoutePlanMapper.nonEmpty(dto.planID),
            let origin = dto.origin.flatMap(SavedPlanMapper.point(from:)),
            let destination = dto.destination.flatMap(SavedPlanMapper.point(from:)),
            let createdAt = dto.createdAt.flatMap(PlanTime.date(from:))
        else { return nil }
        let via = (dto.via ?? []).map(SavedPlanMapper.point(from:))
        guard via.allSatisfy({ $0 != nil }) else { return nil }
        return RecentPlan(
            id: RoutePlan.ID(id), origin: origin, via: via.compactMap { $0 }, destination: destination,
            vehicleID: RoutePlanMapper.nonEmpty(dto.userVehicleID).map(Vehicle.ID.init),
            startBattery: BatteryLevel(percent: Int(((dto.startSocFraction ?? 0) * 100).rounded())),
            distanceKm: dto.distanceM.map { $0 / 1000 },
            totalDurationMinutes: dto.totalDurationS.map { Int(($0 / 60).rounded()) },
            chargeStopCount: dto.chargeStopCount, createdAt: createdAt)
    }
}
