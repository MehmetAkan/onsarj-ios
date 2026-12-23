// Şemalar: `PlaceDetails`, `PlacePhoto`, `PlaceRating`, `OpeningHours` (`Docs/Backend/onsarj-api.json` 1.5.0, K-10).

/// `GET /places/details` yanıtı. Alanlar isteğe bağlı çözülür; eksik zorunlu alan eşlemede (`PlaceDetailsMapper`)
/// yakalanır. `reviews` bugün hep boş olduğu için çözülmez. Yanıt cihazda saklanmaz.
struct PlaceDetailsDTO: Decodable {
    let name: String?
    let address: String?
    let phone: String?
    let website: String?
    let openingHours: OpeningHoursDTO?
    let rating: PlaceRatingDTO?
    let photos: [PlacePhotoDTO]?
    let attributions: [PlaceAttributionDTO]?

    enum CodingKeys: String, CodingKey {
        case name, address, phone, website, rating, photos, attributions
        case openingHours = "opening_hours"
    }
}

struct PlaceRatingDTO: Decodable {
    let average: Double?
}

struct PlacePhotoDTO: Decodable {
    let url: String?
    let attribution: String?
}

struct PlaceAttributionDTO: Decodable {
    let text: String?
    let url: String?
}

/// `OpeningHours`: OSM metni, 24/7 bayrağı, sunucunun hesapladığı "şu an açık" ve çözümlenmiş haftalık liste.
struct OpeningHoursDTO: Decodable {
    let text: String?
    let is247: Bool?
    let openNow: Bool?
    let weekly: [DayDTO]?
    let attribution: String?

    struct DayDTO: Decodable {
        let day: String?
        let intervals: [IntervalDTO]?
    }

    struct IntervalDTO: Decodable {
        let open: String?
        let close: String?
    }

    enum CodingKeys: String, CodingKey {
        case text, weekly, attribution
        case is247 = "is_24_7"
        case openNow = "open_now"
    }
}
