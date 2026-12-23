#if DEBUG
import Foundation
import OnsarjDomain

/// Önizlemelerin kayıtlı planları: kayıt her zaman başarılıdır, liste boştur.
struct PreviewSavedPlans: SavedPlans {
    func savedPlans() async throws -> [SavedPlan] {
        []
    }

    func save(_ planID: RoutePlan.ID, name: String) async throws -> SavedPlan {
        let point = SavedPlan.Point(name: name, coordinate: GeoCoordinate(latitude: 37.07, longitude: 37.38))
        return SavedPlan(
            id: SavedPlan.ID(planID.rawValue), name: name, origin: point, via: [], destination: point, vehicleID: nil,
            startBattery: .initial, distanceKm: nil, totalDurationMinutes: nil, chargeStopCount: nil, createdAt: Date())
    }

    func rename(_ id: SavedPlan.ID, to name: String) async throws -> SavedPlan {
        throw SavedPlanError.notFound
    }

    func delete(_ id: SavedPlan.ID) async throws {}
}
#endif
