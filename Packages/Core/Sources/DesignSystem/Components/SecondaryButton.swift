import SwiftUI

/// İkincil buton: kart zemininde, birincil butonla aynı yükseklikte. Birincil butonun yanında veya altında,
/// daha az vurgulu eylemler içindir ("Haritada gör", "Bu istasyondan kaçın").
///
/// Metnin solunda isteğe bağlı bir simge durabilir; rengi verilmezse metinle aynıdır (ör. kaçınmada kırmızı simge,
/// normal metin). Varsayılan olarak tam genişliktir; birincil butonun yanında `fillsWidth: false` ile içeriği kadar
/// yer kaplar ve kalan genişlik birincil butona kalır.
///
/// ```swift
/// SecondaryButton("routePlanning.planMap.show", icon: .planMap, bundle: .onsarj, fillsWidth: false, action: show)
/// SecondaryButton(
///     "routePlanning.editStop.avoid", icon: .avoidStation, iconColor: Theme.textError, bundle: .onsarj, action: avoid)
/// ```
public struct SecondaryButton: View {
    private let titleKey: LocalizedStringKey
    private let icon: AppIcon?
    private let iconColor: Color?
    private let bundle: Bundle?
    private let fillsWidth: Bool
    private let action: () -> Void

    /// - Parameters:
    ///   - titleKey: Buton metninin String Catalog anahtarı.
    ///   - icon: Metnin solundaki simge; `nil` ise yalnızca metin.
    ///   - iconColor: Simgenin rengi; `nil` ise metnin rengi.
    ///   - bundle: Metnin bulunduğu paket; özellik modülleri `.onsarj` verir.
    ///   - fillsWidth: Tam genişlik mi, içerik kadar mı.
    ///   - action: Dokunulduğunda çağrılır.
    public init(
        _ titleKey: LocalizedStringKey,
        icon: AppIcon? = nil,
        iconColor: Color? = nil,
        bundle: Bundle? = nil,
        fillsWidth: Bool = true,
        action: @escaping () -> Void
    ) {
        self.titleKey = titleKey
        self.icon = icon
        self.iconColor = iconColor
        self.bundle = bundle
        self.fillsWidth = fillsWidth
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                if let icon {
                    icon
                        .foregroundStyle(iconColor ?? Theme.textPrimary)
                }
                Text(titleKey, bundle: bundle)
            }
        }
        .buttonStyle(SecondaryButtonStyle(fillsWidth: fillsWidth))
    }
}

private struct SecondaryButtonStyle: ButtonStyle {
    /// Basılı durumdaki saydamlık; `ActionTileButton` ile aynı gerekçe: zemin bir basamak koyulaşsa sayfa zeminiyle
    /// aynı tona düşerdi.
    private static let pressedOpacity = 0.6

    let fillsWidth: Bool
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typography.button)
            .foregroundStyle(isEnabled ? Theme.textPrimary : Theme.textDisabled)
            .multilineTextAlignment(.center)
            .padding(.vertical, Spacing.md)
            .padding(.horizontal, Spacing.lg)
            .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: ButtonMetrics.minHeight)
            .background(Theme.backgroundCard, in: shape)
            .contentShape(shape)
            .opacity(configuration.isPressed ? Self.pressedOpacity : 1)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.button)
    }
}

#if DEBUG
#Preview("SecondaryButton") {
    VStack(spacing: Spacing.md) {
        HStack(spacing: Spacing.sm) {
            SecondaryButton("Map", icon: .planMap, fillsWidth: false) {}
            PrimaryButton("Drive", icon: .directions) {}
        }
        SecondaryButton("Avoid this station", icon: .avoidStation, iconColor: Theme.textError) {}
    }
    .padding(Spacing.screenMargin)
    .background(Theme.backgroundSheet)
}
#endif
