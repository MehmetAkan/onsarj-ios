import OnsarjDomain
import SwiftUI

/// Plan seçenekleri, şarj ağları ve ağ seçici sayfalarının ortak yönlendirmesi; gezinme kabından bağımsızdır.
///
/// İki kap aynı sayfaları bununla çizer: kendi yığınını kuran `PlanOptionsView` (ana sayfadan açılan modal) ve
/// başka bir özelliğin yığınında açılan `RoutePreferencesHostedFlow` (ör. Ayarlar). Kaplar yalnızca yığının
/// sahibinde ayrışır: itme ve geri alma kapanışları kabın kendi yolunu veya ev sahibinin yolunu değiştirir.
@MainActor
struct RoutePreferencesFlow {
    enum Destination: Hashable {
        case networks
        case picker(NetworkPickerMode)
    }

    let model: RoutePreferencesModel
    let catalog: any ChargingNetworkCatalog
    let push: (Destination) -> Void
    let pop: () -> Void
    let onClose: () -> Void

    /// - Parameter onBack: `nil` ise sayfa yığının köküdür, geri oku yoktur.
    func planOptions(onBack: (() -> Void)?) -> some View {
        PlanOptionsPage(model: model, onEditNetworks: { push(.networks) }, onBack: onBack, onClose: onClose)
    }

    func networks(onBack: @escaping () -> Void) -> some View {
        ChargingNetworksView(model: model, onAdd: { push(.picker($0)) }, onBack: onBack, onClose: onClose)
    }

    @ViewBuilder
    func destination(_ destination: Destination) -> some View {
        switch destination {
        case .networks:
            networks(onBack: pop)
        case .picker(let mode):
            NetworkPickerView(
                model: NetworkPickerModel(mode: mode, preferences: model, catalog: catalog),
                onBack: pop,
                onClose: onClose
            )
        }
    }
}
