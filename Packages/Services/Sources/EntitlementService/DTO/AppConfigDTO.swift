/// Şema: `AppConfig` (`GET /app-config`). Yalnızca uygulamanın kullandığı alanlar taşınır; `api_version`,
/// `country_codes`, `energy_model_version` ve `notifications` kullanılmaz.
///
/// `Encodable` de: son bilinen değer cihazda bu biçimde, sözleşmedeki adlarla saklanır.
struct AppConfigDTO: Codable, Sendable, Equatable {
    struct Planning: Codable, Sendable, Equatable {
        let defaultMinSOCFraction: Double
        let defaultMaxChargeSOCFraction: Double
        let maxViaPoints: Int

        enum CodingKeys: String, CodingKey {
            case defaultMinSOCFraction = "default_min_soc_fraction"
            case defaultMaxChargeSOCFraction = "default_max_charge_soc_fraction"
            case maxViaPoints = "max_via_points"
        }
    }

    let features: [String: Bool]
    let limits: [String: Int]
    let planning: Planning
    /// Şema: `ConnectorType`; tanınmayan değerler eşlemede atlanır.
    let connectorTypes: [String]
    /// Şema: `PlaceCategory`; tanınmayan değerler eşlemede atlanır.
    let placeCategories: [String]
    /// B-24, sözleşmede henüz yok: alan gelmezse `nil` ve rıza ekranları gösterilmez.
    let legalDocuments: [LegalDocumentDTO]?

    enum CodingKeys: String, CodingKey {
        case features
        case limits
        case planning
        case connectorTypes = "connector_types"
        case placeCategories = "place_categories"
        case legalDocuments = "legal_documents"
    }
}

/// Şema: `LegalDocument` (`AppConfig.legal_documents`, B-24): belge türü, güncel sürümü ve metnin adresi. Sunucuda
/// belge tanımlı değilse liste boştur (`[]`).
struct LegalDocumentDTO: Codable, Sendable, Equatable {
    let kind: String
    let version: String
    let url: String

    enum CodingKeys: String, CodingKey {
        case kind
        case version
        case url
    }
}
