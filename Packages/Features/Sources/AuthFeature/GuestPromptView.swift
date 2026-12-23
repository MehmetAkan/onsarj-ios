import DesignSystem
import Localization
import SwiftUI

/// Misafirin dokunduğu her aksiyonda açılan küçük modal (K-30 ek notu): kısa açıklama, "Giriş yap" ve "Kaydol".
///
/// İçerik yüksekliğinde açılır (sistem `.sheet`, `GarageView`'daki "Araçlarınız" ile aynı yöntem). Ekran kendi
/// geçişini yapmaz: seçim `onChoose` ile dışarı bildirilir; uygulama katmanı modalı kapatır ve telefon sayfasını
/// ana haritanın yığınına iter (`SignInHostedFlow`).
public struct GuestPromptView: View {
    private let onChoose: (SignInIntent) -> Void
    private let onClose: () -> Void

    @State private var fittedHeight: CGFloat?

    /// - Parameters:
    ///   - onChoose: "Giriş yap" ya da "Kaydol"a dokunuldu.
    ///   - onClose: X'e dokunuldu.
    public init(onChoose: @escaping (SignInIntent) -> Void, onClose: @escaping () -> Void) {
        self.onChoose = onChoose
        self.onClose = onClose
    }

    /// İçerik yüksekliği; ölçülene kadar orta kademe.
    private var fittedDetent: PresentationDetent {
        fittedHeight.map { .height($0) } ?? .medium
    }

    public var body: some View {
        VStack(spacing: Spacing.lg) {
            ModalHeader(
                Text("guestPrompt.title", bundle: .onsarj),
                closeLabel: Text("common.close", bundle: .onsarj),
                onClose: onClose
            )

            Text("guestPrompt.body", bundle: .onsarj)
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Spacing.screenMargin)

            VStack(spacing: Spacing.sm) {
                PrimaryButton("guestPrompt.signIn", bundle: .onsarj) { onChoose(.signIn) }
                SecondaryButton("guestPrompt.signUp", bundle: .onsarj) { onChoose(.signUp) }
            }
            .padding(.horizontal, Spacing.screenMargin)
        }
        .padding(.bottom, Spacing.lg)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { fittedHeight = $0 }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.backgroundSheet.ignoresSafeArea())
        .presentationDetents([fittedDetent])
        .presentationDragIndicator(.visible)
    }
}

#if DEBUG
/// CLAUDE.md 6.7 test matrisi (iPhone SE ve Pro Max × Large ve xxxLarge) ve koyu tema.
struct GuestPromptViewPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]

    static var previews: some View {
        ForEach(devices, id: \.self) { device in
            ForEach(typeSizes, id: \.self) { typeSize in
                screen
                    .dynamicTypeSize(typeSize)
                    .previewDevice(PreviewDevice(rawValue: device))
                    .previewDisplayName("\(device) · \(typeSize)")
            }
        }
        screen
            .preferredColorScheme(.dark)
            .previewDevice(PreviewDevice(rawValue: devices[1]))
            .previewDisplayName("\(devices[1]) · koyu")
    }

    private static var screen: some View {
        Color.clear.sheet(isPresented: .constant(true)) {
            GuestPromptView(onChoose: { _ in }, onClose: {})
        }
    }
}
#endif
