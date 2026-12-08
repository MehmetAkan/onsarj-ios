import DesignSystem
import Localization
import SwiftUI

/// Hesap silme açıklaması: neyin silineceği ve işlemin geri alınamayacağı; kırmızı "Hesabı kalıcı olarak sil".
///
/// Düğme sistem onayı ister. Silme başarılıysa `onDeleted` çağrılır (oturum kapanmış sayılır); başarısızsa sayfada
/// kalınır ve uyarı gösterilir.
struct AccountDeletionPage: View {
    let model: AccountModel
    let onDeleted: () -> Void
    let onBack: () -> Void
    let onClose: () -> Void

    @State private var isConfirmationPresented = false

    private static let deletedItems: [(key: LocalizedStringKey, icon: AppIcon)] = [
        ("account.delete.item.account", .settingsAccount),
        ("account.delete.item.vehicles", .settingsVehicle),
        ("account.delete.item.preferences", .settings),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                Text("account.delete.heading", bundle: .onsarj)
                    .font(Typography.sectionTitle)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                SettingsSection("account.delete.listTitle") {
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        ForEach(Self.deletedItems.indices, id: \.self) { index in
                            let item = Self.deletedItems[index]
                            Label {
                                Text(item.key, bundle: .onsarj)
                            } icon: {
                                item.icon
                            }
                            .font(Typography.body)
                            .foregroundStyle(Theme.textPrimary)
                        }
                    }
                }
                Text("account.delete.irreversible", bundle: .onsarj)
                    .font(Typography.bodyStrong)
                    .foregroundStyle(Theme.textError)
                SettingsActionButton(titleKey: "account.delete.confirmButton", isDestructive: true) {
                    isConfirmationPresented = true
                }
                .disabled(model.isEndingSession)
            }
            .settingsContent()
        }
        .settingsPage(Text("account.delete", bundle: .onsarj), onBack: onBack, onClose: onClose)
        .alert(Text("account.delete.confirm", bundle: .onsarj), isPresented: $isConfirmationPresented) {
            Button(role: .destructive, action: delete) {
                Text("common.delete", bundle: .onsarj)
            }
            Button(role: .cancel) {
            } label: {
                Text("common.cancel", bundle: .onsarj)
            }
        } message: {
            Text("account.delete.irreversible", bundle: .onsarj)
        }
        .accountFailureAlert(model)
    }

    private func delete() {
        Task {
            if await model.deleteAccount() { onDeleted() }
        }
    }
}
