import MapboxDirections
import MapboxNavigationCore

/// SDK rotası → `NavigationRouteOverview`. Yoğunluk SDK'nın sayısal yoğunluğundan, SDK'nın varsayılan aralıklarıyla
/// (açık 0–39, orta 40–59, yoğun 60–79, çok yoğun 80–100) çözülür; haritadaki rota çizgisiyle aynı ayrımdır.
/// Parça uzunlukları ya da yoğunluğu gelmeyen bacak tek "bilinmeyen" parça sayılır.
enum RouteOverviewMapper {
    static func overview(
        of route: Route, firstStopIndex: Int, stops: [NavigationRequest.Stop]
    ) -> NavigationRouteOverview? {
        NavigationRouteOverview(
            legs: route.legs.map(leg(from:)), firstStopIndex: firstStopIndex,
            chargeStopIndices: Set(stops.indices.filter { stops[$0].isCharge }))
    }

    static func leg(from leg: RouteLeg) -> NavigationRouteOverview.Leg {
        guard let distances = leg.segmentDistances,
            let levels = leg.resolveCongestionLevels(using: .default),
            distances.count == levels.count
        else {
            return NavigationRouteOverview.Leg(segments: [(leg.distance, .unknown)])
        }
        return NavigationRouteOverview.Leg(segments: zip(distances, levels).map { ($0, traffic(from: $1)) })
    }

    static func traffic(from level: CongestionLevel) -> NavigationRouteOverview.Traffic {
        switch level {
        case .low: .low
        case .moderate: .moderate
        case .heavy: .heavy
        case .severe: .severe
        case .unknown: .unknown
        }
    }
}
