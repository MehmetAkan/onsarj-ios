/// Eklenebilecek araçların kataloğu: marka → model → varyant.
public protocol VehicleCatalog: Sendable {
    /// Tüm markalar, ada göre sıralı.
    func brands() async throws -> [VehicleBrand]

    /// Markanın modelleri.
    func models(of brandID: VehicleBrand.ID) async throws -> [VehicleModel]

    /// Modelin varyantları, yeni model yılından eskiye. Uç nokta markayı da ister; `model.brandID` kullanılır.
    func variants(of model: VehicleModel) async throws -> [VehicleVariant]
}
