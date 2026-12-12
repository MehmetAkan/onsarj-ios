import DesignSystem
import Localization
import PhoneNumbers
import SwiftUI

/// Telefon numarası giriş ekranı: kayıt/giriş akışının ilk adımı.
///
/// "Devam" kodu ister (`onContinue`); istek sürerken düğme kapalıdır. Geçersiz numara alanın altında, diğer hatalar
/// (çok sık istek, SMS gönderilemiyor, bağlantı) uyarı olarak gösterilir. Açılış akışında "Misafir olarak devam et"
/// bulunur (K-30); tetikleyiciyle açılan modalda bulunmaz, gerekçe metni ve X gösterilir.
struct PhoneEntryView: View {
    private let chrome: SignInStepChrome
    private let showsReason: Bool
    private let onContinueAsGuest: (() -> Void)?

    @State private var model: PhoneEntryModel

    /// - Parameters:
    ///   - chrome: Üst çubuktaki geri ve X.
    ///   - showsReason: "Rota planlamak için…" gerekçesi gösterilir mi.
    ///   - onContinueAsGuest: Verilirse "Misafir olarak devam et" düğmesi gösterilir.
    init(
        model: PhoneEntryModel,
        chrome: SignInStepChrome,
        showsReason: Bool = false,
        onContinueAsGuest: (() -> Void)? = nil
    ) {
        _model = State(initialValue: model)
        self.chrome = chrome
        self.showsReason = showsReason
        self.onContinueAsGuest = onContinueAsGuest
    }

    var body: some View {
        ScrollView {
            content
        }
        .safeAreaInset(edge: .bottom) {
            actions
        }
        .safeAreaInset(edge: .top) {
            SignInHeader(titleKey: "signup.phone.navTitle", chrome: chrome)
        }
        .background(Theme.backgroundPrimary.ignoresSafeArea())
        .hidesNavigationBar()
        .sheet(isPresented: $model.isCountryPickerPresented) {
            CountryPicker(countries: model.formatter.countries, selected: model.country) { country in
                model.select(country)
            }
        }
        .alert(
            Text("signup.error.title", bundle: .onsarj),
            isPresented: Binding(get: { model.alertError != nil }, set: { if !$0 { model.error = nil } }),
            presenting: model.alertError
        ) { _ in
            Button(role: .cancel) {
            } label: {
                Text("common.ok", bundle: .onsarj)
            }
        } message: { error in
            Text(verbatim: error.message)
        }
        .onChange(of: model.fieldError) { _, error in
            if let error {
                AccessibilityNotification.Announcement(error.message).post()
            }
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            IconBadge(image: Image("phone-entry-icon", bundle: .module))

            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("signup.phone.title", bundle: .onsarj)
                    .font(Typography.title)
                    .foregroundStyle(Theme.textPrimary)

                Text("signup.phone.body", bundle: .onsarj)
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)

                if showsReason {
                    Text("signup.phone.reason.plan", bundle: .onsarj)
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textPrimary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: Spacing.xs) {
                PhoneNumberField(
                    formatter: model.formatter,
                    number: Binding(get: { model.number }, set: { model.updateNumber($0) }),
                    placeholder: model.placeholder,
                    focusesOnAppear: true,
                    onCountryTap: { model.isCountryPickerPresented = true }
                )

                if let fieldError = model.fieldError {
                    Text(verbatim: fieldError.message)
                        .font(Typography.caption)
                        .foregroundStyle(Theme.textError)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.lg)
    }

    /// Klavyenin üstünde kalır: `safeAreaInset` klavye açıldığında yukarı taşınır.
    private var actions: some View {
        VStack(spacing: Spacing.xs) {
            PrimaryButton("signup.phone.action.continue", bundle: .onsarj, action: model.submit)
                .disabled(!model.canSubmit)

            if let onContinueAsGuest {
                Button(action: onContinueAsGuest) {
                    Text("signup.phone.guest", bundle: .onsarj)
                        .font(Typography.secondary)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget)
                        .contentShape(Rectangle())
                }
            }
        }
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.sm)
        .background(Theme.backgroundPrimary)
    }
}

#if DEBUG
/// CLAUDE.md 6.7 test matrisi (iPhone SE ve Pro Max × Large ve xxxLarge), boş ve dolu alanla;
/// ayrıca her durumun koyu tema görünümü.
struct PhoneEntryViewPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private static let numbers = ["", "5537359394"]

    @MainActor private static let formatter = PhoneNumberFormatter()

    static var previews: some View {
        ForEach(numbers, id: \.self) { number in
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    screen(number: number)
                        .dynamicTypeSize(typeSize)
                        .previewDevice(PreviewDevice(rawValue: device))
                        .previewDisplayName("\(device) · \(typeSize) · \(stateName(number))")
                }
            }

            screen(number: number)
                .preferredColorScheme(.dark)
                .previewDevice(PreviewDevice(rawValue: devices[1]))
                .previewDisplayName("\(devices[1]) · koyu · \(stateName(number))")
        }
    }

    @MainActor
    private static func screen(number: String) -> some View {
        NavigationStack {
            PhoneEntryView(
                model: PhoneEntryModel(
                    formatter: formatter,
                    country: formatter.country(forRegionCode: "TR"),
                    input: number,
                    onSubmit: { _ in }
                ),
                chrome: SignInStepChrome(onBack: {}),
                onContinueAsGuest: {}
            )
        }
    }

    private static func stateName(_ number: String) -> String {
        number.isEmpty ? "boş" : "dolu"
    }
}
#endif
