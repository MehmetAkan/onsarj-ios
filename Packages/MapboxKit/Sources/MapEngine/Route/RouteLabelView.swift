import DesignSystem
import SwiftUI

/// Rota çizgisinin ortasındaki etiket: beyaz kapsül, gölgeli, içinde kısa metin.
struct RouteLabelView: View {
    /// Kaynak ölçüler (pt).
    enum Metrics {
        static let horizontalPadding: CGFloat = Spacing.md
        static let verticalPadding: CGFloat = Spacing.xs + Spacing.xs / 2
        /// Görselin kutusu: gölgeye yer açmak için kapsülün çevresinde boşluk.
        static let boxPadding: CGFloat = Spacing.sm
        static let shadowRadius: CGFloat = Spacing.xs
        static let shadowOffsetY: CGFloat = Spacing.xs / 2
        /// Etiketin çizginin üstünde durması için alt kenarının noktadan yukarı kayması.
        static let liftAboveLine: CGFloat = Spacing.xs
    }

    let text: String

    var body: some View {
        Text(text)
            .font(Typography.caption)
            .foregroundStyle(Theme.textPrimary)
            .lineLimit(1)
            .padding(.horizontal, Metrics.horizontalPadding)
            .padding(.vertical, Metrics.verticalPadding)
            .background(Theme.mapPinSurface, in: Capsule())
            .shadow(color: Theme.shadowFloating, radius: Metrics.shadowRadius, y: Metrics.shadowOffsetY)
            .padding(Metrics.boxPadding)
    }
}

#if DEBUG
#Preview("Rota etiketi") {
    RouteLabelView(text: "Tahmini rota")
        .padding(Spacing.xl)
        .background(Theme.backgroundSheet)
}
#endif
