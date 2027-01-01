import SwiftUI

/// Sorun bildiren düğme: yumuşak kırmızı zemin (`Theme.dangerSubtle`), kırmızı metin ve simge
/// (`Theme.onDangerSubtle`). Birincil ve ikincil butonla aynı yükseklikte ve köşede; bir olumlu eylemin
/// (`PrimaryButton`) yanında "Sorun vardı" gibi olumsuz yanıtı renk ve simgeyle ayırır.
///
/// Silme gibi geri alınamaz eylemler için değildir; onlar onay ister. Basılıyken soluklaşır.
///
/// ```swift
/// DangerSubtleButton("navigation.chargeFeedback.problem", icon: .failure, bundle: .onsarj, action: report)
/// ```
public struct DangerSubtleButton: View {
    private let titleKey: LocalizedStringKey
    private let icon: AppIcon?
    private let bundle: Bundle?
    private let action: () -> Void

    /// - Parameters:
    ///   - titleKey: Buton metninin String Catalog anahtarı.
    ///   - icon: Metnin solundaki simge; `nil` ise yalnızca metin.
    ///   - bundle: Metnin bulunduğu paket; özellik modülleri `.onsarj` verir.
    ///   - action: Dokunulduğunda çağrılır.
    public init(
        _ titleKey: LocalizedStringKey,
        icon: AppIcon? = nil,
        bundle: Bundle? = nil,
        action: @escaping () -> Void
    ) {
        self.titleKey = titleKey
        self.icon = icon
        self.bundle = bundle
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.sm) {
                if let icon {
                    icon
                }
                Text(titleKey, bundle: bundle)
            }
        }
        .buttonStyle(DangerSubtleButtonStyle())
    }
}

private struct DangerSubtleButtonStyle: ButtonStyle {
    /// Basılı durumdaki saydamlık; `SecondaryButton` ile aynı.
    private static let pressedOpacity = 0.6

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typography.button)
            .foregroundStyle(isEnabled ? Theme.onDangerSubtle : Theme.textDisabled)
            .multilineTextAlignment(.center)
            .padding(.vertical, Spacing.md)
            .padding(.horizontal, Spacing.lg)
            .frame(maxWidth: .infinity, minHeight: ButtonMetrics.minHeight)
            .background(Theme.dangerSubtle, in: shape)
            .contentShape(shape)
            .opacity(configuration.isPressed ? Self.pressedOpacity : 1)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.button)
    }
}

#if DEBUG
#Preview("DangerSubtleButton") {
    HStack(spacing: Spacing.sm) {
        DangerSubtleButton("There was a problem", icon: .failure) {}
        PrimaryButton("Yes", icon: .checkmark) {}
    }
    .padding(Spacing.screenMargin)
    .background(Theme.backgroundSheet)
}
#endif
