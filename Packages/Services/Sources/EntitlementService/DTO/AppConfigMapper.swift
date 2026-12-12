import OnsarjDomain

/// `AppConfigDTO` → `AppConfig`. Tanınmayan soket türü ve kategori hata sayılmaz, atlanır (sözleşmenin genel kuralı).
enum AppConfigMapper {
    static func config(from dto: AppConfigDTO) -> AppConfig {
        AppConfig(
            features: dto.features,
            limits: dto.limits,
            planning: AppConfig.Planning(
                defaultMinSOCFraction: dto.planning.defaultMinSOCFraction,
                defaultMaxChargeSOCFraction: dto.planning.defaultMaxChargeSOCFraction,
                maxViaPoints: dto.planning.maxViaPoints),
            connectorTypes: dto.connectorTypes.compactMap(ConnectorType.init(rawValue:)),
            placeCategories: dto.placeCategories.compactMap(PlaceCategory.init(rawValue:)))
    }
}
