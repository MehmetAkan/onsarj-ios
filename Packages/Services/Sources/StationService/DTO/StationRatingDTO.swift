// Şemalar: `GET`/`PUT /stations/{id}/rating` yanıtları ve gövdesi (`Docs/Backend/onsarj-api.json`, K-10 ek notu).

/// `GET /stations/{id}/rating` yanıtı. Hiç oy yoksa `rating` `null`.
struct StationRatingDTO: Codable {
    var rating: RatingSummaryDTO?
}

/// `PUT /stations/{id}/rating` gövdesi: 1–5 arası puan.
struct StationRatingUpdateDTO: Codable, Equatable {
    var score: Int
}

/// `PUT /stations/{id}/rating` yanıtı: güncel özet ve çağıranın oyu.
struct StationRatingUpdateResultDTO: Codable {
    var rating: RatingSummaryDTO?
    var myRating: Int?

    enum CodingKeys: String, CodingKey {
        case rating
        case myRating = "my_rating"
    }
}
