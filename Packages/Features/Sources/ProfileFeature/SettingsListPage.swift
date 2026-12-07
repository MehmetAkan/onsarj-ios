import DesignSystem
import Localization
import SwiftUI

/// Ayarlar listesi: gruplu kartlarda yalnızca sayfası olan satırlar.
///
/// - Araç, Şarj, Rotalama: başka özelliklerin sayfaları (`SettingsDestination`).
/// - Ekran ve görünüm.
/// - Hakkında.
struct SettingsListPage: View {
    let model: SettingsModel
    let onOpenPage: (SettingsPage) -> Void
    let onOpen: (SettingsDestination) -> Void
    let onClose: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                SettingsCard {
                    SettingsRow(
                        title: Text("settings.vehicle", bundle: .onsarj), icon: .settingsVehicle, action: openVehicle)
                    InsetDivider()
                    SettingsRow(title: Text("settings.charging", bundle: .onsarj), icon: .settingsCharging) {
                        onOpen(.chargingNetworks)
                    }
                    InsetDivider()
                    SettingsRow(title: Text("settings.routing", bundle: .onsarj), icon: .settingsRouting) {
                        onOpen(.planOptions)
                    }
                }
                SettingsCard {
                    SettingsRow(title: Text("settings.display", bundle: .onsarj), icon: .settingsDisplay) {
                        onOpenPage(.display)
                    }
                }
                SettingsCard {
                    SettingsRow(title: Text("settings.about", bundle: .onsarj), icon: .about) { onOpenPage(.about) }
                }
            }
            .settingsContent()
        }
        .settingsPage(Text("settings.title", bundle: .onsarj), onBack: nil, onClose: onClose)
        .alert(
            Text("settings.vehicleLoadFailed", bundle: .onsarj),
            isPresented: Binding(get: { model.isVehicleLoadFailed }, set: { model.isVehicleLoadFailed = $0 })
        ) {
            Button(action: openVehicle) {
                Text("common.retry", bundle: .onsarj)
            }
            Button(role: .cancel) {
            } label: {
                Text("common.cancel", bundle: .onsarj)
            }
        }
    }

    /// Etkin aracın ayarları; araç yoksa "Araç ekle".
    private func openVehicle() {
        Task {
            if let destination = await model.vehicleDestination() { onOpen(destination) }
        }
    }
}
