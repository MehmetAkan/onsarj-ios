import Foundation
import Networking
import OnsarjDomain

/// Yolculuk uç noktaları (`Docs/Backend/journeys.md`). Hepsi oturumun token'ıyla gider; yalnızca hesaplı kullanıcıya
/// açıktır (`403 registration_required`).
enum JourneyRequests {
    static let listPath = "/journeys"
    static let itemPath = "/journeys/{id}"
    static let actionsPath = "/journeys/{id}/actions"
    static let checkpointsPath = "/journeys/{id}/checkpoints"
    static let appliedPlanPath = "/journeys/{id}/applied-plan"
    static let eventsPath = "/journeys/{id}/events"

    /// `POST /journeys` → `201 Journey`. Plan uygulanabilir değilse `409 plan_not_feasible`, yoksa `404`, süresi
    /// dolduysa `410`.
    static func create(_ planID: RoutePlan.ID) throws -> APIRequest<JourneyDTO> {
        try APIRequest(method: .post, path: listPath, jsonBody: JourneyPlanBodyDTO(planID: planID.rawValue))
    }

    /// `GET /journeys/{id}` → `200 Journey`.
    static func journey(_ id: Journey.ID) -> APIRequest<JourneyDTO> {
        APIRequest(method: .get, path: itemPath, pathParameters: ["id": id.rawValue])
    }

    /// `GET /journeys/{id}` → `200 JourneyDetail` (yolculuk ve tahmin; canlı akış yoksa yoklama).
    static func detail(_ id: Journey.ID) -> APIRequest<JourneyDetailDTO> {
        APIRequest(method: .get, path: itemPath, pathParameters: ["id": id.rawValue])
    }

    /// `GET /journeys/{id}/events` → SSE (`journey`, `forecast`).
    static func events(_ id: Journey.ID) -> APIRequest<EmptyResponse> {
        APIRequest(method: .get, path: eventsPath, pathParameters: ["id": id.rawValue])
    }

    /// `GET /journeys[?status=active]` → `200 { journeys }`, en yeni başta.
    static func list(activeOnly: Bool) -> APIRequest<JourneyListDTO> {
        APIRequest(
            method: .get, path: listPath,
            query: activeOnly ? [URLQueryItem(name: "status", value: "active")] : [])
    }

    /// `POST /journeys/{id}/actions` → `200 Journey`; geçersiz geçiş `409 invalid_transition`, sürüm tutmazsa
    /// `409 version_conflict`.
    static func perform(
        _ action: JourneyAction, on id: Journey.ID, expectedVersion: Int?
    ) throws -> APIRequest<JourneyDTO> {
        try APIRequest(
            method: .post, path: actionsPath, pathParameters: ["id": id.rawValue],
            jsonBody: JourneyMapper.dto(from: action, expectedVersion: expectedVersion))
    }

    /// `POST /journeys/{id}/applied-plan` → `200 Journey`; bekleyen plan değilse `409 stale_plan`.
    static func applyPlan(_ planID: RoutePlan.ID, to id: Journey.ID) throws -> APIRequest<JourneyDTO> {
        try APIRequest(
            method: .post, path: appliedPlanPath, pathParameters: ["id": id.rawValue],
            jsonBody: JourneyPlanBodyDTO(planID: planID.rawValue))
    }

    /// `POST /journeys/{id}/checkpoints` → `204`. Eski sıra numaralı kayıt sunucuda yok sayılır.
    static func checkpoint(_ checkpoint: JourneyCheckpoint, for id: Journey.ID) throws -> APIRequest<EmptyResponse> {
        try APIRequest(
            method: .post, path: checkpointsPath, pathParameters: ["id": id.rawValue],
            jsonBody: JourneyMapper.dto(from: checkpoint))
    }
}
