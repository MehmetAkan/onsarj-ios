import Foundation
import Networking
import OnsarjDomain

/// Kullanıcıya göre değişen istasyon uç noktaları: favoriler (`/me/favorites`), oylar (`/stations/{id}/rating`) ve
/// şarj sonucu (`/stations/{id}/charge-feedback`, yalnızca hesaplı kullanıcı).
///
/// Oy özeti (`GET`) token'sız gider (`security: []`); favoriler ve oy yazma oturumun token'ıyla. Oy yazma yalnızca
/// hesaplı kullanıcıya açıktır (`403 registration_required`); favoriler misafire de açıktır.
enum StationUserRequests {
    static let favoritesPath = "/me/favorites"
    static let favoritePath = "/me/favorites/{id}"
    static let ratingPath = "/stations/{id}/rating"
    static let chargeFeedbackPath = "/stations/{id}/charge-feedback"
    static let scoreRange = 1...5

    /// `GET /me/favorites` → `200 { stations }`, en yeni eklenen başta.
    static func favorites() -> APIRequest<StationSummaryListDTO> {
        APIRequest(method: .get, path: favoritesPath)
    }

    /// `PUT /me/favorites/{id}` (ekle) ya da `DELETE` (çıkar) → `204`. İkisi de tekrarlanınca etkisizdir.
    static func favorite(_ id: Station.ID, isFavorite: Bool) -> APIRequest<EmptyResponse> {
        APIRequest(method: isFavorite ? .put : .delete, path: favoritePath, pathParameters: ["id": id.rawValue])
    }

    /// `GET /stations/{id}/rating` → `200 { rating }`; istasyon yoksa `404`.
    static func rating(_ id: Station.ID) -> APIRequest<StationRatingDTO> {
        APIRequest(method: .get, path: ratingPath, pathParameters: ["id": id.rawValue], requiresAuthorization: false)
    }

    /// `PUT /stations/{id}/rating` → `200 { rating, my_rating }`. Puan 1–5 dışındaysa sunucu `422` döner.
    static func rate(_ id: Station.ID, score: Int) throws -> APIRequest<StationRatingUpdateResultDTO> {
        try APIRequest(
            method: .put, path: ratingPath, pathParameters: ["id": id.rawValue],
            jsonBody: StationRatingUpdateDTO(score: score))
    }

    /// `POST /stations/{id}/charge-feedback` → `204`. Yolculuk ve istasyon başına tek yanıt; yeniden göndermek
    /// öncekinin yerine geçer. Yolculuk bitince 48 saat sonra `409 feedback_closed`.
    static func chargeFeedback(
        _ outcome: ChargeOutcome, station: Station.ID, journey: Journey.ID
    ) throws -> APIRequest<EmptyResponse> {
        try APIRequest(
            method: .post, path: chargeFeedbackPath, pathParameters: ["id": station.rawValue],
            jsonBody: ChargeFeedbackDTO(outcome, journey: journey))
    }

    /// `DELETE /stations/{id}/rating` → `204`; oy yoksa da `204`.
    static func removeRating(_ id: Station.ID) -> APIRequest<EmptyResponse> {
        APIRequest(method: .delete, path: ratingPath, pathParameters: ["id": id.rawValue])
    }
}
