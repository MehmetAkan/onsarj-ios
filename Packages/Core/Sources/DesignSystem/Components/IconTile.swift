import SwiftUI

/// Renkli, yuvarlatılmış kare içinde beyaz simge: liste satırlarının başında satırın konusunu tek bakışta ayırır
/// (ör. Ayarlar'da Hesap, Araç, Şarj).
///
/// Karo yazı boyutuyla büyür. Renk bir **ton** olarak seçilir; tonlar paletin doygun (500) basamaklarıdır ve iki temada
/// aynıdır, çünkü üzerindeki simge her zaman beyazdır. Ton satırın anlamını taşımaz, yalnızca satırları birbirinden
/// ayırır; bu yüzden işlev adı değil renk adı taşır (6.5'teki anlamsal token kuralının bilinçli istisnası).
public struct IconTile: View {
    /// Karonun rengi.
    public enum Tone: Sendable, CaseIterable {
        case blue, green, amber, indigo, violet, purple, red, gray

        var color: Color {
            switch self {
            case .blue: Palette.blue500
            case .green: Palette.green500
            case .amber: Palette.amber500
            case .indigo: Palette.indigo500
            case .violet: Palette.violet500
            case .purple: Palette.purple500
            case .red: Palette.red500
            case .gray: Palette.gray500
            }
        }
    }

    private let icon: AppIcon
    private let tone: Tone

    /// Karonun kenarı; yazıyla büyür (CLAUDE.md 6.7, `@ScaledMetric` istisnası).
    @ScaledMetric(relativeTo: .body) private var side = Spacing.xl + Spacing.xs

    public init(_ icon: AppIcon, tone: Tone) {
        self.icon = icon
        self.tone = tone
    }

    public var body: some View {
        icon
            .font(Typography.secondary.weight(.semibold))
            .foregroundStyle(Theme.onIconTile)
            .frame(width: side, height: side)
            .background(tone.color, in: RoundedRectangle(cornerRadius: Radius.chip, style: .continuous))
            .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("IconTile") {
    HStack(spacing: Spacing.sm) {
        ForEach(IconTile.Tone.allCases, id: \.self) { tone in
            IconTile(.settingsAccount, tone: tone)
        }
    }
    .padding(Spacing.lg)
}
#endif
