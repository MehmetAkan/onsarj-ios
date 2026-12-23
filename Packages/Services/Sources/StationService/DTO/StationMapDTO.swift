// Şemalar: `StationMap`, `StationCluster` (`Docs/Backend/onsarj-api.json`, K-10 ek notu). Özet (`StationSummary`)
// `StationDTO` hedefindedir; plan durakları da aynı özeti kullanır.
import StationDTO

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
    var expansionZoom: Int?

    enum CodingKeys: String, CodingKey {
        case count, longitude, latitude
        case expansionZoom = "expansion_zoom"
    }
}

/// `GET /stations/nearby` yanıtı; her kayıt `distance_m` taşır.
struct StationSummaryListDTO: Codable {
    var stations: [StationSummaryDTO]
}
