import OnsarjDomain
import SwiftUI

/// "Araç ekle" sayfalarının (marka → model → sürüm) ortak yönlendirmesi; gezinme kabından bağımsızdır.
///
/// İki kap aynı sayfaları bununla çizer: kendi yığınını kuran `GarageView` (ana sayfadan açılan modal) ve başka bir
/// özelliğin yığınında açılan `GarageHostedFlow`. Kaplar yalnızca yığının sahibinde ayrışır.
@MainActor
struct AddVehicleFlow {
    enum Destination: Hashable {
        case brands
        case models(VehicleBrand)
        case variants(VehicleModel)
    }

    let catalog: AddVehicleModel
    let push: (Destination) -> Void
    let pop: () -> Void
    /// Araç eklendi.
    let onAdded: () -> Void
    let onClose: () -> Void

    /// - Parameter onBack: `nil` ise sayfa akışın köküdür, geri oku yoktur.
    func brands(onBack: (() -> Void)?) -> some View {
        BrandListPage(model: catalog, onBack: onBack, onSelect: { push(.models($0)) }, onClose: onClose)
    }

    @ViewBuilder
    func destination(_ destination: Destination) -> some View {
        switch destination {
        case .brands:
            brands(onBack: pop)
        case .models(let brand):
            ModelListPage(
                model: catalog, brand: brand, onSelect: { push(.variants($0)) }, onBack: pop, onClose: onClose)
        case .variants(let vehicleModel):
            VariantListPage(model: catalog, vehicleModel: vehicleModel, onAdded: onAdded, onBack: pop, onClose: onClose)
        }
    }
}
