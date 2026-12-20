import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Hesap: "Temel bilgiler" bölümünde ad soyad, telefon (salt okunur) ve (hesap destekliyorsa) e-posta; altta kendi
/// grubunda kırmızı "Hesabı sil". Ad ve profil rozeti Ayarlar listesinin profil kartındadır, "Çıkış yap" listenin
/// sonundadır.
///
/// Ad soyad satırı Profili düzenle sayfasını açar (`onEditName`); e-posta değer modalıyla düzenlenir. Telefon giriş
/// kimliğidir, uygulamadan değiştirilemez. "Hesabı sil" önce ne silineceğini anlatan sayfayı açar.
struct AccountPage: View {
    let model: AccountModel
    let formatPhoneNumber: @MainActor (String) -> String
    let onEditName: () -> Void
    let onOpenDeletion: () -> Void
    let onBack: () -> Void
    let onClose: () -> Void

    @State private var editedField: AccountField?

    var body: some View {
        ScrollView {
            switch model.phase {
            case .loading:
                ProgressView().padding(.top, Spacing.xxl)
            case .failed:
                failure
            case .loaded:
                if let account = model.account {
                    content(account)
                }
            }
        }
        .settingsPage(Text("settings.account", bundle: .onsarj), onBack: onBack, onClose: onClose)
        .sheet(item: $editedField) { field in
            if let account = model.account {
                AccountValueSheet(field: field, account: account) { value in
                    await model.save(field, value: value)
                    editedField = nil
                }
            }
        }
        .accountFailureToast(model)
    }

    private func content(_ account: UserAccount) -> some View {
        VStack(spacing: Spacing.xl) {
            personalSection(account)
            deleteGroup
        }
        .settingsContent()
    }

    /// "Temel bilgiler": ad soyad, telefon ve (hesap destekliyorsa) e-posta.
    private func personalSection(_ account: UserAccount) -> some View {
        SettingsSection("account.section.personal") {
            SettingsCard {
                SettingsRow(
                    title: Text("account.name", bundle: .onsarj),
                    value: Text(verbatim: account.fullName ?? ""),
                    action: onEditName
                )
                InsetDivider()
                SettingsInfoRow(
                    title: Text("account.phone", bundle: .onsarj),
                    value: Text(verbatim: formatPhoneNumber(account.phoneNumber)),
                    note: Text("account.phone.note", bundle: .onsarj)
                )
                if model.supportsEmail {
                    InsetDivider()
                    SettingsRow(title: Text("account.email", bundle: .onsarj), value: emailValue(account)) {
                        editedField = .email
                    }
                }
            }
        }
    }

    /// Kendi grubunda kırmızı "Hesabı sil"; ne silineceğini anlatan sayfayı açar.
    private var deleteGroup: some View {
        SettingsCard {
            SettingsRow(
                title: Text("account.delete", bundle: .onsarj),
                accessory: .none,
                isDestructive: true,
                action: onOpenDeletion
            )
        }
    }

    private func emailValue(_ account: UserAccount) -> Text {
        if let email = account.email {
            Text(verbatim: email)
        } else {
            Text("account.email.add", bundle: .onsarj)
        }
    }

    private var failure: some View {
        VStack(spacing: Spacing.md) {
            Text("account.loadFailed", bundle: .onsarj)
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            PrimaryButton("common.retry", bundle: .onsarj) {
                Task { await model.load() }
            }
        }
        .padding(Spacing.screenMargin)
    }
}

extension View {
    /// Hesap işlemi başarısız olunca sayfanın üstünde, geri okunun yanında kırmızı bildirim (`StatusToast`).
    func accountFailureToast(_ model: AccountModel) -> some View {
        statusToast(
            model.failure.map { StatusToast(.error, message: $0.kind.message, id: $0.id) },
            placement: .modalHeader(leadingButton: true),
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: model.dismissFailure
        )
    }
}

extension AccountModel.Failure.Kind {
    fileprivate var message: String {
        switch self {
        case .save: String(localized: "account.failure.save", bundle: .onsarj)
        case .signOut: String(localized: "account.failure.signOut", bundle: .onsarj)
        case .delete: String(localized: "account.failure.delete", bundle: .onsarj)
        }
    }
}
