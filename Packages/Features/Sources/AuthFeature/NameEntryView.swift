import DesignSystem
import Localization
import SwiftUI

/// Ad ve soyad ekranı: kayıt akışının son adımı, SMS kodu doğrulandıktan sonra gelir.
///
/// **Bu ekrandan geri dönülemez ve ekran kapatılamaz.** Oturum artık kayıtlıdır ve ad girilmeden akış bitmez (K-30);
/// kod tek kullanımlıktır. Ekran akışın köküne geçer, üst çubukta geri ya da X yoktur ve modal aşağı çekilerek
/// kapanmaz. Uygulama bu adımda kapanırsa açılışta yine bu ekran gösterilir.
struct NameEntryView: View {
    private enum Field {
        case first
        case last
    }

    @State private var model: NameEntryModel
    @FocusState private var focusedField: Field?

    init(model: NameEntryModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ScrollView {
            content
        }
        .safeAreaInset(edge: .bottom) {
            continueButton
        }
        .safeAreaInset(edge: .top) {
            SignInHeader(titleKey: "signup.name.navTitle", chrome: SignInStepChrome())
        }
        .background(Theme.backgroundPrimary.ignoresSafeArea())
        .hidesNavigationBar()
        .onAppear {
            focusedField = .first
        }
        .statusToast(
            model.saveFailure.map {
                StatusToast(
                    .error, message: String(localized: "signup.name.error.saveFailed", bundle: .onsarj), id: $0)
            },
            placement: SignInStepChrome().toastPlacement,
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: model.dismissSaveFailure
        )
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            IconBadge(image: Image("user-entry-icon", bundle: .module))

            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("signup.name.title", bundle: .onsarj)
                    .font(Typography.title)
                    .foregroundStyle(Theme.textPrimary)

                Text("signup.name.body", bundle: .onsarj)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)

            fields
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.lg)
    }

    /// Otomatik düzeltme kapalıdır: isimleri "düzelterek" bozar. SwiftUI'da akıllı tırnağı
    /// ayrıca kapatan bir değiştirici yoktur.
    private var fields: some View {
        VStack(spacing: Spacing.md) {
            FormTextField(
                "signup.name.placeholder.first",
                text: Binding(get: { model.firstName }, set: { model.updateFirstName($0) }),
                bundle: .onsarj,
                contentType: .givenName,
                capitalization: .words,
                submitLabel: .next
            )
            .focused($focusedField, equals: .first)
            .onSubmit { focusedField = .last }

            FormTextField(
                "signup.name.placeholder.last",
                text: Binding(get: { model.lastName }, set: { model.updateLastName($0) }),
                bundle: .onsarj,
                contentType: .familyName,
                capitalization: .words,
                submitLabel: .done
            )
            .focused($focusedField, equals: .last)
            .onSubmit { focusedField = nil }

            if model.isTooLong {
                Text(verbatim: tooLongMessage)
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textError)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .autocorrectionDisabled()
    }

    /// Klavyenin üstünde kalır: `safeAreaInset` klavye açıldığında yukarı taşınır.
    private var continueButton: some View {
        PrimaryButton("signup.name.action.continue", bundle: .onsarj) {
            Task { await model.save() }
        }
        .disabled(!model.canContinue)
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.sm)
        .background(Theme.backgroundPrimary)
    }

    private var tooLongMessage: String {
        String.localizedStringWithFormat(
            String(localized: "signup.name.error.tooLong", bundle: .onsarj), NameEntryModel.maxLength)
    }
}

#if DEBUG
/// CLAUDE.md 6.7 test matrisi (iPhone SE ve Pro Max × Large ve xxxLarge), boş ve dolu alanlarla;
/// ayrıca her durumun koyu tema görünümü.
struct NameEntryViewPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private struct PreviewState {
        let name: String
        let firstName: String
        let lastName: String
    }

    private static let states = [
        PreviewState(name: "boş", firstName: "", lastName: ""),
        PreviewState(name: "dolu", firstName: "Ayşe Nur", lastName: "O'Connor-Yılmaz"),
    ]

    static var previews: some View {
        ForEach(states, id: \.name) { state in
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    screen(state)
                        .dynamicTypeSize(typeSize)
                        .previewDevice(PreviewDevice(rawValue: device))
                        .previewDisplayName("\(device) · \(typeSize) · \(state.name)")
                }
            }

            screen(state)
                .preferredColorScheme(.dark)
                .previewDevice(PreviewDevice(rawValue: devices[1]))
                .previewDisplayName("\(devices[1]) · koyu · \(state.name)")
        }
    }

    @MainActor
    private static func screen(_ state: PreviewState) -> some View {
        NavigationStack {
            NameEntryView(model: NameEntryModel(firstName: state.firstName, lastName: state.lastName) { _ in true })
        }
    }
}
#endif
