#if DEBUG
import Foundation
import Networking
import OnsarjDomain

/// Fixture kataloğunun tabloları (`fixtureVehicleCatalogJSON` ve `fixtureVehicleCatalogMoreVariantsJSON`): üç uç
/// noktanın kayıtları, sözleşmedeki şemalarla. Varyant marka ve modele `make` ve `model` adlarıyla bağlanır.
struct FixtureVehicleCatalogTables: Decodable {
    let brands: [VehicleBrandDTO]
    let models: [VehicleModelDTO]
    let variants: [VehicleVariantDTO]

    private init(brands: [VehicleBrandDTO], models: [VehicleModelDTO], variants: [VehicleVariantDTO]) {
        self.brands = brands
        self.models = models
        self.variants = variants
    }

    static func decode() throws -> FixtureVehicleCatalogTables {
        let decoder = JSONDecoder()
        let main = try decoder.decode(Self.self, from: Data(fixtureVehicleCatalogJSON.utf8))
        let more = try decoder.decode(VariantPart.self, from: Data(fixtureVehicleCatalogMoreVariantsJSON.utf8))
        return FixtureVehicleCatalogTables(
            brands: main.brands, models: main.models, variants: main.variants + more.variants)
    }

    /// İkinci dosyadaki varyant parçası.
    private struct VariantPart: Decodable {
        let variants: [VehicleVariantDTO]
    }
}

extension FixtureVehicleBackend {
    /// Katalog uç noktaları; `security: []`, token istemez.
    var catalogRoutes: [FixtureTransport.Route] {
        [
            .init(.get, "/vehicle-catalog/brands") { _ in self.brands() },
            .init(.get, "/vehicle-catalog/brands/{brand}/models") { self.models(Self.segment(2, of: $0)) },
            .init(.get, "/vehicle-catalog/brands/{brand}/models/{model}/variants") {
                self.variants(brand: Self.segment(2, of: $0), model: Self.segment(4, of: $0))
            },
        ]
    }

    /// Ada göre sıralı (Türkçe kurallarıyla).
    private func brands() -> FixtureTransport.Response {
        let sorted = catalog.brands.sorted { Self.isOrdered($0.name, $1.name) }
        return Self.encoded(200, VehicleBrandListDTO(brands: sorted))
    }

    private func models(_ brandID: String) -> FixtureTransport.Response {
        guard catalog.brands.contains(where: { $0.id == brandID }) else { return Self.notFound }
        let models = catalog.models.filter { $0.brandID == brandID }.sorted { Self.isOrdered($0.name, $1.name) }
        return Self.encoded(200, VehicleModelListDTO(models: models))
    }

    /// Yeni model yılından eskiye.
    private func variants(brand brandID: String, model modelID: String) -> FixtureTransport.Response {
        guard let brand = catalog.brands.first(where: { $0.id == brandID }),
            let model = catalog.models.first(where: { $0.id == modelID && $0.brandID == brandID })
        else { return Self.notFound }
        let variants = catalog.variants
            .filter { $0.make == brand.name && $0.model == model.name }
            .sorted { ($0.modelYear ?? 0) > ($1.modelYear ?? 0) }
        return Self.encoded(200, VehicleVariantListDTO(variants: variants))
    }

    /// Varyanttan oluşan araç kaydı: tek, standart ve etkin bir profil (varyantın referans tüketimi ve
    /// `DrivingProfile.defaultMaxSpeedKmh`), batarya sağlığı %100, takma ad yok.
    static func vehicle(from variant: VehicleVariantDTO, colorHex: String) -> UserVehicleDTO {
        let profileID = UUID().uuidString.lowercased()
        let consumption = VehicleCatalogMapper.kwhPer100Km(whPerKm: variant.consumptionWhPerKm ?? 0)
        let vehicle = UserVehicleDTO(
            id: UUID().uuidString.lowercased(),
            variantID: variant.id,
            make: variant.make,
            model: variant.model,
            variant: variant.variant,
            modelYear: variant.modelYear,
            nickname: nil,
            connectors: variant.connectors,
            maxAcPowerKw: variant.maxAcPowerKw,
            maxDcPowerKw: variant.maxDcPowerKw,
            colorHex: colorHex.uppercased(),
            bodyType: variant.bodyType,
            imageURL: variant.imageURL,
            batteryHealthPercent: 100,
            consumptionMultiplier: 1,
            isDefault: false,
            createdAt: Date.now.formatted(.iso8601),
            drivingProfiles: [
                DrivingProfileDTO(
                    id: profileID, name: standardProfileName, consumptionKwhPer100Km: consumption,
                    maxSpeedKmh: DrivingProfile.defaultMaxSpeedKmh, isStandard: true)
            ],
            activeProfileID: profileID
        )
        return withDerivedValues(vehicle, nominal: variant.batteryCapacityKwh ?? 0)
    }

    /// Backend'in yeni araçta standart profile verdiği ad (veri; istemci metni değil).
    private static let standardProfileName = "Standart"

    private static func isOrdered(_ lhs: String?, _ rhs: String?) -> Bool {
        (lhs ?? "").compare(rhs ?? "", options: .caseInsensitive, locale: Locale(identifier: "tr_TR"))
            == .orderedAscending
    }
}
#endif
