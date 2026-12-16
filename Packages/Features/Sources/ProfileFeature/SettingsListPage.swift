import DesignSystem
import Localization
import SwiftUI
import UIKit

/// Ayarlar listesi: gruplu kartlarda yalnızca sayfası olan satırlar ve altta destek kimliği.
///
/// - Hesap (Ayarlar yalnızca kayıtlı kullanıcıya açılır, K-30 ek notu); Araç, Şarj, Rotalama
///   (başka özelliklerin sayfaları,
///   `SettingsDestination`).
/// - Ekran ve görünüm; Gizlilik ve veri.
/// - Destek Merkezi (web sayfası; adresi tanımlı değilse satır yok); Hakkında.
/// - Alt bilgi: hesabın destek kimliği ve kopyala düğmesi; hesap okunamadıysa ya da kimlik yoksa yok.
struct SettingsListPage: View {
    let model: SettingsModel
    let account: AccountModel
    let supportURL: URL?
    let onOpenPage: (SettingsPage) -> Void
    let onOpen: (SettingsDestination) -> Void
    let onClose: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                SettingsCard {
                    SettingsRow(title: Text("settings.account", bundle: .onsarj), icon: .settingsAccount) {
                        onOpenPage(.account)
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
                if let supportID = account.account?.supportID {
                    supportFooter(supportID)
                }
            }
            .settingsContent()
        }
        .settingsPage(Text("settings.title", bundle: .onsarj), onBack: nil, onClose: onClose)
        .statusToast(
            model.notice.map { StatusToast($0.toastKind, message: $0.message, id: $0.id) },
            placement: .modalHeader(leadingButton: false),
            action: retryAction,
            visibleDuration: retryAction == nil ? StatusToast.defaultDuration : StatusToast.actionDuration,
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: model.dismissNotice
        )
    }

    /// Araç okunamadıysa bildirimdeki "Tekrar dene".
    private var retryAction: StatusToastAction? {
        guard model.notice?.kind == .vehicleLoadFailed else { return nil }
        return StatusToastAction(
            Text("common.retry", bundle: .onsarj), accessibilityIdentifier: "settings.vehicleLoadFailed.retry",
            perform: retryVehicle)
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
            CopyButton(Text("settings.supportID.copy", bundle: .onsarj)) {
                UIPasteboard.general.string = supportID
                model.supportIDCopied()
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// "Tekrar dene": bildirim kapanır, araç yeniden okunur.
    private func retryVehicle() {
        model.dismissNotice()
        openVehicle()
    }

    /// Etkin aracın ayarları; araç yoksa "Araç ekle".
    private func openVehicle() {
        Task {
            if let destination = await model.vehicleDestination() { onOpen(destination) }
        }
    }
}

extension SettingsNotice {
    fileprivate var toastKind: StatusToast.Kind {
        kind == .vehicleLoadFailed ? .error : .success
    }

    fileprivate var message: String {
        switch kind {
        case .vehicleLoadFailed: String(localized: "settings.vehicleLoadFailed", bundle: .onsarj)
        case .vehicleAdded: String(localized: "garage.vehicleAdded", bundle: .onsarj)
        case .supportIDCopied: String(localized: "settings.supportID.copied", bundle: .onsarj)
        }
    }
}
