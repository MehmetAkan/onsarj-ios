import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// SMS doğrulama kodu ekranı: telefon ekranından sonra gelir.
///
/// Kod tamamlanınca ya da "Devam"a dokunulunca doğrulanır. Kod reddedilirse hata alanın altında gösterilir ve alan
/// temizlenir. Tekrar gönderme sunucunun verdiği süre dolunca açılır. Numarayı değiştirmek isteyen kullanıcı geri
/// okunu kullanır.
struct VerificationCodeView: View {
    private let chrome: SignInStepChrome

    @State private var model: VerificationCodeModel

    init(model: VerificationCodeModel, chrome: SignInStepChrome) {
        _model = State(initialValue: model)
        self.chrome = chrome
    }

    var body: some View {
        ScrollView {
            content
        }
        .safeAreaInset(edge: .bottom) {
            continueButton
        }
        .safeAreaInset(edge: .top) {
            SignInHeader(titleKey: "verification.navTitle", chrome: chrome)
        }
        .background(Theme.backgroundPrimary.ignoresSafeArea())
        .hidesNavigationBar()
        .onChange(of: model.error) { _, error in
            if let error {
                AccessibilityNotification.Announcement(error.message).post()
            }
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Spacing.xl) {
            IconBadge(image: Image("sms-entry-icon", bundle: .module))

            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("verification.title", bundle: .onsarj)
                    .font(Typography.title)
                    .foregroundStyle(Theme.textPrimary)

                description
            }
            .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: Spacing.xs) {
                CodeInputField(
                    code: Binding(get: { model.code }, set: { model.updateCode($0) }),
                    length: VerificationCodeModel.codeLength,
                    hasError: model.error != nil,
                    focusesOnAppear: true
                )

                errorMessage

                ResendCodeButton(
                    countdownStart: model.resendCountdownStart,
                    remainingSeconds: model.remainingResendSeconds(at:)
                ) {
                    model.resend()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.lg)
    }

    private var description: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("verification.body", bundle: .onsarj)
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)

            Text(verbatim: model.phoneNumber)
                .font(Typography.bodyStrong)
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
        }
    }

    /// Hata yokken de yerini korur (saydam); mesaj görünüp kaybolurken alttaki içerik kaymaz.
    private var errorMessage: some View {
        Text(verbatim: (model.error ?? .invalidCode).message)
            .font(Typography.caption)
            .foregroundStyle(Theme.textError)
            .fixedSize(horizontal: false, vertical: true)
            .opacity(model.error == nil ? 0 : 1)
            .accessibilityHidden(model.error == nil)
    }

    /// Klavyenin üstünde kalır: `safeAreaInset` klavye açıldığında yukarı taşınır.
    private var continueButton: some View {
        PrimaryButton("verification.action.continue", bundle: .onsarj) {
            model.submit()
        }
        .disabled(!model.canSubmit)
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.vertical, Spacing.sm)
        .background(Theme.backgroundPrimary)
    }
}

#if DEBUG
/// CLAUDE.md 6.7 test matrisi (iPhone SE ve Pro Max × Large ve xxxLarge);
/// boş, kısmen dolu, dolu ve hatalı durumlar; ayrıca her durumun koyu tema görünümü.
struct VerificationCodeViewPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private struct PreviewState {
        let name: String
        let code: String
        var error: PhoneSignInError?
    }

    private static let states = [
        PreviewState(name: "boş", code: ""),
        PreviewState(name: "kısmen dolu", code: "123"),
        PreviewState(name: "dolu", code: "123456"),
        PreviewState(name: "hatalı", code: "123456", error: .invalidCode),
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
            VerificationCodeView(
                model: VerificationCodeModel(
                    phoneNumber: "+90 553 735 93 94",
                    resendInterval: 60,
                    code: state.code,
                    error: state.error,
                    onSubmit: { _ in },
                    onResend: { 60 }
                ),
                chrome: SignInStepChrome(onBack: {}, onClose: {})
            )
        }
    }
}
#endif
