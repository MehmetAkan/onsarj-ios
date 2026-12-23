import Foundation
import Networking

/// Plan uç noktaları (`Docs/Backend/onsarj-api.json`, "Planlar"). Hepsi oturumun token'ıyla gider.
enum PlanRequests {
    /// Yanıttaki çizginin ayrıntısı (`geometry` sorgusu).
    enum Geometry: String {
        /// Önizleme için sadeleştirilmiş çizgi (sunucunun varsayılanı).
        case simplified
        /// Çizgi yok; durum yoklaması için.
        case omitted = "none"
    }

    /// `POST /plans?geometry=none` → `202 Plan` (`queued`). Aynı anahtar ve gövdeyle tekrar aynı planı döner.
    static func create(_ body: PlanCreateDTO, key: IdempotencyKey) throws -> APIRequest<PlanDTO> {
        APIRequest(
            method: .post, path: PlanCreateDTO.path, query: [geometry(.omitted)],
            body: try APIJSON.encoder().encode(body), idempotencyKey: key)
    }

    /// `POST /journeys/{id}/replans?geometry=none` → `202 Plan` (yolculuğun bekleyen planı).
    static func replan(_ body: JourneyReplanDTO, journeyID: String) throws -> APIRequest<PlanDTO> {
        APIRequest(
            method: .post, path: JourneyReplanDTO.path, pathParameters: ["id": journeyID],
            query: [geometry(.omitted)], body: try APIJSON.encoder().encode(body))
    }

    /// `GET /plans/{id}?geometry=` → `200 Plan`.
    static func plan(_ id: String, geometry: Geometry) -> APIRequest<PlanDTO> {
        APIRequest(method: .get, path: "/plans/{id}", pathParameters: ["id": id], query: [Self.geometry(geometry)])
    }

    /// `GET /plans/{id}/events` → `text/event-stream`.
    static func events(_ id: String) -> APIRequest<EmptyResponse> {
        APIRequest(method: .get, path: "/plans/{id}/events", pathParameters: ["id": id])
    }

    /// `POST /plans/{id}/cancel?geometry=none` → `200 Plan`; yanıt kullanılmaz.
    static func cancel(_ id: String) -> APIRequest<EmptyResponse> {
        APIRequest(
            method: .post, path: "/plans/{id}/cancel", pathParameters: ["id": id], query: [geometry(.omitted)])
    }

    /// `GET /plans/{id}/charge-stops/{waypoint_index}/alternatives?limit=` → `200 { alternatives }`. Süzgeçler
    /// istemcide yereldir; gönderilmez.
    static func alternatives(
        planID: String, waypointIndex: Int, limit: Int
    ) -> APIRequest<ChargeStopAlternativesDTO> {
        APIRequest(
            method: .get, path: ChargeStopAlternativesDTO.path,
            pathParameters: ["id": planID, "waypoint_index": String(waypointIndex)],
            query: [URLQueryItem(name: "limit", value: String(limit))])
    }

    private static func geometry(_ value: Geometry) -> URLQueryItem {
        URLQueryItem(name: "geometry", value: value.rawValue)
    }
}
