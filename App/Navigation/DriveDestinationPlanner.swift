import Foundation
import NavigationFeature
import OnsarjDomain

/// "Buraya"nın plan kaynağı: bulunulan konumdan yeni hedefe, etkin planın garaj aracı, tercihleri ve bu yolculukta
/// kaçınılan istasyonlarıyla plan servisine (`RoutePlanning`) istek. Sürüş profili garajdaki aracın o anki etkin
/// profilidir (backend de bunu kullanır).
struct DriveDestinationPlanner: NavigationDestinationChanging {
    let planner: any RoutePlanning
    let vehicles: any VehicleRepository

    func plan(
        from position: GeoCoordinate, battery: BatteryLevel, to destination: RoutePoint, basis: RoutePlanBasis
    ) async throws -> RoutePlan {
        guard let vehicle = try await vehicles.vehicles().first(where: { $0.id == basis.vehicleID }),
            let draft = RouteDraft(fromCurrentLocationTo: destination)
        else { throw RoutePlanError.unavailable }
        let request = RoutePlanRequest(
            draft: draft, currentLocation: position, vehicleID: vehicle.id, drivingProfileID: vehicle.activeProfileID,
            startBattery: battery, preferences: basis.preferences, constraints: basis.constraints,
            departureTime: .now)
        guard let recommended = try await planner.plan(request).first else { throw RoutePlanError.unavailable }
        return recommended
    }
}
