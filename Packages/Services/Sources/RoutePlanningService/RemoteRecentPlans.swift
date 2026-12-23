import Networking
import OnsarjCore
import OnsarjDomain

/// Son planlar, backend'den (`/me/recent-plans`; 1.5.0, B-22). Liste cihazda tutulmaz. Hata eşlemesi kayıtlı
/// planlarla aynıdır (`RemoteSavedPlans.mapped`): `404` → `notFound`, bağlantı sorunu → `offline`.
public struct RemoteRecentPlans: RecentPlans {
    private let client: APIClient
    private let log = Log(.routePlanning)

    /// - Parameter client: Oturumun token'ını gönderen istemci.
    public init(client: APIClient) {
        self.client = client
    }

    public func recentPlans() async throws -> [RecentPlan] {
        RecentPlanMapper.plans(from: try await send(RecentPlanRequests.list(), missing: .unavailable))
    }

    public func delete(_ id: RoutePlan.ID) async throws {
        _ = try await send(RecentPlanRequests.delete(id), missing: .notFound)
    }

    private func send<Response>(
        _ request: APIRequest<Response>, missing: SavedPlanError
    ) async throws -> Response {
        do {
            return try await client.send(request)
        } catch let error as APIError {
            log.notice("Son plan isteği başarısız: \(error.logSummary)")
            throw RemoteSavedPlans.mapped(error, missing: missing)
        }
    }
}
