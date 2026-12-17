// Şemalar: `StationSummary`, `RatingBrief` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).

/// `StationSummary`: haritadaki, yakındaki istasyonlar listesindeki ve plan durağındaki (`ChargeStop.station`)
/// istasyon özeti. Zorunlu alanlar da isteğe bağlı çözülür; eksik alan eşlemede (`StationSummaryMapper`) yakalanır,
/// hata hangi kaydın hangi alanında olduğunu söyler.
package struct StationSummaryDTO: Codable {
    package var id: String?
    package var name: String?
    package var longitude: Double?
    package var latitude: Double?
    package var networkID: String?
    package var networkName: String?
    /// `https`; yoksa `null`. Fixture'da yerel dosya adresidir (K-23).
    package var networkLogoURL: String?
    package var maxPowerKw: Double?
    package var connectorTypes: [String]?
    package var evseCount: Int?
    /// Canlı müsaitlik yoksa `null`.
    package var availableEvseCount: Int?
    /// `Amenity` değerleri; tanınmayan değer eşlemede atlanır.
    package var amenities: [String]?
    /// Oy yoksa `null`.
    package var rating: RatingBriefDTO?
    /// `StationStatus`: `available | occupied | reserved | out_of_service | unknown`.
    package var status: String?
    /// Yalnızca `GET /stations/nearby` yanıtında.
    package var distanceM: Double?

    enum CodingKeys: String, CodingKey {
        case id, name, longitude, latitude, status, amenities, rating
        case networkID = "network_id"
        case networkName = "network_name"
        case networkLogoURL = "network_logo_url"
        case maxPowerKw = "max_power_kw"
        case connectorTypes = "connector_types"
        case evseCount = "evse_count"
        case availableEvseCount = "available_evse_count"
        case distanceM = "distance_m"
    }

    package init() {}
}

/// `RatingBrief`: topluluk oylarının özeti.
package struct RatingBriefDTO: Codable {
    package var average: Double?
    package var count: Int?

    package init(average: Double?, count: Int?) {
        self.average = average
        self.count = count
    }
}
