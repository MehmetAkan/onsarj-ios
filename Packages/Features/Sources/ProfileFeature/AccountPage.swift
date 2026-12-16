import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Hesap: baş harf rozeti, ad ve telefon; ad soyad, telefon (salt okunur) ve (hesap destekliyorsa) e-posta satırları;
/// "Çıkış yap" ve en altta "Hesabı sil".
///
/// Ad ve e-posta değer modalıyla düzenlenir. Telefon giriş kimliğidir, uygulamadan değiştirilemez. "Çıkış yap" onay
/// ister; oturum kapanınca `onSignedOut` çağrılır. "Hesabı sil" önce ne silineceğini anlatan sayfayı açar.
struct AccountPage: View {
    let model: AccountModel
    let formatPhoneNumber: @MainActor (String) -> String
    let onOpenDeletion: () -> Void
    let onSignedOut: () -> Void
    let onBack: () -> Void
    let onClose: () -> Void

    @Environment(\.locale) private var locale
    @State private var editedField: AccountField?
    @State private var isSignOutConfirmationPresented = false
    /// Rozet yazıyla büyür (CLAUDE.md 6.7, `@ScaledMetric` istisnası).
    @ScaledMetric(relativeTo: .title) private var badgeSize = Spacing.xxxl + Spacing.lg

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
        .alert(
            Text("account.signOut.confirm", bundle: .onsarj),
            isPresented: $isSignOutConfirmationPresented
        ) {
            Button(role: .destructive, action: signOut) {
                Text("account.signOut", bundle: .onsarj)
            }
            Button(role: .cancel) {
            } label: {
                Text("common.cancel", bundle: .onsarj)
            }
        }
        .accountFailureToast(model)
    }

    private func content(_ account: UserAccount) -> some View {
        VStack(spacing: Spacing.xl) {
            identity(account)
            SettingsCard {
                SettingsRow(
                    title: Text("account.name", bundle: .onsarj), value: Text(verbatim: account.fullName ?? "")
                ) {
                    editedField = .name
                }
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
            SettingsActionButton(titleKey: "account.signOut") { isSignOutConfirmationPresented = true }
                .disabled(model.isEndingSession)
            SettingsActionButton(titleKey: "account.delete", isDestructive: true, action: onOpenDeletion)
                .padding(.top, Spacing.xl)
        }
        .settingsContent()
    }

    private func identity(_ account: UserAccount) -> some View {
        VStack(spacing: Spacing.sm) {
            Text(verbatim: AccountInitials.initials(of: account.fullName ?? "", locale: locale))
                .font(Typography.title)
                .foregroundStyle(Theme.onActionPrimary)
                .frame(width: badgeSize, height: badgeSize)
                .background(Theme.actionPrimary, in: Circle())
                .accessibilityHidden(true)
                .padding(.bottom, Spacing.xs)
            if let fullName = account.fullName {
                Text(verbatim: fullName)
                    .font(Typography.headline)
                    .foregroundStyle(Theme.textPrimary)
            }
            Text(verbatim: formatPhoneNumber(account.phoneNumber))
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.md)
        .accessibilityElement(children: .combine)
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

    private func signOut() {
        Task {
            if await model.signOut() { onSignedOut() }
        }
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
