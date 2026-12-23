// Geçici veri (K-23, K-26): backend hazır olana kadar son plan uç noktaları bu sunucudan gelir; backend bağlanınca
// dosya silinir.
#if DEBUG
import Foundation
import Networking

/// Son plan uç noktalarının bellekteki sunucusu (`/me/recent-plans`); satırlar `FixtureRoutePlanServer`'ın
/// başlattığı hesaplardan gelir (`+Recent`). `limit` 1–20 dışında `422`; bilinmeyen satırın silinmesi `404`.
public struct FixtureRecentPlanBackend: Sendable {
    private let planServer: FixtureRoutePlanServer

    public init(planServer: FixtureRoutePlanServer) {
        self.planServer = planServer
    }

    public var routes: [FixtureTransport.Route] {
        let server = planServer
        return [
            FixtureTransport.Route(.get, RecentPlanRequests.listPath) { request in
                guard let limit = Self.limit(of: request) else { return .error(422, code: "validation_failed") }
                let plans = await server.recentPlans(limit: limit)
                let body = (try? JSONEncoder().encode(RecentPlanListDTO(plans: plans))) ?? Data()
                return FixtureTransport.Response(status: 200, body: body)
            },
            FixtureTransport.Route(.delete, RecentPlanRequests.itemPath) { request in
                let segments = FixtureTransport.pathSegments(of: request)
                guard segments.count > 2, await server.forgetRecent(segments[2]) else {
                    return .error(404, code: "not_found")
                }
                return FixtureTransport.Response(status: 204, body: Data())
            },
        ]
    }

    /// `limit` sorgusu; yoksa sözleşmenin varsayılanı.
    private static func limit(of request: URLRequest) -> Int? {
        let value = request.url
            .flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }?
            .queryItems?
            .first { $0.name == "limit" }?
            .value
        guard let value else { return RecentPlanRequests.limit }
        guard let limit = Int(value), (1...RecentPlanRequests.limit).contains(limit) else { return nil }
        return limit
    }
}
#endif
