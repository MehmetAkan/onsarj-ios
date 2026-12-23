import Foundation
import OnsarjDomain

/// Katalog kaydı Domain modeline eşlenemedi: kaydın türü, sırası ve eksik alanın JSON adı.
struct VehicleCatalogMappingError: Error, Equatable {
    enum Record: Equatable {
        case brand
        case model
        case variant
    }

    let record: Record
    let index: Int
    let field: String
}

/// Katalog DTO'larını Domain modellerine çevirir.
///
/// - Kimlik, ad ve sayısal alanlar zorunludur; eksikse `VehicleCatalogMappingError`.
/// - Tanınmayan kasa tipi `other`, tanınmayan konnektör atlanır.
/// - Tüketim Wh/km'den kWh/100 km'ye çevrilir (÷10, bir ondalık).
/// - Logo sözleşmede yoktur (`logoURL` `nil`); görsel adresi yalnızca `https` ise kullanılır.
/// - Boş atıf ve boş varyant adı `nil` sayılır.
enum VehicleCatalogMapper {
    static func brands(from list: VehicleBrandListDTO) throws -> [VehicleBrand] {
        try list.brands.enumerated()
            .map { index, dto in
                let missing = { VehicleCatalogMappingError(record: .brand, index: index, field: $0) }
                guard let id = dto.id else { throw missing("id") }
                guard let name = dto.name else { throw missing("name") }
                guard let count = dto.modelCount else { throw missing("model_count") }
                return VehicleBrand(id: VehicleBrand.ID(id), name: name, logoURL: nil, modelCount: count)
            }
    }

    static func models(from list: VehicleModelListDTO) throws -> [VehicleModel] {
        try list.models.enumerated()
            .map { index, dto in
                let missing = { VehicleCatalogMappingError(record: .model, index: index, field: $0) }
                guard let id = dto.id else { throw missing("id") }
                guard let brandID = dto.brandID else { throw missing("brand_id") }
                guard let name = dto.name else { throw missing("name") }
                return VehicleModel(
                    id: VehicleModel.ID(id),
                    brandID: VehicleBrand.ID(brandID),
                    name: name,
                    bodyType: dto.bodyType.flatMap(BodyType.init(rawValue:)) ?? .other
                )
            }
    }

    /// - Parameter model: Varyantların istendiği model; yanıt modelin kimliğini taşımaz.
    static func variants(from list: VehicleVariantListDTO, of model: VehicleModel) throws -> [VehicleVariant] {
        try list.variants.enumerated()
            .map { index, dto in
                let missing = { (name: String) in
                    VehicleCatalogMappingError(record: .variant, index: index, field: name)
                }
                guard let id = dto.id else { throw missing("id") }
                guard let year = dto.modelYear else { throw missing("model_year") }
                guard let capacity = dto.batteryCapacityKwh else { throw missing("battery_capacity_kwh") }
                guard let connectors = dto.connectors else { throw missing("connectors") }
                guard let consumption = dto.consumptionWhPerKm else { throw missing("consumption_wh_per_km") }
                return VehicleVariant(
                    id: VehicleVariant.ID(id),
                    modelID: model.id,
                    name: nonEmpty(dto.variant),
                    modelYear: year,
                    batteryCapacityKwh: capacity,
                    connectors: connectors.compactMap(ConnectorType.init(rawValue:)),
                    maxAcPowerKw: dto.maxAcPowerKw,
                    maxDcPowerKw: dto.maxDcPowerKw,
                    referenceConsumptionKwhPer100Km: kwhPer100Km(whPerKm: consumption),
                    imageURL: httpsURL(dto.imageURL),
                    attribution: nonEmpty(dto.attribution)
                )
            }
    }

    /// Wh/km → kWh/100 km: 1 Wh/km = 0,1 kWh/100 km; bir ondalığa yuvarlanır.
    static func kwhPer100Km(whPerKm: Int) -> Double {
        DrivingProfile.roundedConsumption(Double(whPerKm) / 10)
    }

    private static func nonEmpty(_ string: String?) -> String? {
        guard let trimmed = string?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private static func httpsURL(_ string: String?) -> URL? {
        guard let string, let url = URL(string: string), url.scheme?.lowercased() == "https",
            let host = url.host, !host.isEmpty
        else { return nil }
        return url
    }
}
