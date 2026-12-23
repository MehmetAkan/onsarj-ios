import Networking
import OnsarjCore
import OnsarjDomain

/// Kayıtlı planlar, backend'den (`/me/saved-plans`; API-7b). Hata eşlemesi: `409 saved_plans_full` → `listFull`;
/// kaydederken `404`/`410` → `planExpired`, diğer işlemlerde `404` → `notFound`; `422` → `invalidName`;
/// `403 registration_required` → `registrationRequired`; bağlantı sorunu → `offline`; diğerleri `unavailable`.
public struct RemoteSavedPlans: SavedPlans {
    static let listFullCode = APIErrorCode(rawValue: "saved_plans_full")

    private let client: APIClient
    private let log = Log(.routePlanning)

    /// - Parameter client: Oturumun token'ını gönderen istemci.
    public init(client: APIClient) {
        self.client = client
    }

    public func savedPlans() async throws -> [SavedPlan] {
        SavedPlanMapper.plans(from: try await send(SavedPlanRequests.list(), missing: .unavailable))
    }

    public func save(_ planID: RoutePlan.ID, name: String) async throws -> SavedPlan {
        guard let name = SavedPlan.validName(name) else { throw SavedPlanError.invalidName }
        return try mapped(await send(try SavedPlanRequests.save(planID, name: name), missing: .planExpired))
    }

    public func rename(_ id: SavedPlan.ID, to name: String) async throws -> SavedPlan {
        guard let name = SavedPlan.validName(name) else { throw SavedPlanError.invalidName }
        return try mapped(await send(try SavedPlanRequests.rename(id, to: name), missing: .notFound))
    }

    public func delete(_ id: SavedPlan.ID) async throws {
        _ = try await send(SavedPlanRequests.delete(id), missing: .notFound)
    }

    private func mapped(_ dto: SavedPlanDTO) throws -> SavedPlan {
        guard let plan = SavedPlanMapper.plan(from: dto) else { throw SavedPlanError.unavailable }
        return plan
    }

    /// - Parameter missing: `404` (ve `410`) yanıtının hatası.
    private func send<Response>(
        _ request: APIRequest<Response>, missing: SavedPlanError
    ) async throws -> Response {
        do {
            return try await client.send(request)
        } catch let error as APIError {
            log.notice("Kayıtlı plan isteği başarısız: \(error.logSummary)")
            throw Self.mapped(error, missing: missing)
        }
    }

    static func mapped(_ error: APIError, missing: SavedPlanError) -> SavedPlanError {
        if error.isConnectionProblem { return .offline }
        guard case .server(let server) = error else { return .unavailable }
        switch (server.httpStatus, server.code) {
        case (409, listFullCode): return .listFull
        case (403, .registrationRequired): return .registrationRequired
        case (404, _), (410, _): return missing
        case (422, _): return .invalidName
        default: return .unavailable
        }
    }
}
