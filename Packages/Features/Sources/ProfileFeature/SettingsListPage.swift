import DesignSystem
import Localization
import SwiftUI
import UIKit

/// Ayarlar listesi (Ayarlar yalnızca kayıtlı kullanıcıya açılır, K-30 ek notu):
///
/// - Profil kartı: ad ve "Profili görüntüle" (Hesap sayfası), "Profili düzenle" (`EditProfilePage`).
/// - Sürüş: Araç, Şarj, Rotalama (başka özelliklerin sayfaları, `SettingsDestination`).
/// - Tercihler: Ekran ve görünüm; Gizlilik ve veri.
/// - Kaynaklar: Destek Merkezi (web sayfası; adresi tanımlı değilse satır yok); Hakkında.
/// - "Çıkış yap": onay ister; oturum kapanınca `onSignedOut` çağrılır.
/// - Alt bilgi: hesabın destek kimliği ve kopyala düğmesi; hesap okunamadıysa ya da kimlik yoksa yok.
struct SettingsListPage: View {
    let model: SettingsModel
    let account: AccountModel
    let supportURL: URL?
    let onOpenPage: (SettingsPage) -> Void
    let onOpen: (SettingsDestination) -> Void
    let onSignedOut: () -> Void
    let onClose: () -> Void

    @Environment(\.openURL) private var openURL
    @State private var isSignOutConfirmationPresented = false

    var body: some View {
        list
            .settingsPage(Text("settings.title", bundle: .onsarj), onBack: nil, onClose: onClose)
            .statusToast(
                model.notice.map { StatusToast($0.toastKind, message: $0.message, id: $0.id) },
                placement: .modalHeader(leadingButton: false),
                action: retryAction,
                visibleDuration: retryAction == nil ? StatusToast.defaultDuration : StatusToast.actionDuration,
                closeLabel: Text("common.close", bundle: .onsarj),
                onDismiss: model.dismissNotice
            )
            .accountFailureToast(account)
            .signOutConfirmation(isPresented: $isSignOutConfirmationPresented, onConfirm: signOut)
    }

    private var list: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                SettingsProfileCard(
                    account: account.account,
                    onView: { onOpenPage(.account) },
                    onEdit: { onOpenPage(.editProfile) }
                )
                SettingsSection("settings.section.driving") { drivingGroup }
                SettingsSection("settings.section.preferences") { preferencesGroup }
                SettingsSection("settings.section.resources") { infoGroup }
                signOutGroup
                if let supportID = account.account?.supportID {
                    supportFooter(supportID)
                }
            }
            .settingsContent()
        }
    }

    /// Araç, şarj ve rotalama.
    private var drivingGroup: some View {
        SettingsCard {
            SettingsRow(
                title: Text("settings.vehicle", bundle: .onsarj),
                icon: .settingsVehicle,
                iconTone: .blue,
                action: openVehicle
            )
            InsetDivider()
            SettingsRow(
                title: Text("settings.charging", bundle: .onsarj),
                icon: .settingsCharging,
                iconTone: .amber,
                action: { onOpen(.chargingNetworks) }
            )
            InsetDivider()
            SettingsRow(
                title: Text("settings.routing", bundle: .onsarj),
                icon: .settingsRouting,
                iconTone: .indigo,
                action: { onOpen(.planOptions) }
            )
        }
    }

    /// Ekran ve görünüm; gizlilik ve veri.
    private var preferencesGroup: some View {
        SettingsCard {
            SettingsRow(
                title: Text("settings.display", bundle: .onsarj),
                icon: .settingsDisplay,
                iconTone: .violet,
                action: { onOpenPage(.display) }
            )
            InsetDivider()
            SettingsRow(
                title: Text("settings.privacy", bundle: .onsarj),
                icon: .settingsPrivacy,
                iconTone: .gray,
                action: { onOpenPage(.privacy) }
            )
        }
    }

    /// Destek Merkezi (adresi tanımlıysa) ve Hakkında.
    private var infoGroup: some View {
        SettingsCard {
            if let supportURL {
                SettingsRow(
                    title: Text("settings.support", bundle: .onsarj),
                    icon: .settingsSupport,
                    iconTone: .purple,
                    accessory: .external(hint: "settings.externalLink.hint"),
                    action: { openURL(supportURL) }
                )
                InsetDivider()
            }
            SettingsRow(
                title: Text("settings.about", bundle: .onsarj),
                icon: .about,
                iconTone: .gray,
                action: { onOpenPage(.about) }
            )
        }
    }

    /// "Çıkış yap": kendi grubunda, kırmızı karolu.
    private var signOutGroup: some View {
        SettingsCard {
            SettingsRow(
                title: Text("account.signOut", bundle: .onsarj),
                icon: .signOut,
                iconTone: .red,
                accessory: .none,
                action: { isSignOutConfirmationPresented = true }
            )
            .disabled(account.isEndingSession)
        }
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

    private func signOut() {
        Task {
            if await account.signOut() { onSignedOut() }
        }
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

extension View {
    /// "Çıkış yapılsın mı?" onayı: "Çıkış yap" (yıkıcı) ve "Vazgeç".
    fileprivate func signOutConfirmation(isPresented: Binding<Bool>, onConfirm: @escaping () -> Void) -> some View {
        alert(Text("account.signOut.confirm", bundle: .onsarj), isPresented: isPresented) {
            Button(role: .destructive, action: onConfirm) {
                Text("account.signOut", bundle: .onsarj)
            }
            Button(role: .cancel) {
            } label: {
                Text("common.cancel", bundle: .onsarj)
            }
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
