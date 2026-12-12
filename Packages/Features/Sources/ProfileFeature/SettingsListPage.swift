import DesignSystem
import Localization
import SwiftUI
import UIKit

/// Ayarlar listesi: gruplu kartlarda yalnızca sayfası olan satırlar ve altta destek kimliği.
///
/// - Hesap (misafirde "Giriş yap / Kayıt ol"); Araç, Şarj, Rotalama (başka özelliklerin sayfaları,
///   `SettingsDestination`).
/// - Ekran ve görünüm; Gizlilik ve veri.
/// - Destek Merkezi (web sayfası; adresi tanımlı değilse satır yok); Hakkında.
/// - Alt bilgi: hesabın destek kimliği ve kopyala düğmesi; hesap okunamadıysa ya da kimlik yoksa yok.
struct SettingsListPage: View {
    let model: SettingsModel
    let account: AccountModel
    let supportURL: URL?
    let onSignIn: (() -> Void)?
    let onOpenPage: (SettingsPage) -> Void
    let onOpen: (SettingsDestination) -> Void
    let onClose: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                SettingsCard {
                    if let onSignIn {
                        SettingsRow(
                            title: Text("settings.signIn", bundle: .onsarj), icon: .settingsAccount, action: onSignIn)
                    } else {
                        SettingsRow(title: Text("settings.account", bundle: .onsarj), icon: .settingsAccount) {
                            onOpenPage(.account)
                        }
                    }
                    InsetDivider()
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
                    InsetDivider()
                    SettingsRow(title: Text("settings.privacy", bundle: .onsarj), icon: .settingsPrivacy) {
                        onOpenPage(.privacy)
                    }
                }
                SettingsCard {
                    if let supportURL {
                        SettingsRow(
                            title: Text("settings.support", bundle: .onsarj),
                            icon: .settingsSupport,
                            accessory: .external(hint: "settings.externalLink.hint"),
                            action: { openURL(supportURL) }
                        )
                        InsetDivider()
                    }
                    SettingsRow(title: Text("settings.about", bundle: .onsarj), icon: .about) { onOpenPage(.about) }
                }
                if onSignIn == nil, let supportID = account.account?.supportID {
                    supportFooter(supportID)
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

    /// "Destek için hesap kimliğiniz: 3052735" ve kopyala düğmesi.
    private func supportFooter(_ supportID: String) -> some View {
        HStack(spacing: Spacing.xs) {
            Text(String(format: String(localized: "settings.supportID", bundle: .onsarj), supportID))
                .font(Typography.secondary)
                .monospacedDigit()
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .textSelection(.enabled)
            CopyButton(
                Text("settings.supportID.copy", bundle: .onsarj),
                copiedLabel: Text("settings.supportID.copied", bundle: .onsarj)
            ) {
                UIPasteboard.general.string = supportID
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// Etkin aracın ayarları; araç yoksa "Araç ekle".
    private func openVehicle() {
        Task {
            if let destination = await model.vehicleDestination() { onOpen(destination) }
        }
    }
}
