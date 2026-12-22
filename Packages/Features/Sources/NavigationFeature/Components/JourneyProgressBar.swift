import DesignSystem
import Localization
import NavigationEngine
import SwiftUI

/// Yolculuk çubuğu: rotanın tamamı soldan sağa, kalan yol trafik yoğunluğunun rengiyle, geçilen yol gri; aracın yeri
/// bir işaretle gösterilir. Şarj durakları plan haritasındaki işaretin küçüğüdür (marka renginde daire, şarj simgesi);
/// diğer ara duraklar küçük noktadır. Trafik bilgisi olmayan kalan yol rota mavisidir. İşaretlerin beyaz kenarı yakın
/// duraklar üst üste geldiğinde de ayrı okunmalarını sağlar; aracın işareti en üstte çizilir.
struct JourneyProgressBar: View {
    let overview: NavigationRouteOverview?
    let position: Double

    /// Çubuğun kalınlığı, ara durak noktası, şarj durağı işareti ve aracın işareti; yazı boyutuyla büyür.
    @ScaledMetric(relativeTo: .caption) private var height = Spacing.sm
    @ScaledMetric(relativeTo: .caption) private var markerSize = Spacing.lg
    @ScaledMetric(relativeTo: .caption) private var chargeSize = Spacing.xl

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.trafficUnknown)
                ForEach(Array((overview?.spans ?? []).enumerated()), id: \.offset) { _, span in
                    Rectangle()
                        .fill(Self.color(of: span.traffic))
                        .frame(width: max(0, span.end - span.start) * width)
                        .offset(x: span.start * width)
                }
                Rectangle()
                    .fill(Theme.routeTraveled)
                    .frame(width: position * width)
            }
            .frame(height: height)
            .clipShape(Capsule())
            .overlay(alignment: .leading) {
                ZStack(alignment: .leading) {
                    stopMarkers(width: width)
                    carMarker.offset(x: position * width - markerSize / 2)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .frame(height: max(markerSize, chargeSize))
        .accessibilityElement()
        .accessibilityLabel(Text("navigation.progress", bundle: .onsarj))
        .accessibilityValue(NavigationText.format("navigation.progress.value %lld", Int((position * 100).rounded())))
        .accessibilityIdentifier("navigation.progress")
    }

    private func stopMarkers(width: CGFloat) -> some View {
        ForEach(overview?.stopMarkers ?? [], id: \.stopIndex) { marker in
            if marker.isCharge {
                chargeMarker.offset(x: marker.position * width - chargeSize / 2)
            } else {
                Circle()
                    .fill(Theme.backgroundSheet)
                    .overlay(Circle().strokeBorder(Theme.textSecondary, lineWidth: Spacing.xs / 4))
                    .frame(width: height, height: height)
                    .offset(x: marker.position * width - height / 2)
            }
        }
    }

    private var carMarker: some View {
        Circle()
            .fill(Theme.textPrimary)
            .overlay(Circle().strokeBorder(Theme.backgroundSheet, lineWidth: Spacing.xs / 2))
            .frame(width: markerSize, height: markerSize)
    }

    /// Plan haritasındaki şarj durağı işaretinin (`MapEngine` `ChargeStopMarkerView`) çubuk boyutu.
    private var chargeMarker: some View {
        AppIcon.charger
            .font(Typography.captionSmall.weight(.bold))
            .foregroundStyle(Theme.mapPinSurface)
            .frame(width: chargeSize, height: chargeSize)
            .background(Theme.brandPrimary, in: Circle())
            .overlay { Circle().strokeBorder(Theme.mapPinSurface, lineWidth: Spacing.xs / 2) }
    }

    static func color(of traffic: NavigationRouteOverview.Traffic) -> Color {
        switch traffic {
        case .unknown: Theme.trafficUnknown
        case .low: Theme.trafficLow
        case .moderate: Theme.trafficModerate
        case .heavy: Theme.trafficHeavy
        case .severe: Theme.trafficSevere
        }
    }
}
