#if DEBUG
import Foundation
import OnsarjDomain

/// Önizlemelerin kayıtlı planları: örnek liste ya da boş liste; işlemler başarılıdır.
struct PreviewSavedPlanList: SavedPlans {
    let isEmpty: Bool

    static let samples: [SavedPlan] = [
        SavedPlan(
            id: SavedPlan.ID("1"), name: "İş gezisi", origin: point("Antalya", 36.88, 30.70), via: [],
            destination: point("Gaziantep", 37.07, 37.38), vehicleID: nil, startBattery: BatteryLevel(percent: 80),
            distanceKm: 888, totalDurationMinutes: 741, chargeStopCount: 3, createdAt: createdAt),
        SavedPlan(
            id: SavedPlan.ID("2"), name: "Hafta sonu", origin: point(nil, 41.01, 28.98), via: [],
            destination: point("Ankara", 39.93, 32.86), vehicleID: nil, startBattery: BatteryLevel(percent: 60),
            distanceKm: 452, totalDurationMinutes: 300, chargeStopCount: 1, createdAt: createdAt),
    ]

    /// 9 Aralık 2026.
    private static let createdAt = Date(timeIntervalSince1970: 1_796_817_600)

    func savedPlans() async throws -> [SavedPlan] {
        isEmpty ? [] : Self.samples
    }

    func save(_ planID: RoutePlan.ID, name: String) async throws -> SavedPlan {
        throw SavedPlanError.unavailable
    }

    func rename(_ id: SavedPlan.ID, to name: String) async throws -> SavedPlan {
        guard let plan = Self.samples.first(where: { $0.id == id }) else { throw SavedPlanError.notFound }
        return SavedPlan(
            id: plan.id, name: name, origin: plan.origin, via: plan.via, destination: plan.destination,
            vehicleID: plan.vehicleID, startBattery: plan.startBattery, distanceKm: plan.distanceKm,
            totalDurationMinutes: plan.totalDurationMinutes, chargeStopCount: plan.chargeStopCount,
            createdAt: plan.createdAt)
    }

    func delete(_ id: SavedPlan.ID) async throws {}

    private static func point(_ name: String?, _ latitude: Double, _ longitude: Double) -> SavedPlan.Point {
        SavedPlan.Point(name: name, coordinate: GeoCoordinate(latitude: latitude, longitude: longitude))
    }
}
#endif
