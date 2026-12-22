import SwiftUI

/// Sayfa içindeki yuvarlak simge düğmesi: kart zemininde (`Theme.backgroundCard`) düz daire, gölgesiz.
///
/// Haritanın üstünde yüzen `FloatingMapButton`'dan farkı, beyaz sayfanın içinde durmasıdır: gölge yerine açık gri
/// dolguyla ayrılır (paylaş, kapat, geri, favori). Basılıyken `FloatingMapButton` gibi hafifçe küçülür.
/// Üç boyutu vardır: `regular` dokunma alanı kadar (`Spacing.minTapTarget`), `large` birincil düğmeyle aynı
/// yükseklikte; birincil düğmenin yanında durur (ör. "Yol tarifi al"ın yanındaki favori). `compact` sıkışık
/// satırlarda (navigasyonun alt şeridi) küçük daire ve küçük simge çizer, dokunma alanı yine `Spacing.minTapTarget`.
///
/// Simge yalnızca görsel olduğu için VoiceOver etiketi zorunludur. Kendi düğmesini çizen sistem bileşenleri
/// (`ShareLink`) aynı görünümü `circleIconButtonSurface()` ile alır.
///
/// ```swift
/// CircleIconButton(icon: .close, accessibilityLabel: Text("common.close", bundle: .onsarj), action: onClose)
/// ShareLink(item: text) { AppIcon.share.circleIconButtonSurface() }
///     .buttonStyle(.floatingMap)
/// ```
public struct CircleIconButton: View {
    /// Dairenin çapı.
    public enum Size: Sendable {
        /// `Spacing.minTapTarget`.
        case regular
        /// Birincil düğmenin en küçük yüksekliği.
        case large
        /// `Spacing.xxl` daire; dokunma alanı `Spacing.minTapTarget`.
        case compact

        var diameter: CGFloat {
            switch self {
            case .regular: Spacing.minTapTarget
            case .large: ButtonMetrics.minHeight
            case .compact: Spacing.xxl
            }
        }

        var iconFont: Font {
            switch self {
            case .regular, .large: Typography.button
            case .compact: Typography.buttonSmall
            }
        }
    }

    private let icon: AppIcon
    private let accessibilityLabel: Text
    private let size: Size
    private let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    /// - Parameters:
    ///   - icon: Simge (CLAUDE.md 6.9).
    ///   - accessibilityLabel: VoiceOver etiketi.
    ///   - size: Dairenin çapı.
    ///   - action: Dokunulduğunda çağrılır.
    public init(icon: AppIcon, accessibilityLabel: Text, size: Size = .regular, action: @escaping () -> Void) {
        self.icon = icon
        self.accessibilityLabel = accessibilityLabel
        self.size = size
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            icon.circleIconButtonSurface(size: size, isEnabled: isEnabled)
        }
        .buttonStyle(.floatingMap)
        .accessibilityLabel(accessibilityLabel)
    }
}

extension View {
    /// `CircleIconButton`'ın görünümü: kart zemininde düz daire, ortada `Theme.textPrimary` simge.
    /// - Parameters:
    ///   - size: Dairenin çapı.
    ///   - isEnabled: `false` ise simge soluk çizilir.
    public func circleIconButtonSurface(size: CircleIconButton.Size = .regular, isEnabled: Bool = true) -> some View {
        font(size.iconFont)
            .foregroundStyle(isEnabled ? Theme.textPrimary : Theme.textDisabled)
            .frame(width: size.diameter, height: size.diameter)
            .background(Theme.backgroundCard, in: Circle())
            .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
            .contentShape(Circle())
    }
}

#if DEBUG
#Preview("CircleIconButton") {
    HStack(spacing: Spacing.sm) {
        CircleIconButton(icon: .share, accessibilityLabel: Text(verbatim: "Paylaş"), action: {})
        CircleIconButton(icon: .close, accessibilityLabel: Text(verbatim: "Kapat"), action: {})
        CircleIconButton(icon: .favorite, accessibilityLabel: Text(verbatim: "Favori"), size: .large, action: {})
        CircleIconButton(icon: .close, accessibilityLabel: Text(verbatim: "Kapat"), size: .compact, action: {})
    }
    .padding(Spacing.xl)
    .background(Theme.backgroundSheet)
}
#endif
