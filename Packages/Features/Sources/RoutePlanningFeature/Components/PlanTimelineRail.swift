import DesignSystem
import SwiftUI

/// Durak listesinin sol sütunu: duraklar arasında kesintisiz dikey çizgi ve durağın işareti. Çizgi haritadaki
/// planlanan rotanın rengindedir (`routePlanned`); şarj durağı haritadaki gibi yeşil daire içinde şimşektir.
///
/// Satırın yüksekliğini doldurur; çağıran satırı `fixedSize(horizontal: false, vertical: true)` ile sarar.
/// İşaretsiz kullanılırsa (bacak satırı) yalnızca çizgi çizilir.
struct PlanTimelineRail: View {
    enum Marker: Equatable {
        /// Başlangıç, ara durak veya hedef: kart renginde daire içinde simge.
        case point(AppIcon)
        /// Şarj durağı: yeşil daire içinde şimşek.
        case charge
    }

    /// Ölçüler (pt). Sütun genişliği işaretin çapıdır; yazı boyutuyla ölçeklenmez, satırlar hizalı kalır.
    enum Metrics {
        static let markerDiameter: CGFloat = Spacing.xl
        static let lineWidth: CGFloat = Spacing.xs / 2
        static let borderWidth: CGFloat = Spacing.xs / 2
        /// İşaretin üstündeki çizgi: işaret kartın ilk metin satırıyla hizalanır (kartın dış ve iç boşluğu).
        static let markerTopInset: CGFloat = Spacing.lg
    }

    var marker: Marker?
    var hasLineAbove = true
    var hasLineBelow = true

    var body: some View {
        VStack(spacing: 0) {
            if let marker {
                line(visible: hasLineAbove)
                    .frame(height: Metrics.markerTopInset)
                markerView(marker)
                line(visible: hasLineBelow)
                    .frame(maxHeight: .infinity)
            } else {
                line(visible: true)
                    .frame(maxHeight: .infinity)
            }
        }
        .frame(width: Metrics.markerDiameter)
        .accessibilityHidden(true)
    }

    private func line(visible: Bool) -> some View {
        Rectangle()
            .fill(visible ? Theme.routePlanned : .clear)
            .frame(width: Metrics.lineWidth)
    }

    @ViewBuilder private func markerView(_ marker: Marker) -> some View {
        switch marker {
        case .point(let icon):
            icon
                .font(Typography.captionSmall.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .frame(width: Metrics.markerDiameter, height: Metrics.markerDiameter)
                .background(Theme.backgroundCard, in: Circle())
                .overlay { Circle().strokeBorder(Theme.routePlanned, lineWidth: Metrics.borderWidth) }
        case .charge:
            AppIcon.charger
                .font(Typography.captionSmall.weight(.bold))
                .foregroundStyle(Theme.mapPinSurface)
                .frame(width: Metrics.markerDiameter, height: Metrics.markerDiameter)
                .background(Theme.brandPrimary, in: Circle())
        }
    }
}
