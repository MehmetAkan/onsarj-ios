import Foundation
import Networking
import OnsarjDomain

/// Kayıtlı plan uç noktaları (`Docs/Backend/routes.md` → Kayıtlı planlar). Hepsi oturumun token'ıyla gider; yalnızca
/// hesaplı kullanıcıya açıktır (`403 registration_required`).
enum SavedPlanRequests {
    static let listPath = "/me/saved-plans"
    static let itemPath = "/me/saved-plans/{id}"
    static let runPath = "/me/saved-plans/{id}/plans"

    /// `GET /me/saved-plans` → `200 { plans }`, en yeni başta.
    static func list() -> APIRequest<SavedPlanListDTO> {
        APIRequest(method: .get, path: listPath)
    }

    /// `POST /me/saved-plans` → `201 SavedPlan`. Sınır dolunca `409 saved_plans_full`; plan yoksa `404`, süresi
    /// dolduysa `410`.
    static func save(_ planID: RoutePlan.ID, name: String) throws -> APIRequest<SavedPlanDTO> {
        try APIRequest(
            method: .post, path: listPath, jsonBody: SavedPlanCreateDTO(name: name, planID: planID.rawValue))
    }

    /// `PATCH /me/saved-plans/{id}` → `200 SavedPlan`.
    static func rename(_ id: SavedPlan.ID, to name: String) throws -> APIRequest<SavedPlanDTO> {
        try APIRequest(
            method: .patch, path: itemPath, pathParameters: ["id": id.rawValue],
            jsonBody: SavedPlanRenameDTO(name: name))
    }

    /// `DELETE /me/saved-plans/{id}` → `204`.
    static func delete(_ id: SavedPlan.ID) -> APIRequest<EmptyResponse> {
        APIRequest(method: .delete, path: itemPath, pathParameters: ["id": id.rawValue])
    }

    /// `POST /me/saved-plans/{id}/plans?geometry=none` → `202 Plan` (`queued`); `POST /plans` gibi izlenir.
    static func run(_ id: SavedPlan.ID, _ body: SavedPlanRunDTO, key: IdempotencyKey) throws -> APIRequest<PlanDTO> {
        APIRequest(
            method: .post, path: runPath, pathParameters: ["id": id.rawValue],
            query: [URLQueryItem(name: "geometry", value: PlanRequests.Geometry.omitted.rawValue)],
            body: try APIJSON.encoder().encode(body), idempotencyKey: key)
    }
}
