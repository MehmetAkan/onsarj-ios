// Şemalar: `UserVehicle`, `DrivingProfile` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).

/// `GET /me/vehicles` yanıtı: eklenme sırasıyla araçlar.
struct UserVehicleListDTO: Codable {
    var vehicles: [UserVehicleDTO]
}

/// `UserVehicle`: kullanıcının garajındaki araç.
///
/// Kapasite, menzil ve tüketim backend'de batarya sağlığı ve tüketim çarpanı uygulanmış değerlerdir.
/// Zorunlu alanlar da isteğe bağlı çözülür: eksik alan eşlemede (`VehicleMapper`) yakalanır, hata hangi aracın hangi
/// alanında olduğunu söyler. `range_km`, `consumption_wh_per_km`, `consumption_multiplier`, `variant_id` ve
/// `created_at` çözülür ama Domain'e taşınmaz: menzil istemcide etkin profilden hesaplanır, çarpan arayüzde
/// kullanılmaz. Değişebilen alanlar `var`'dır: fixture yazma isteklerini bir backend gibi bu kayda uygular.
struct UserVehicleDTO: Codable {
    var id: String?
    var variantID: String?
    var make: String?
    var model: String?
    var variant: String?
    var modelYear: Int?
    var nickname: String?
    var batteryCapacityKwh: Double?
    var rangeKm: Int?
    var consumptionWhPerKm: Int?
    var connectors: [String]?
    var maxAcPowerKw: Double?
    var maxDcPowerKw: Double?
    var colorHex: String?
    var bodyType: String?
    var imageURL: String?
    var batteryHealthPercent: Int?
    var consumptionMultiplier: Double?
    var isDefault: Bool?
    var createdAt: String?
    var drivingProfiles: [DrivingProfileDTO]?
    var activeProfileID: String?

    /// JSON alan adları; eşleme hatası hangi alanın hatalı olduğunu bunlarla bildirir.
    enum CodingKeys: String, CodingKey {
        case id
        case variantID = "variant_id"
        case make
        case model
        case variant
        case modelYear = "model_year"
        case nickname
        case batteryCapacityKwh = "battery_capacity_kwh"
        case rangeKm = "range_km"
        case consumptionWhPerKm = "consumption_wh_per_km"
        case connectors
        case maxAcPowerKw = "max_ac_power_kw"
        case maxDcPowerKw = "max_dc_power_kw"
        case colorHex = "color_hex"
        case bodyType = "body_type"
        case imageURL = "image_url"
        case batteryHealthPercent = "battery_health_percent"
        case consumptionMultiplier = "consumption_multiplier"
        case isDefault = "is_default"
        case createdAt = "created_at"
        case drivingProfiles = "driving_profiles"
        case activeProfileID = "active_profile_id"
    }
}

/// `DrivingProfile`.
struct DrivingProfileDTO: Codable {
    var id: String?
    var name: String?
    /// kWh/100 km, bir ondalık.
    var consumptionKwhPer100Km: Double?
    var maxSpeedKmh: Int?
    var isStandard: Bool?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case consumptionKwhPer100Km = "consumption_kwh_per_100km"
        case maxSpeedKmh = "max_speed_kmh"
        case isStandard = "is_standard"
    }
}
