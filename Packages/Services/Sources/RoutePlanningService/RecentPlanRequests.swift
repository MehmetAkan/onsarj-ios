import Foundation
import Networking
import OnsarjDomain

/// Son plan uç noktaları (`Docs/Backend/routes.md` → Son planlar). Oturumun token'ıyla gider; misafirin listesi boştur.
enum RecentPlanRequests {
    static let listPath = "/me/recent-plans"
    static let itemPath = "/me/recent-plans/{id}"
    /// Sözleşmenin üst sınırı.
    static let limit = 20

    /// `GET /me/recent-plans?limit=20` → `200 { plans }`, en yeni başta.
    static func list() -> APIRequest<RecentPlanListDTO> {
        APIRequest(method: .get, path: listPath, query: [URLQueryItem(name: "limit", value: "\(limit)")])
    }

    /// `DELETE /me/recent-plans/{id}` → `204`; `id` satırın `plan_id`'si.
    static func delete(_ id: RoutePlan.ID) -> APIRequest<EmptyResponse> {
        APIRequest(method: .delete, path: itemPath, pathParameters: ["id": id.rawValue])
    }
}
