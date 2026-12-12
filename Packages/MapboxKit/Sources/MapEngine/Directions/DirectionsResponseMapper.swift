import Foundation
import OnsarjDomain

/// Directions yanıtı → `RouteEstimateSet`. Mesafe metreden km'ye, süre saniyeden dakikaya çevrilir; çizgi GeoJSON
/// `LineString`'dir (boylam, enlem). `routes` öneri sırasıyladır: ilki birincil, gerisi alternatif
/// (https://docs.mapbox.com/api/navigation/directions/, "routes … ordered by descending recommendation rank").
/// Birincil rota geçersizse yanıt geçersizdir; geçersiz bir alternatif yalnızca atlanır.
enum DirectionsResponseMapper {
    struct Geometry: Decodable {
        let type: String?
        let coordinates: [[Double]]?
    }

    struct Response: Decodable {
        struct Route: Decodable {
            let distance: Double?
            let duration: Double?
            let geometry: Geometry?
        }

        let code: String?
        let routes: [Route]?
    }

    static let okCode = "Ok"
    static let noRouteCodes: Set<String> = ["NoRoute", "NoSegment"]
    static let invalidInputCode = "InvalidInput"
    static let lineStringType = "LineString"

    static func estimate(from data: Data, response: URLResponse) throws -> RouteEstimateSet {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let body = try? JSONDecoder().decode(Response.self, from: data)
        if let error = error(status: status, code: body?.code) { throw error }
        guard let routes = body?.routes, let first = routes.first else { throw RouteEstimateError.invalidResponse }
        return RouteEstimateSet(
            primary: try estimate(from: first),
            alternatives: routes.dropFirst().compactMap { try? estimate(from: $0) }
        )
    }

    private static func estimate(from route: Response.Route) throws -> RouteEstimate {
        guard let distance = route.distance, let duration = route.duration, distance >= 0, duration >= 0,
            route.geometry?.type == lineStringType, let positions = route.geometry?.coordinates
        else { throw RouteEstimateError.invalidResponse }
        let geometry = try positions.map(coordinate)
        guard geometry.count >= 2 else { throw RouteEstimateError.invalidResponse }
        return RouteEstimate(geometry: geometry, distanceKm: distance / 1000, durationMinutes: duration / 60)
    }

    /// HTTP durumu ve gövdedeki `code`'dan hata; başarılıysa `nil`.
    static func error(status: Int, code: String?) -> RouteEstimateError? {
        switch status {
        case 200:
            guard let code, code != okCode else { return code == nil ? .invalidResponse : nil }
            if noRouteCodes.contains(code) { return .noRoute }
            return code == invalidInputCode ? .invalidRequest : .unavailable
        case 401, 403: return .unauthorized
        case 422: return .invalidRequest
        case 429: return .rateLimited
        default: return .unavailable
        }
    }

    private static func coordinate(_ position: [Double]) throws -> GeoCoordinate {
        guard position.count >= 2 else { throw RouteEstimateError.invalidResponse }
        let coordinate = GeoCoordinate(latitude: position[1], longitude: position[0])
        guard coordinate.isValid else { throw RouteEstimateError.invalidResponse }
        return coordinate
    }
}
