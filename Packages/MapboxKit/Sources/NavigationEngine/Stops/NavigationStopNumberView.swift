import DesignSystem
import SwiftUI

/// Navigasyon haritasında kullanıcının ara durağının işareti: beyaz daire içinde durağın sıra numarası, koyu çerçeveli.
/// Bir kez çizilip stile görsel olarak eklenir (`NavigationStopLayer`, CLAUDE.md 5.4); işaretin merkezi durağın
/// konumudur.
struct NavigationStopNumberView: View {
    /// Kaynak ölçüler (pt).
    enum Metrics {
        /// Dairenin çapı (çerçeve dahil).
        static let diameter: CGFloat = 26
        static let borderWidth: CGFloat = 2
        /// Görselin kutusu: gölgeye yer açmak için dairenin çevresinde boşluk.
        static let boxPadding: CGFloat = Spacing.xs
        static let shadowRadius: CGFloat = Spacing.xs / 2
    }

    let number: Int

    var body: some View {
        Text(verbatim: "\(number)")
            .font(Typography.captionSmall.weight(.bold).monospacedDigit())
            .foregroundStyle(Theme.textPrimary)
            .frame(width: Metrics.diameter, height: Metrics.diameter)
            .background(Theme.mapPinSurface, in: Circle())
            .overlay { Circle().strokeBorder(Theme.textPrimary, lineWidth: Metrics.borderWidth) }
            .shadow(color: Theme.shadowFloating, radius: Metrics.shadowRadius)
            .padding(Metrics.boxPadding)
    }
}

#if DEBUG
#Preview("Ara durak numaraları") {
    HStack(spacing: 0) {
        NavigationStopNumberView(number: 1)
        NavigationStopNumberView(number: 2)
        NavigationStopNumberView(number: 12)
    }
    .padding(Spacing.xl)
    .background(Theme.backgroundSheet)
}
#endif
