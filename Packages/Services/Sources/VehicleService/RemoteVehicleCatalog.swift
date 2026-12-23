import Foundation
import Networking
import OnsarjDomain

/// Araç kataloğu, backend'den (`/vehicle-catalog/brands…`; token'sız).
///
/// Yanıtlar uygulama açık kaldıkça bellekte tutulur: aynı liste ikinci kez istenmez (katalog seyrek değişir; sayfa
/// geri gelince yeniden yüklenmez). Başarısız istek önbelleğe girmez, yeniden denenebilir. Marka sırası backend'indir
/// (ada göre); marka araması istemcidedir.
public actor RemoteVehicleCatalog: VehicleCatalog {
    private let client: APIClient
    private var brandList: [VehicleBrand]?
    private var modelLists: [VehicleBrand.ID: [VehicleModel]] = [:]
    private var variantLists: [VehicleModel: [VehicleVariant]] = [:]

    public init(client: APIClient) {
        self.client = client
    }

    public func brands() async throws -> [VehicleBrand] {
        if let brandList { return brandList }
        let brands = try VehicleCatalogMapper.brands(from: try await client.send(VehicleRequests.brands))
        brandList = brands
        return brands
    }

    public func models(of brandID: VehicleBrand.ID) async throws -> [VehicleModel] {
        if let models = modelLists[brandID] { return models }
        let models = try VehicleCatalogMapper.models(from: try await client.send(VehicleRequests.models(of: brandID)))
        modelLists[brandID] = models
        return models
    }

    public func variants(of model: VehicleModel) async throws -> [VehicleVariant] {
        if let variants = variantLists[model] { return variants }
        let list = try await client.send(VehicleRequests.variants(of: model))
        let variants = try VehicleCatalogMapper.variants(from: list, of: model)
        variantLists[model] = variants
        return variants
    }
}
