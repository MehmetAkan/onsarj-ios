import DesignSystem
import SwiftUI

/// Navigasyon haritasındaki yer pini: renkli daire içinde yer türünün simgesi. Görsel bir kez çizilir ve stile eklenir
/// (`NavigationPlaceImages`); konum noktası dairenin merkezidir.
struct NavigationPlaceMarkerView: View {
    /// Görselin ölçüleri (pt).
    enum Metrics {
        /// Daire (çerçeve dahil).
        static let circleDiameter: CGFloat = 30
        static let borderWidth: CGFloat = 2
        /// Gölge için kutunun kenar payı; daire kutunun ortasında kalır.
        static let margin: CGFloat = Spacing.xs
        static let shadowRadius: CGFloat = 2
        static let shadowOffsetY: CGFloat = 1

        /// Görselin kutusu (kare).
        static var boxSide: CGFloat { circleDiameter + margin * 2 }
    }

    let icon: AppIcon

    var body: some View {
        Circle()
            .fill(Theme.mapSearchResultFill)
            .overlay { Circle().strokeBorder(Theme.onMapSearchResult, lineWidth: Metrics.borderWidth) }
            .overlay {
                icon
                    .font(Typography.secondary.weight(.semibold))
                    .foregroundStyle(Theme.onMapSearchResult)
            }
            .frame(width: Metrics.circleDiameter, height: Metrics.circleDiameter)
            .shadow(color: Theme.shadowFloating, radius: Metrics.shadowRadius, y: Metrics.shadowOffsetY)
            .frame(width: Metrics.boxSide, height: Metrics.boxSide)
    }
}

/// Pinin sağındaki ad etiketi: beyaz zeminli küçük kapsül. Uzun ad tek satırda kısaltılır.
struct NavigationPlaceLabelView: View {
    enum Metrics {
        /// Etiketin en büyük genişliği (pt); daha uzun ad "…" ile biter.
        static let maximumWidth: CGFloat = 160
        static let shadowRadius: CGFloat = 2
        static let shadowOffsetY: CGFloat = 1
        /// Gölge için kutunun kenar payı.
        static let margin: CGFloat = Spacing.xs
    }

    let name: String

    var body: some View {
        Text(name)
            .font(Typography.captionSmall.weight(.semibold))
            .foregroundStyle(Theme.mapLabelText)
            .lineLimit(1)
            .truncationMode(.tail)
            .padding(.horizontal, Spacing.sm)
            .padding(.vertical, Spacing.xs)
            .background(Theme.mapPinSurface, in: Capsule())
            .shadow(color: Theme.shadowFloating, radius: Metrics.shadowRadius, y: Metrics.shadowOffsetY)
            .frame(maxWidth: Metrics.maximumWidth, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(Metrics.margin)
    }
}

#if DEBUG
#Preview("Navigasyon yer pini") {
    HStack(spacing: 0) {
        NavigationPlaceMarkerView(icon: .categoryPharmacy)
        NavigationPlaceLabelView(name: "Merkez Eczanesi")
    }
    .padding(Spacing.xl)
    .background(Theme.backgroundSubtle)
}
#endif
