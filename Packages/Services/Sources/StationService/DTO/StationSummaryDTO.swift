// Şemalar: `StationSummary`, `StationMap`, `StationCluster` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).

/// `StationSummary`: haritadaki ve yakındaki istasyonlar listesindeki özet. Zorunlu alanlar da isteğe bağlı
/// çözülür; eksik alan eşlemede (`StationSummaryMapper`) yakalanır, hata hangi kaydın hangi alanında olduğunu söyler.
struct StationSummaryDTO: Codable {
    var id: String?
    var name: String?
    var longitude: Double?
    var latitude: Double?
    var networkID: String?
    var networkName: String?
    /// `https`; yoksa `null`. Fixture'da yerel dosya adresidir (K-23).
    var networkLogoURL: String?
    var maxPowerKw: Double?
    var connectorTypes: [String]?
    var evseCount: Int?
    /// `StationStatus`: `available | occupied | reserved | out_of_service | unknown`.
    var status: String?
    /// Yalnızca `GET /stations/nearby` yanıtında.
    var distanceM: Double?

    enum CodingKeys: String, CodingKey {
        case id, name, longitude, latitude, status
        case networkID = "network_id"
        case networkName = "network_name"
        case networkLogoURL = "network_logo_url"
        case maxPowerKw = "max_power_kw"
        case connectorTypes = "connector_types"
        case evseCount = "evse_count"
        case distanceM = "distance_m"
    }
}

/// `GET /stations/map` yanıtı. `clustered` `true` ise `clusters`, değilse `stations` doludur.
struct StationMapDTO: Codable {
    var stations: [StationSummaryDTO]?
    var clusters: [StationClusterDTO]?
    var clustered: Bool?
    /// Süzgece uyan toplam istasyon sayısı.
    var total: Int?
}

/// `StationCluster`: backend'in kümesi.
struct StationClusterDTO: Codable {
    var count: Int?
    var longitude: Double?
    var latitude: Double?
}

/// `GET /stations/nearby` yanıtı; her kayıt `distance_m` taşır.
struct StationSummaryListDTO: Codable {
    var stations: [StationSummaryDTO]
}
