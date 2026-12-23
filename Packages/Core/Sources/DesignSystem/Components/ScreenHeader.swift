import SwiftUI

/// Ekran üst çubuğu: solda geri oku, ortada başlık. Geri dönülemeyen ekranlarda yalnızca başlık.
///
/// Sistem gezinme çubuğu yerine kullanılır; ekran `.hidesNavigationBar()` ile çubuğu gizler
/// ve bu bileşeni üst kenara yerleştirir. Böylece geri oku iOS sürümünden bağımsız olarak
/// aynı görünür: çerçevesiz, arka plansız, yalnızca ok.
///
/// Çubuğu `.toolbar(.hidden, for: .navigationBar)` ile gizlemek kenardan kaydırarak geri
/// dönmeyi de kapatır; `.hidesNavigationBar()` hareketi açık tutar (bkz. `HiddenNavigationBar`).
///
/// ```swift
/// content
///     .safeAreaInset(edge: .top) {
///         ScreenHeader("signup.phone.navTitle", backLabel: "common.back",
///                      bundle: .onsarj, onBack: onBack)
///     }
///     .hidesNavigationBar()
/// ```
public struct ScreenHeader: View {
    private let titleKey: LocalizedStringKey
    private let back: Back?
    private let bundle: Bundle?

    private struct Back {
        let labelKey: LocalizedStringKey
        let action: () -> Void
    }

    /// - Parameters:
    ///   - titleKey: Başlığın String Catalog anahtarı.
    ///   - backLabel: Geri okunun VoiceOver etiketinin anahtarı.
    ///   - bundle: Metinlerin bulunduğu paket; özellik modülleri `.onsarj` verir.
    ///   - onBack: Geri okuna dokunulduğunda çağrılır.
    public init(
        _ titleKey: LocalizedStringKey,
        backLabel: LocalizedStringKey,
        bundle: Bundle? = nil,
        onBack: @escaping () -> Void
    ) {
        self.titleKey = titleKey
        back = Back(labelKey: backLabel, action: onBack)
        self.bundle = bundle
    }

    /// Geri oku olmayan çubuk: ekrandan geri dönülemez (ör. kayıt akışının ad adımı).
    /// - Parameters:
    ///   - titleKey: Başlığın String Catalog anahtarı.
    ///   - bundle: Metinlerin bulunduğu paket; özellik modülleri `.onsarj` verir.
    public init(_ titleKey: LocalizedStringKey, bundle: Bundle? = nil) {
        self.titleKey = titleKey
        back = nil
        self.bundle = bundle
    }

    public var body: some View {
        ZStack {
            Text(titleKey, bundle: bundle)
                .font(Typography.headline)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
                // Başlık ortada kalır ve iki yanda geri okuna yer bırakır.
                .padding(.horizontal, Spacing.minTapTarget)

            if let back {
                backButton(back)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(minHeight: Spacing.minTapTarget)
        .padding(.horizontal, Spacing.screenMargin)
        .background(Theme.backgroundPrimary)
    }

    /// Ok görsel olarak küçüktür; dokunma alanı `Spacing.minTapTarget` karesidir. Ok bu karenin
    /// soluna yaslanır, böylece ekran içeriğiyle aynı kenar boşluğundan başlar.
    private func backButton(_ back: Back) -> some View {
        Button(action: back.action) {
            Image(systemName: "chevron.left")
                .font(Typography.buttonSmall)
                .foregroundStyle(Theme.textPrimary)
                .frame(width: Spacing.minTapTarget, height: Spacing.minTapTarget, alignment: .leading)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(back.labelKey, bundle: bundle))
    }
}

#if DEBUG
/// CLAUDE.md 6.7 test matrisi: iPhone SE ve Pro Max × Large ve xxxLarge; ayrıca koyu tema.
struct ScreenHeaderPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]

    static var previews: some View {
        Group {
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    header
                        .dynamicTypeSize(typeSize)
                        .previewDevice(PreviewDevice(rawValue: device))
                        .previewDisplayName("\(device) · \(typeSize)")
                }
            }

            header
                .preferredColorScheme(.dark)
                .previewDevice(PreviewDevice(rawValue: devices[1]))
                .previewDisplayName("\(devices[1]) · koyu")
        }
    }

    private static var header: some View {
        VStack {
            ScreenHeader("Create an account", backLabel: "Go back", onBack: {})
            Spacer()
        }
        .background(Theme.backgroundPrimary)
    }
}
#endif
