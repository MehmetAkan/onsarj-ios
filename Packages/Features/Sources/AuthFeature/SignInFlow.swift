import DesignSystem
import OnsarjDomain
import PhoneNumbers
import SwiftUI

/// Kayıt/giriş akışı (K-30): karşılama veya telefon → SMS kodu → (yeni ya da adsız hesapta) ad.
///
/// Akış kendi `NavigationStack`'ini kurar; adımlar arası geçiş özelliğin içindedir. Uygulama katmanı akışı iki yerde
/// gösterir:
/// - **Açılış** (`entry: .welcome`): karşılama atlanamaz; telefon ekranında "Misafir olarak devam et" bulunur.
/// - **Modal** (`entry: .phone` veya `.name`): tetikleyiciyle (Plan, `403 registration_required`, Ayarlar) açılır;
///   telefon ve kod ekranında X bulunur, misafir düğmesi bulunmaz. Ad adımında X yoktur ve modal aşağı çekilerek
///   kapanmaz.
///
/// Akış tamamlanınca (kayıtlı oturum ve ad) `onFinished` çağrılır.
public struct SignInFlow: View {
    private let showsReason: Bool
    private let formatter: PhoneNumberFormatter
    private let onContinueAsGuest: (() -> Void)?
    private let onClose: (() -> Void)?

    @State private var model: SignInFlowModel

    /// - Parameters:
    ///   - entry: İlk ekran.
    ///   - showsReason: Telefon ekranında "Rota planlamak için…" gerekçesi gösterilir mi.
    ///   - signIn: Kod gönderme ve doğrulama.
    ///   - account: Ad adımında adı kaydeder.
    ///   - formatter: Uygulama boyunca paylaşılan telefon numarası biçimleyicisi.
    ///   - onContinueAsGuest: Verilirse telefon ekranında "Misafir olarak devam et" bulunur (yalnızca açılış).
    ///   - onClose: Verilirse telefon ve kod ekranında X bulunur (modal); vazgeçildi.
    ///   - onFinished: Kayıt/giriş tamamlandı.
    public init(
        entry: SignInEntry,
        showsReason: Bool = false,
        signIn: any PhoneSignIn,
        account: any AccountRepository,
        formatter: PhoneNumberFormatter,
        onContinueAsGuest: (() -> Void)? = nil,
        onClose: (() -> Void)? = nil,
        onFinished: @escaping @MainActor () -> Void
    ) {
        _model = State(
            initialValue: SignInFlowModel(entry: entry, signIn: signIn, account: account, onFinished: onFinished))
        self.showsReason = showsReason
        self.formatter = formatter
        self.onContinueAsGuest = onContinueAsGuest
        self.onClose = onClose
    }

    public var body: some View {
        NavigationStack(path: $model.path) {
            root
                .navigationDestination(for: SignInFlowModel.Step.self, destination: step)
        }
        .interactiveDismissDisabled(model.isAtNameStep)
    }

    @ViewBuilder
    private var root: some View {
        switch model.root {
        case .welcome:
            WelcomeView(onContinue: model.openPhone, onLogin: model.openPhone)
                // Karşılama ekranının gezinme çubuğu yok; boş çubuk logoyu aşağı iterdi.
                .toolbar(.hidden, for: .navigationBar)
        case .phone:
            phoneEntry(chrome: SignInStepChrome(onClose: onClose))
        case .name:
            NameEntryView(model: NameEntryModel(onSave: model.saveName))
        }
    }

    @ViewBuilder
    private func step(_ step: SignInFlowModel.Step) -> some View {
        switch step {
        case .phone:
            phoneEntry(chrome: SignInStepChrome(onBack: model.pop, onClose: onClose))
        case .code:
            verificationCode
        }
    }

    private func phoneEntry(chrome: SignInStepChrome) -> some View {
        PhoneEntryView(
            model: PhoneEntryModel(formatter: formatter, onSubmit: model.requestCode(for:)),
            chrome: chrome,
            showsReason: showsReason,
            onContinueAsGuest: onContinueAsGuest
        )
    }

    private var verificationCode: some View {
        let parsed = formatter.parse(model.phoneNumber ?? "", for: formatter.defaultCountry())
        return VerificationCodeView(
            model: VerificationCodeModel(
                phoneNumber: "\(parsed.country.displayDialCode) \(parsed.formatted)",
                resendInterval: TimeInterval(model.challenge?.resendAfter ?? 0),
                onSubmit: model.verify,
                onResend: model.resendCode
            ),
            chrome: SignInStepChrome(onBack: model.pop, onClose: onClose)
        )
    }
}
