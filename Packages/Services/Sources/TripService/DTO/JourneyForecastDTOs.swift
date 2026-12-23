// Şemalar: `JourneyDetail`, `JourneyForecast`, `ForecastPoint` (`Docs/Backend/onsarj-api.json`, K-10).
import Foundation

/// `JourneyForecast`: son konuma göre kalan yolun tahmini. Alanlar isteğe bağlı çözülür; eksik zorunlu alan eşlemede
/// tahmini geçersiz kılar (`nil`, yani tahmin yok).
struct JourneyForecastDTO: Codable, Equatable {
    let planID: String?
    let sequence: Int64?
    let onRoute: Bool?
    /// `measured` ya da `estimated`.
    let socSource: String?
    let currentSocFraction: Double?
    let remainingDistanceM: Double?
    let remainingDurationS: Double?
    let chargeStops: [ForecastPointDTO]?
    let destination: ForecastPointDTO?

    static let measured = "measured"

    enum CodingKeys: String, CodingKey {
        case sequence, destination
        case planID = "plan_id"
        case onRoute = "on_route"
        case socSource = "soc_source"
        case currentSocFraction = "current_soc_fraction"
        case remainingDistanceM = "remaining_distance_m"
        case remainingDurationS = "remaining_duration_s"
        case chargeStops = "charge_stops"
    }
}

/// `ForecastPoint`: kalan bir şarj durağı ya da hedef.
struct ForecastPointDTO: Codable, Equatable {
    /// Hedefte `null`.
    let stationID: String?
    let waypointIndex: Int?
    let arrivalSocFraction: Double?
    let eta: Date?
    let belowReserve: Bool?

    enum CodingKeys: String, CodingKey {
        case eta
        case stationID = "station_id"
        case waypointIndex = "waypoint_index"
        case arrivalSocFraction = "arrival_soc_fraction"
        case belowReserve = "below_reserve"
    }
}

/// `JourneyDetail` (`GET /journeys/{id}`): `Journey` alanları ve `forecast` (tahmin yoksa `null`).
struct JourneyDetailDTO: Codable, Equatable {
    let journey: JourneyDTO
    let forecast: JourneyForecastDTO?

    private enum CodingKeys: String, CodingKey {
        case forecast
    }

    init(journey: JourneyDTO, forecast: JourneyForecastDTO?) {
        self.journey = journey
        self.forecast = forecast
    }

    init(from decoder: any Decoder) throws {
        journey = try JourneyDTO(from: decoder)
        forecast = try decoder.container(keyedBy: CodingKeys.self)
            .decodeIfPresent(
                JourneyForecastDTO.self, forKey: .forecast)
    }

    func encode(to encoder: any Encoder) throws {
        try journey.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(forecast, forKey: .forecast)
    }
}
