import OnsarjDomain

/// Ön rota yanıtını Domain modeline çevirir. Eksik alan, ikiden az noktalı çizgi veya aralık dışı koordinat
/// `RouteEstimateError.invalidResponse` fırlatır: yarım rota haritaya çizilmez. Birincil rota geçersizse yanıt
/// geçersizdir; geçersiz bir alternatif yalnızca atlanır.
enum RouteEstimateMapper {
    static func estimates(from dto: RouteEstimateDTO) throws -> RouteEstimateSet {
        RouteEstimateSet(
            primary: try estimate(from: dto),
            alternatives: (dto.alternatives ?? []).compactMap { try? estimate(from: $0) }
        )
    }

    static func estimate(from dto: RouteEstimateDTO) throws -> RouteEstimate {
        guard let geometry = dto.geometry, geometry.type == LineStringDTO.type,
            let positions = geometry.coordinates,
            let distanceKm = dto.distanceKm, distanceKm >= 0,
            let durationMinutes = dto.durationMinutes, durationMinutes >= 0
        else {
            throw RouteEstimateError.invalidResponse
        }
        let coordinates = try positions.map(coordinate(from:))
        guard coordinates.count >= 2 else { throw RouteEstimateError.invalidResponse }
        return RouteEstimate(geometry: coordinates, distanceKm: distanceKm, durationMinutes: durationMinutes)
    }

    /// GeoJSON konumu `[boylam, enlem]`; üçüncü değer (yükseklik) varsa yok sayılır.
    private static func coordinate(from position: [Double]) throws -> GeoCoordinate {
        guard position.count >= 2 else { throw RouteEstimateError.invalidResponse }
        let coordinate = GeoCoordinate(latitude: position[1], longitude: position[0])
        guard coordinate.isValid else { throw RouteEstimateError.invalidResponse }
        return coordinate
    }
}
