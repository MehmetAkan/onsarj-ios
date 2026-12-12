// Şemalar: `VehicleBrand`, `VehicleModel`, `VehicleVariant` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
//
// Zorunlu alanlar da isteğe bağlı çözülür: eksik alan çözümlemede değil eşlemede (`VehicleCatalogMapper`) yakalanır,
// hata hangi kaydın hangi alanında olduğunu söyler. Fixture yanıtları aynı tiplerle kurar (`Encodable`).

/// `GET /vehicle-catalog/brands` yanıtı.
struct VehicleBrandListDTO: Codable {
    let brands: [VehicleBrandDTO]
}

/// `VehicleBrand`.
struct VehicleBrandDTO: Codable {
    let id: String?
    let name: String?
    let modelCount: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case modelCount = "model_count"
    }
}

/// `GET /vehicle-catalog/brands/{brand}/models` yanıtı.
struct VehicleModelListDTO: Codable {
    let models: [VehicleModelDTO]
}

/// `VehicleModel`.
struct VehicleModelDTO: Codable {
    let id: String?
    let brandID: String?
    let name: String?
    let bodyType: String?
    let variantCount: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case brandID = "brand_id"
        case name
        case bodyType = "body_type"
        case variantCount = "variant_count"
    }
}

/// `GET /vehicle-catalog/brands/{brand}/models/{model}/variants` yanıtı.
struct VehicleVariantListDTO: Codable {
    let variants: [VehicleVariantDTO]
}

/// `VehicleVariant`. `range_km`, `data_quality`, `revision` ve `source` çözülür ama arayüzde kullanılmaz: menzil
/// istemcide etkin profilden hesaplanır.
struct VehicleVariantDTO: Codable {
    let id: String?
    let make: String?
    let model: String?
    let variant: String?
    let modelYear: Int?
    let bodyType: String?
    /// Kullanılabilir (net) kapasite, kWh.
    let batteryCapacityKwh: Double?
    let rangeKm: Int?
    /// Referans (karma) tüketim, Wh/km.
    let consumptionWhPerKm: Int?
    let connectors: [String]?
    let maxAcPowerKw: Double?
    let maxDcPowerKw: Double?
    let imageURL: String?
    let dataQuality: String?
    let revision: Int?
    let source: String?
    /// Gösterilmesi gereken kaynak atfı.
    let attribution: String?

    enum CodingKeys: String, CodingKey {
        case id
        case make
        case model
        case variant
        case modelYear = "model_year"
        case bodyType = "body_type"
        case batteryCapacityKwh = "battery_capacity_kwh"
        case rangeKm = "range_km"
        case consumptionWhPerKm = "consumption_wh_per_km"
        case connectors
        case maxAcPowerKw = "max_ac_power_kw"
        case maxDcPowerKw = "max_dc_power_kw"
        case imageURL = "image_url"
        case dataQuality = "data_quality"
        case revision
        case source
        case attribution
    }
}
