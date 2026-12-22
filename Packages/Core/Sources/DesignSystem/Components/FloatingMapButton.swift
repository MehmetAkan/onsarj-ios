import SwiftUI

/// Harita üzerinde yüzen dairesel buton.
///
/// Yükseltilmiş yüzey (`Theme.backgroundElevated`) ve gölgesiyle (`Theme.shadowFloating`)
/// haritadan ayrılır; simge `Theme.textPrimary` rengindedir. Dokunma alanı
/// `Spacing.minTapTarget`'tır. Basılıyken hafifçe küçülür ve koyulaşır, bırakınca yaylı geri döner
/// (`FloatingMapButtonStyle`).
///
/// Simge yalnızca görsel olduğu için VoiceOver etiketi zorunludur.
///
/// ```swift
/// FloatingMapButton(
///     icon: .nearbyChargers,
///     accessibilityLabel: "home.accessibility.nearbyChargers",
///     bundle: .onsarj,
///     action: onNearbyChargers
/// )
/// ```
public struct FloatingMapButton: View {
    private let icon: AppIcon
    private let accessibilityLabel: LocalizedStringKey
    private let bundle: Bundle?
    private let iconRotation: Angle
    private let action: () -> Void

    /// - Parameters:
    ///   - icon: Simge (CLAUDE.md 6.9).
    ///   - accessibilityLabel: VoiceOver etiketinin String Catalog anahtarı.
    ///   - bundle: Metnin bulunduğu paket; özellik modülleri `.onsarj` verir.
    ///   - iconRotation: Simgenin dönüş açısı; değişince dönerek geçer ("Hareketi azalt" açıkken anında).
    ///   - action: Dokunulduğunda çağrılır.
    public init(
        icon: AppIcon,
        accessibilityLabel: LocalizedStringKey,
        bundle: Bundle? = nil,
        iconRotation: Angle = .zero,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.accessibilityLabel = accessibilityLabel
        self.bundle = bundle
        self.iconRotation = iconRotation
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            RotatedIcon(icon: icon, rotation: iconRotation)
                .floatingMapButtonSurface()
        }
        .buttonStyle(.floatingMap)
        .accessibilityLabel(Text(accessibilityLabel, bundle: bundle))
    }

    /// "Konumuma dön" simgesinin (`AppIcon.recenter`) açısı: kamera konumu izlerken sivri uç yukarı (0°),
    /// izleme bozulunca sağ üste (45°) bakar.
    public static func recenterRotation(isFollowing: Bool) -> Angle {
        isFollowing ? .zero : .degrees(45)
    }

    private struct RotatedIcon: View {
        let icon: AppIcon
        let rotation: Angle
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            icon
                .rotationEffect(rotation)
                .animation(reduceMotion ? nil : .easeInOut, value: rotation)
        }
    }
}

/// `FloatingMapButton`'ın basma geri bildirimi: basılıyken hafif küçülme ve koyulaşma, bırakınca yaylı
/// geri dönüş. "Hareketi azalt" açıkken yalnızca koyulaşır. Kendi düğmesini çizen sistem bileşenleri
/// (ör. `ShareLink`) `.buttonStyle(.floatingMap)` ile aynı davranışı alır.
public struct FloatingMapButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        PressFeedback(label: configuration.label, isPressed: configuration.isPressed)
    }

    private struct PressFeedback<Label: View>: View {
        let label: Label
        let isPressed: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            label
                .brightness(isPressed ? Metrics.pressedBrightness : 0)
                .scaleEffect(isPressed && !reduceMotion ? Metrics.pressedScale : 1)
                .animation(reduceMotion ? Metrics.reducedMotionAnimation : Metrics.pressAnimation, value: isPressed)
        }
    }

    private enum Metrics {
        /// Basılıyken boyut oranı.
        static let pressedScale: CGFloat = 0.92
        /// Basılıyken parlaklık farkı; yüzey ve simge birlikte koyulaşır.
        static let pressedBrightness: Double = -0.08
        /// Basma ve yaylı geri dönüş.
        static let pressAnimation: Animation = .spring(response: 0.25, dampingFraction: 0.6)
        /// "Hareketi azalt" açıkken yalnızca koyulaşmanın geçişi.
        static let reducedMotionAnimation: Animation = .easeOut(duration: 0.12)
    }
}

extension ButtonStyle where Self == FloatingMapButtonStyle {
    /// `FloatingMapButton`'ın basma geri bildirimi.
    public static var floatingMap: FloatingMapButtonStyle { FloatingMapButtonStyle() }
}

extension View {
    /// `FloatingMapButton`'ın görünümü: yükseltilmiş yüzeyde dairesel simge, `Spacing.minTapTarget` dokunma
    /// alanı. Kendi düğmesini çizen sistem bileşenleri (ör. `ShareLink`) aynı görünümü bununla alır:
    ///
    /// ```swift
    /// ShareLink(item: text) { AppIcon.share.floatingMapButtonSurface() }
    ///     .buttonStyle(.floatingMap)
    /// ```
    public func floatingMapButtonSurface() -> some View {
        font(Typography.button)
            .foregroundStyle(Theme.textPrimary)
            .frame(width: Spacing.minTapTarget, height: Spacing.minTapTarget)
            .background(Theme.backgroundElevated, in: Circle())
            // Gölgenin yayılımı ve aşağı kayması boşluk ölçeğinden alınır; ayrı bir gölge
            // ölçeği tanımlanana kadar tek kaynak budur.
            .shadow(color: Theme.shadowFloating, radius: Spacing.sm, y: Spacing.xs)
            .contentShape(Circle())
    }
}

#if DEBUG
#Preview("FloatingMapButton · açık") {
    FloatingMapButton(icon: .nearbyChargers, accessibilityLabel: "Preview", action: {})
        .padding(Spacing.xl)
        .background(Theme.backgroundSubtle)
        .preferredColorScheme(.light)
}

#Preview("FloatingMapButton · konumuma dön") {
    HStack(spacing: Spacing.lg) {
        FloatingMapButton(
            icon: .recenter, accessibilityLabel: "Preview",
            iconRotation: FloatingMapButton.recenterRotation(isFollowing: true), action: {}
        )
        FloatingMapButton(
            icon: .recenter, accessibilityLabel: "Preview",
            iconRotation: FloatingMapButton.recenterRotation(isFollowing: false), action: {}
        )
    }
    .padding(Spacing.xl)
    .background(Theme.backgroundSubtle)
}

#Preview("FloatingMapButton · koyu") {
    FloatingMapButton(icon: .nearbyChargers, accessibilityLabel: "Preview", action: {})
        .padding(Spacing.xl)
        .background(Theme.backgroundSubtle)
        .preferredColorScheme(.dark)
}
#endif
