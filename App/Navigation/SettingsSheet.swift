import DesignSystem
import GarageFeature
import ProfileFeature
import RoutePlanningFeature
import SwiftUI

/// Ayarlar modalı (ana sayfadaki menü düğmesi); tam yükseklikte.
///
/// Başka özelliklerin sayfaları (araç, şarj ağları, plan seçenekleri) Ayarlar'ın yığınında, o özelliklerin yığınsız
/// girişiyle açılır (CLAUDE.md 5.3 notu): Ayarlar yalnızca `SettingsDestination` bildirir, görünümü burası üretir ve
/// ona Ayarlar'ın yolunu ve modalı kapatan kapanışı verir. Geri okuyla listeye dönülür, X Ayarlar'ın tamamını kapatır.
/// Modal kapanınca ana sayfadaki araç kartı yeniden yüklenir (`RootView`).
struct SettingsSheet: View {
    let dependencies: AppDependencies
    let onClose: () -> Void

    var body: some View {
        SettingsView(
            vehicleRepository: dependencies.vehicleRepository,
            onClose: onClose,
            destination: destination
        )
        .presentationDragIndicator(.visible)
        .onsarjDynamicTypeRange()
    }

    @ViewBuilder
    private func destination(_ destination: SettingsDestination, path: Binding<NavigationPath>) -> some View {
        switch destination {
        case .vehicleSettings(let vehicleID):
            garageFlow(.vehicleSettings(vehicleID), path: path)
        case .addVehicle:
            garageFlow(.addVehicle, path: path)
        case .chargingNetworks:
            routePreferencesFlow(.chargingNetworks, path: path)
        case .planOptions:
            routePreferencesFlow(.planOptions, path: path)
        }
    }

    private func garageFlow(_ entry: GarageHostedFlow.Entry, path: Binding<NavigationPath>) -> some View {
        GarageHostedFlow(
            entry: entry,
            repository: dependencies.vehicleRepository,
            catalog: dependencies.vehicleCatalog,
            path: path,
            onClose: onClose
        )
    }

    private func routePreferencesFlow(
        _ entry: RoutePreferencesHostedFlow.Entry,
        path: Binding<NavigationPath>
    ) -> some View {
        RoutePreferencesHostedFlow(
            entry: entry,
            preferencesStore: dependencies.routePreferencesStore,
            networkCatalog: dependencies.chargingNetworkCatalog,
            path: path,
            onClose: onClose
        )
    }
}
