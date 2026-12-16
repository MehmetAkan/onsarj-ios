import OnsarjDomain
import PhoneNumbers
import SwiftUI

/// Kayıt/giriş akışı, başka bir yığında (ana harita) — yığınsız giriş (CLAUDE.md 5.3 notu; K-30 ek notu).
///
/// Misafir küçük modalda "Giriş yap" ya da "Kaydol"u seçince telefon sayfası ev sahibinin yığınına sayfa geçişiyle
/// itilir; modal olarak açılmaz. Kendi `NavigationStack`'ini kurmaz: kod adımı ev sahibinin yoluna (`path`) itilir,
/// geri okları (ve kenardan kaydırma) o yoldan bir sayfa çıkarır. X ve "Misafir olarak devam et" yoktur.
///
/// - Kod doğrulanınca ad gerekmiyorsa `onFinished` çağrılır; ev sahibi akışın sayfalarını yolundan çıkarır.
/// - Ad gerekiyorsa `onNeedsName` çağrılır: ad adımına geri dönülemez, bu yüzden ev sahibinin yığınına itilmez;
///   uygulama katmanı ad adımını açılıştaki gibi açar.
public struct SignInHostedFlow: View {
    private let intent: SignInIntent
    private let formatter: PhoneNumberFormatter
    @Binding private var path: NavigationPath

    @State private var model: SignInFlowModel

    /// - Parameters:
    ///   - intent: Misafirin seçimi; telefon sayfasının başlığını belirler.
    ///   - signIn: Kod gönderme ve doğrulama.
    ///   - account: Ad adımı ev sahibinde açılır; burada yalnızca akış modeline verilir.
    ///   - formatter: Uygulama boyunca paylaşılan telefon numarası biçimleyicisi.
    ///   - path: Ev sahibi yığının yolu; telefon sayfası onun son öğesidir.
    ///   - onNeedsName: Kayıt tamamlandı ama ad gerekiyor.
    ///   - onFinished: Kayıt/giriş tamamlandı.
    public init(
        intent: SignInIntent,
        signIn: any PhoneSignIn,
        account: any AccountRepository,
        formatter: PhoneNumberFormatter,
        path: Binding<NavigationPath>,
        onNeedsName: @escaping @MainActor () -> Void,
        onFinished: @escaping @MainActor () -> Void
    ) {
        self.intent = intent
        self.formatter = formatter
        _path = path
        let host = SignInFlowModel.HostNavigation(
            push: { path.wrappedValue.append($0) },
            pop: {
                guard !path.wrappedValue.isEmpty else { return }
                path.wrappedValue.removeLast()
            }
        )
        _model = State(
            initialValue: SignInFlowModel(
                entry: .phone, signIn: signIn, account: account, host: host, onNeedsName: onNeedsName,
                onFinished: onFinished))
    }

    public var body: some View {
        steps.phoneEntry(chrome: SignInStepChrome(onBack: model.pop), titleKey: intent.phoneTitleKey)
            .navigationDestination(for: SignInFlowModel.Step.self) { step in
                switch step {
                case .phone:
                    steps.phoneEntry(chrome: SignInStepChrome(onBack: model.pop), titleKey: intent.phoneTitleKey)
                case .code:
                    steps.verificationCode(chrome: SignInStepChrome(onBack: model.pop))
                }
            }
    }

    private var steps: SignInSteps {
        SignInSteps(model: model, formatter: formatter)
    }
}
