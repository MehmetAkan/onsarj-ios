import Foundation
import OnsarjDomain

/// `SavedPlanDTO` → `SavedPlan`. Kimliği, adı, geçerli noktaları ya da tarihi olmayan kayıt geçersizdir: listede
/// atlanır, tek kayıt yanıtında `SavedPlanError.unavailable` olur.
enum SavedPlanMapper {
    static func plans(from dto: SavedPlanListDTO) -> [SavedPlan] {
        (dto.plans ?? []).compactMap(plan(from:))
    }

    static func plan(from dto: SavedPlanDTO) -> SavedPlan? {
        guard let id = RoutePlanMapper.nonEmpty(dto.id), let name = RoutePlanMapper.nonEmpty(dto.name),
            let origin = dto.origin.flatMap(point(from:)), let destination = dto.destination.flatMap(point(from:)),
            let createdAt = dto.createdAt.flatMap(PlanTime.date(from:))
        else { return nil }
        let via = (dto.via ?? []).map(point(from:))
        guard via.allSatisfy({ $0 != nil }) else { return nil }
        return SavedPlan(
            id: SavedPlan.ID(id), name: name, origin: origin, via: via.compactMap { $0 }, destination: destination,
            vehicleID: RoutePlanMapper.nonEmpty(dto.userVehicleID).map(Vehicle.ID.init),
            startBattery: BatteryLevel(percent: Int(((dto.startSocFraction ?? 0) * 100).rounded())),
            distanceKm: dto.distanceM.map { $0 / 1000 },
            totalDurationMinutes: dto.totalDurationS.map { Int(($0 / 60).rounded()) },
            chargeStopCount: dto.chargeStopCount, createdAt: createdAt)
    }

    private static func point(from dto: WaypointDTO) -> SavedPlan.Point? {
        guard let coordinate = dto.coordinate else { return nil }
        return SavedPlan.Point(name: RoutePlanMapper.nonEmpty(dto.name), coordinate: coordinate)
    }
}
