import DesignSystem
import OnsarjDomain
import SwiftUI

/// Plan sonucunda bir durağın veya alternatifin balonu: beyaz, gölgeli, alt kenarındaki okla noktaya bağlı.
/// R1'deki "Tahmini rota" etiketiyle (`RouteLabelView`) aynı dil.
///
/// İstasyon pini gibi bir kez çizilip stile görsel olarak eklenir (`RoutePlanLayer`). Okun ucu görselin alt
/// kenarının ortasındadır; katman görseli `boxPadding` kadar aşağı kaydırır, uç noktaya değer.
struct RouteBalloonView: View {
    enum Content: Equatable {
        case stop(MapRoutePlan.Balloon.Kind, text: String)
        case comparison(MapRoutePlan.Comparison)
    }

    /// Kaynak ölçüler (pt).
    enum Metrics {
        static let horizontalPadding: CGFloat = Spacing.md
        static let verticalPadding: CGFloat = Spacing.xs + Spacing.xs / 2
        static let comparisonPadding: CGFloat = Spacing.sm
        static let arrowWidth: CGFloat = Spacing.md
        static let arrowHeight: CGFloat = Spacing.xs + Spacing.xs / 2
        static let iconSpacing: CGFloat = Spacing.xs / 2
        /// Görselin kutusu: gölgeye yer açmak için balonun çevresinde boşluk.
        static let boxPadding: CGFloat = Spacing.sm
        static let shadowRadius: CGFloat = Spacing.xs
        static let shadowOffsetY: CGFloat = Spacing.xs / 2
    }

    let content: Content

    var body: some View {
        VStack(spacing: 0) {
            bubble
            BalloonArrow()
                .fill(Theme.mapPinSurface)
                .frame(width: Metrics.arrowWidth, height: Metrics.arrowHeight)
        }
        .compositingGroup()
        .shadow(color: Theme.shadowFloating, radius: Metrics.shadowRadius, y: Metrics.shadowOffsetY)
        .padding(Metrics.boxPadding)
    }

    @ViewBuilder private var bubble: some View {
        switch content {
        case .stop(let kind, let text):
            HStack(spacing: Metrics.iconSpacing) {
                icons(kind)
                Text(verbatim: text)
                    .font(Typography.numeric)
                    .foregroundStyle(Theme.textPrimary)
            }
            .lineLimit(1)
            .padding(.horizontal, Metrics.horizontalPadding)
            .padding(.vertical, Metrics.verticalPadding)
            .background(Theme.mapPinSurface, in: Capsule())
        case .comparison(let comparison):
            VStack(alignment: .leading, spacing: Spacing.xs / 2) {
                Text(verbatim: comparison.delta)
                    .font(Typography.numeric)
                    .foregroundStyle(Theme.textPrimary)
                if let text = comparison.advantageText {
                    HStack(spacing: Spacing.xs) {
                        comparison.advantage.map(Self.icon)?
                            .foregroundStyle(Theme.availabilityAvailable)
                        Text(verbatim: text)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .font(Typography.captionSmall)
                }
            }
            .lineLimit(1)
            .padding(Metrics.comparisonPadding)
            .background(Theme.mapPinSurface, in: RoundedRectangle(cornerRadius: Radius.chip))
        }
    }

    @ViewBuilder private func icons(_ kind: MapRoutePlan.Balloon.Kind) -> some View {
        switch kind {
        case .charge(let speed):
            HStack(spacing: 0) {
                ForEach(0..<speed.boltCount, id: \.self) { _ in AppIcon.charger }
            }
            .font(Typography.secondary)
            .foregroundStyle(Theme.availabilityAvailable)
        case .waypoint:
            AppIcon.routeStop.font(Typography.secondary).foregroundStyle(Theme.textPrimary)
        case .destination:
            AppIcon.routeDestination.font(Typography.secondary).foregroundStyle(Theme.textPrimary)
        }
    }

    static func icon(_ advantage: PlanAdvantage) -> AppIcon {
        switch advantage {
        case .energySaving: .planEnergySaving
        case .fewerStops: .planChargeStops
        case .faster: .planFaster
        }
    }
}

/// Balonun alt kenarındaki aşağı bakan üçgen ok.
private struct BalloonArrow: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

/// Plan sonucunda şarj durağının noktası: küçük yeşil daire içinde şimşek, beyaz çerçeveli. İstasyon pininden
/// ayrıdır (CLAUDE.md 5.4 yine geçerlidir: stil katmanı olarak çizilir). Navigasyon haritası planın şarj duraklarını
/// aynı işaretle çizer (`NavigationStopLayer`).
package struct ChargeStopMarkerView: View {
    enum Metrics {
        static let diameter: CGFloat = 24
        static let borderWidth: CGFloat = 2
        static let boxPadding: CGFloat = Spacing.xs
        static let shadowRadius: CGFloat = Spacing.xs / 2
    }

    package init() {}

    package var body: some View {
        AppIcon.charger
            .font(Typography.captionSmall.weight(.bold))
            .foregroundStyle(Theme.mapPinSurface)
            .frame(width: Metrics.diameter, height: Metrics.diameter)
            .background(Theme.brandPrimary, in: Circle())
            .overlay { Circle().strokeBorder(Theme.mapPinSurface, lineWidth: Metrics.borderWidth) }
            .shadow(color: Theme.shadowFloating, radius: Metrics.shadowRadius)
            .padding(Metrics.boxPadding)
    }
}

#if DEBUG
#Preview("Plan balonları") {
    VStack(spacing: Spacing.md) {
        RouteBalloonView(content: .stop(.charge(.fast), text: "21 dk"))
        RouteBalloonView(content: .stop(.charge(.ultraFast), text: "35 dk"))
        RouteBalloonView(content: .stop(.waypoint, text: "%95"))
        RouteBalloonView(content: .stop(.destination, text: "%10"))
        RouteBalloonView(
            content: .comparison(.init(delta: "−14 dk", advantage: .energySaving, advantageText: "Enerji tasarrufu")))
        ChargeStopMarkerView()
    }
    .padding(Spacing.xl)
    .background(Theme.backgroundSheet)
}
#endif
