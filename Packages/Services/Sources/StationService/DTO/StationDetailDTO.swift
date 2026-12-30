// Şemalar: `StationDetail`, `Evse`, `Connector`, `RatingSummary`, `RecentReports`
// (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import StationDTO

/// `StationDetail`: özet (`StationSummary`) alanlarının üstüne adres, erişim, üniteler, puan ve kaynak bilgisi. Özet
/// alanları aynı JSON nesnesindedir (`allOf`). `country_code`, `time_zone`, `source`, `source_updated_at` ve
/// `updated_at` çözülür ama Domain'e taşınmaz: ekranda karşılıkları yok.
struct StationDetailDTO: Codable {
    var summary: StationSummaryDTO
    var address: String?
    var city: String?
    var countryCode: String?
    var timeZone: String?
    /// `public | restricted | unknown`.
    var accessType: String?
    var operatorName: String?
    var greenEnergy: Bool?
    var isFavorite: Bool?
    var rating: RatingSummaryDTO?
    var myRating: Int?
    var evses: [EvseDTO]?
    var source: String?
    var attribution: String?
    /// RFC 3339; eşlemede çözülür, geçersizse yok sayılır.
    var sourceUpdatedAt: String?
    var lastVerifiedAt: String?
    var updatedAt: String?
    /// Saat başına yuvarlı; bu uygulamayla son tamamlanan şarj (1.7.0).
    var lastChargedAt: String?
    /// Saat başına yuvarlı; sürücünün sorunsuz bildirdiği son şarj (1.7.0).
    var lastSuccessfulChargeAt: String?
    /// Son 7 günün sorun bildirimleri; en az iki kullanıcı bildirmedikçe `null` (1.7.0).
    var recentReports: RecentReportsDTO?

    enum CodingKeys: String, CodingKey {
        case address, city, rating, evses, source, attribution
        case countryCode = "country_code"
        case timeZone = "time_zone"
        case accessType = "access_type"
        case operatorName = "operator_name"
        case greenEnergy = "green_energy"
        case isFavorite = "is_favorite"
        case myRating = "my_rating"
        case sourceUpdatedAt = "source_updated_at"
        case lastVerifiedAt = "last_verified_at"
        case updatedAt = "updated_at"
        case lastChargedAt = "last_charged_at"
        case lastSuccessfulChargeAt = "last_successful_charge_at"
        case recentReports = "recent_reports"
    }

    init(summary: StationSummaryDTO) {
        self.summary = summary
    }

    init(from decoder: any Decoder) throws {
        summary = try StationSummaryDTO(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        address = try container.decodeIfPresent(String.self, forKey: .address)
        city = try container.decodeIfPresent(String.self, forKey: .city)
        countryCode = try container.decodeIfPresent(String.self, forKey: .countryCode)
        timeZone = try container.decodeIfPresent(String.self, forKey: .timeZone)
        accessType = try container.decodeIfPresent(String.self, forKey: .accessType)
        operatorName = try container.decodeIfPresent(String.self, forKey: .operatorName)
        greenEnergy = try container.decodeIfPresent(Bool.self, forKey: .greenEnergy)
        isFavorite = try container.decodeIfPresent(Bool.self, forKey: .isFavorite)
        rating = try container.decodeIfPresent(RatingSummaryDTO.self, forKey: .rating)
        myRating = try container.decodeIfPresent(Int.self, forKey: .myRating)
        evses = try container.decodeIfPresent([EvseDTO].self, forKey: .evses)
        source = try container.decodeIfPresent(String.self, forKey: .source)
        attribution = try container.decodeIfPresent(String.self, forKey: .attribution)
        sourceUpdatedAt = try container.decodeIfPresent(String.self, forKey: .sourceUpdatedAt)
        lastVerifiedAt = try container.decodeIfPresent(String.self, forKey: .lastVerifiedAt)
        updatedAt = try container.decodeIfPresent(String.self, forKey: .updatedAt)
        lastChargedAt = try container.decodeIfPresent(String.self, forKey: .lastChargedAt)
        lastSuccessfulChargeAt = try container.decodeIfPresent(String.self, forKey: .lastSuccessfulChargeAt)
        recentReports = try container.decodeIfPresent(RecentReportsDTO.self, forKey: .recentReports)
    }

    func encode(to encoder: any Encoder) throws {
        try summary.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(address, forKey: .address)
        try container.encode(city, forKey: .city)
        try container.encode(countryCode, forKey: .countryCode)
        try container.encode(timeZone, forKey: .timeZone)
        try container.encode(accessType, forKey: .accessType)
        try container.encode(operatorName, forKey: .operatorName)
        try container.encode(greenEnergy, forKey: .greenEnergy)
        try container.encode(isFavorite, forKey: .isFavorite)
        try container.encode(rating, forKey: .rating)
        try container.encode(myRating, forKey: .myRating)
        try container.encode(evses, forKey: .evses)
        try container.encode(source, forKey: .source)
        try container.encode(attribution, forKey: .attribution)
        try container.encode(sourceUpdatedAt, forKey: .sourceUpdatedAt)
        try container.encode(lastVerifiedAt, forKey: .lastVerifiedAt)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encode(lastChargedAt, forKey: .lastChargedAt)
        try container.encode(lastSuccessfulChargeAt, forKey: .lastSuccessfulChargeAt)
        try container.encode(recentReports, forKey: .recentReports)
    }
}

/// `RecentReports`: son 7 günün sorun bildirimlerinin özeti.
struct RecentReportsDTO: Codable {
    var lastReportedAt: String?
    /// `StationReportKind` değerleri; çok bildirilen önce.
    var kinds: [String]?
    var count7d: Int?
    var resolvedAt: String?

    enum CodingKeys: String, CodingKey {
        case kinds
        case lastReportedAt = "last_reported_at"
        case count7d = "count_7d"
        case resolvedAt = "resolved_at"
    }
}

/// `Evse`: aynı anda tek aracı şarj eden ünite; birden çok konnektörü olabilir.
struct EvseDTO: Codable {
    var id: String?
    /// `StationStatus`.
    var status: String?
    var statusObservedAt: String?
    var connectors: [ConnectorDTO]?

    enum CodingKeys: String, CodingKey {
        case id, status, connectors
        case statusObservedAt = "status_observed_at"
    }
}

/// `Connector`: ünitedeki bir konnektör.
struct ConnectorDTO: Codable {
    var id: String?
    var connectorType: String?
    /// `CurrentType`; ekranda karşılığı yok.
    var currentType: String?
    var maxPowerKw: Double?

    enum CodingKeys: String, CodingKey {
        case id
        case connectorType = "connector_type"
        case currentType = "current_type"
        case maxPowerKw = "max_power_kw"
    }
}

/// `RatingSummary`: topluluk oyları. `distribution` "1"…"5" puanının oy sayısıdır; yalnızca oy sayfası kullanır.
struct RatingSummaryDTO: Codable {
    var average: Double?
    var count: Int?
    var distribution: [String: Int]?
}
