import Foundation
import OnsarjDomain

/// `AppConfigDTO` → `AppConfig`. Tanınmayan soket türü, kategori ve yasal belge hata sayılmaz, atlanır (sözleşmenin
/// genel kuralı).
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
            placeCategories: dto.placeCategories.compactMap(PlaceCategory.init(rawValue:)),
            legalDocuments: (dto.legalDocuments ?? []).compactMap(legalDocument(from:)))
    }

    /// Sözleşmedeki sürüm uzunluğu (`LegalDocument.version`, 1–32).
    static let legalVersionLength = 1...32

    /// Tanınmayan tür, sözleşme dışı uzunlukta sürüm ya da `https` olmayan adres atlanır.
    static func legalDocument(from dto: LegalDocumentDTO) -> LegalDocument? {
        guard let kind = ConsentKind(rawValue: dto.kind), legalVersionLength.contains(dto.version.count),
            let url = URL(string: dto.url), url.scheme == "https"
        else { return nil }
        return LegalDocument(kind: kind, version: dto.version, url: url)
    }
}
