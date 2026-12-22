import OnsarjDomain

extension RoutePlanMapper {
    /// `GET /plans/{id}` yanıtından tek plan: önerilen ya da kimliği tutan alternatif. Navigasyon planı isteğin
    /// noktalarını bilmeden çözer; noktalar planın kendi `waypoints`'inden (şarj durakları dışındakiler) kurulur ve
    /// yer olarak adı ve konumu taşır.
    static func storedPlan(from dto: PlanDTO, id: String) throws -> RoutePlan {
        guard dto.status == PlanDTO.succeeded, dto.feasibility == PlanDTO.feasible else {
            throw RoutePlanError.unavailable
        }
        let result = nonEmpty(dto.id) == id ? dto.result : dto.alternatives?.first { $0.planID == id }
        guard let result, let waypoints = result.waypoints else { throw RoutePlanError.unavailable }
        let points = try waypoints.filter { $0.kind != RoutePointDTO.chargeStop }.map(point(from:))
        return try plan(from: result, id: id, points: points, basis: basis(from: dto.request))
    }

    private static func point(from dto: RoutePointDTO) throws -> RoutePoint {
        guard let latitude = dto.latitude, let longitude = dto.longitude else { throw RoutePlanError.unavailable }
        let coordinate = GeoCoordinate(latitude: latitude, longitude: longitude)
        return RoutePoint(kind: .place(name: dto.name ?? "", subtitle: nil, coordinate: coordinate))
    }
}
