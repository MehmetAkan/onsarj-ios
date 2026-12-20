import DesignSystem
import Localization
import OnsarjCore
import OnsarjDomain
import SwiftUI

/// Profili düzenle: üstte baş harf rozeti, altında ad ve soyad alanları (etiket solda, alan sağda). Sağ üstteki onay
/// düğmesi adı kaydeder ve Ayarlar'a döner; geri oku değişikliği bırakır.
///
/// Profil fotoğrafı yok (backend'de alanı yok, `Docs/Backend/backend-eksikler.md`); rozet baş harfleri gösterir.
struct EditProfilePage: View {
    let account: AccountModel
    let onBack: () -> Void

    @State private var model: EditProfileModel
    @Environment(\.locale) private var locale
    @FocusState private var focusedField: Field?
    /// Rozet yazıyla büyür (CLAUDE.md 6.7, `@ScaledMetric` istisnası).
    @ScaledMetric(relativeTo: .largeTitle) private var badgeSize = Spacing.xxxl * 2

    private enum Field {
        case first
        case last
    }

    init(account: AccountModel, onBack: @escaping () -> Void) {
        self.account = account
        self.onBack = onBack
        _model = State(initialValue: EditProfileModel(account: account))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                badge
                nameCard
            }
            .settingsContent()
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .top, spacing: 0) {
            ModalHeader(
                Text("settings.profile.edit", bundle: .onsarj),
                backLabel: Text("common.back", bundle: .onsarj),
                onBack: onBack,
                trailingAction: ModalHeader.CircleAction(
                    icon: .checkmark,
                    label: Text("common.save", bundle: .onsarj),
                    isEnabled: model.canSave,
                    action: save
                )
            )
            .background(Theme.backgroundSheet)
        }
        .background(Theme.backgroundSheet.ignoresSafeArea())
        .hidesNavigationBar()
        .accountFailureToast(account)
    }

    private var badge: some View {
        Text(verbatim: NameInitials.initials(of: model.displayName, locale: locale))
            .font(Typography.display)
            .foregroundStyle(Theme.onActionPrimary)
            .frame(width: badgeSize, height: badgeSize)
            .background(Theme.actionPrimary, in: Circle())
            .accessibilityHidden(true)
            .frame(maxWidth: .infinity)
            .padding(.top, Spacing.sm)
    }

    private var nameCard: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SettingsCard {
                Grid(alignment: .leading, horizontalSpacing: Spacing.lg, verticalSpacing: 0) {
                    row("signup.name.placeholder.first", text: firstName, field: .first, contentType: .givenName)
                    Divider().overlay(Theme.borderSubtle).gridCellUnsizedAxes(.horizontal)
                    row("signup.name.placeholder.last", text: lastName, field: .last, contentType: .familyName)
                }
                .padding(.horizontal, Spacing.lg)
            }
            if model.isTooLong {
                Text(verbatim: tooLongMessage)
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textError)
                    .padding(.horizontal, Spacing.lg)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// Otomatik düzeltme kapalıdır: isimleri "düzelterek" bozar.
    private func row(
        _ labelKey: LocalizedStringKey,
        text: Binding<String>,
        field: Field,
        contentType: UITextContentType
    ) -> some View {
        GridRow {
            Text(labelKey, bundle: .onsarj)
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
            TextField(text: text) { Text(labelKey, bundle: .onsarj) }
                .font(Typography.body)
                .foregroundStyle(Theme.textPrimary)
                .textContentType(contentType)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(field == .first ? .next : .done)
                .focused($focusedField, equals: field)
                .onSubmit { focusedField = field == .first ? .last : nil }
                .frame(minHeight: Spacing.minTapTarget)
                .padding(.vertical, Spacing.xs)
        }
    }

    private var firstName: Binding<String> {
        Binding(get: { model.firstName }, set: { model.updateFirstName($0) })
    }

    private var lastName: Binding<String> {
        Binding(get: { model.lastName }, set: { model.updateLastName($0) })
    }

    private var tooLongMessage: String {
        let format = String(localized: "signup.name.error.tooLong", bundle: .onsarj)
        return String.localizedStringWithFormat(format, PersonName.maxLength)
    }

    private func save() {
        focusedField = nil
        Task {
            if await model.save() { onBack() }
        }
    }
}
