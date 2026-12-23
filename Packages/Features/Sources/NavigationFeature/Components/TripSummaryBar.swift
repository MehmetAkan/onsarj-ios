import DesignSystem
import Localization
import NavigationEngine
import SwiftUI

/// Alt şerit. Üstte tek satır: solda rotanın tamamını gösteren düğme ve varış saati, tam ortada kalan süre (aynı boyda
/// ama kalın, kalan yolun trafiğine göre renkli), sağda kalan mesafe ve navigasyonu bitiren "×". Altında yolculuk
/// çubuğu (`JourneyProgressBar`), en altta küçük yazıyla sıradaki durak (şarj durağında varıştaki batarya).
/// Bağlantı yokken (`isStale`) en alt satırın sağında "Güncel değil" yazar: varış saati ve batarya tahmini son
/// alınan değerlerdir (CLAUDE.md 5.5).
/// Rakamların başlığı ekranda yazmaz (saat ve birim ayırt ettirir), VoiceOver okur.
///
/// Süre, iki yan eşit genişlikte tutularak tam ortada kalır; saat ve mesafenin uzunluğu değişse de kaymaz. Satır
/// sığmazsa (büyük yazı, küçük ekran) süre üstte ortada, saat ve mesafe altında iki yanda durur.
struct TripSummaryBar: View {
    let summary: NavigationSummary
    let overview: NavigationRouteOverview?
    let isStale: Bool
    let onShowRoute: () -> Void
    let onEnd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.sm) {
                    leadingGroup.frame(maxWidth: .infinity, alignment: .leading)
                    remainingTime.fixedSize()
                    trailingGroup.frame(maxWidth: .infinity, alignment: .trailing)
                }
                VStack(spacing: Spacing.xs) {
                    remainingTime
                    HStack(spacing: Spacing.sm) {
                        leadingGroup
                        Spacer(minLength: 0)
                        trailingGroup
                    }
                }
            }
            if let position = summary.routePosition {
                JourneyProgressBar(overview: overview, position: position)
                    .padding(.horizontal, Spacing.sm)
            }
            if summary.nextStopName != nil || isStale {
                HStack(spacing: Spacing.sm) {
                    if let name = summary.nextStopName {
                        nextStop(name)
                    }
                    Spacer(minLength: 0)
                    if isStale {
                        staleBadge
                    }
                }
                .padding(.bottom, Spacing.xs)
            }
        }
        .padding(Spacing.sm)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.card))
    }

    private var leadingGroup: some View {
        HStack(spacing: Spacing.xs) {
            CircleIconButton(
                icon: .routeOverview, accessibilityLabel: Text("navigation.map.showRoute", bundle: .onsarj),
                size: .compact, action: onShowRoute
            )
            .accessibilityIdentifier("navigation.showRoute")
            metric("navigation.arrival", value: summary.arrival.map { NavigationText.clock($0) } ?? "–")
        }
    }

    private var trailingGroup: some View {
        HStack(spacing: Spacing.xs) {
            metric(
                "navigation.remaining",
                value: summary.remainingMeters.map { NavigationText.remainingDistance(meters: $0) } ?? "–")
            CircleIconButton(
                icon: .close, accessibilityLabel: Text("navigation.end", bundle: .onsarj), size: .compact,
                action: onEnd
            )
            .accessibilityIdentifier("navigation.end")
        }
    }

    private func metric(_ titleKey: LocalizedStringKey, value: String) -> some View {
        Text(value)
            .font(Typography.numeric)
            .foregroundStyle(Theme.textPrimary)
            .lineLimit(1)
            .fixedSize()
            .accessibilityLabel(Text(titleKey, bundle: .onsarj))
            .accessibilityValue(value)
    }

    @ViewBuilder
    private var remainingTime: some View {
        if let seconds = summary.remainingTime {
            Text(NavigationText.remainingTime(seconds: seconds))
                .font(Typography.numericEmphasis)
                .foregroundStyle(timeColor)
                .lineLimit(1)
                .accessibilityLabel(Text("navigation.remainingTime.title", bundle: .onsarj))
                .accessibilityValue(
                    NavigationText.format(
                        "navigation.remainingTime.accessibility %@",
                        NavigationText.remainingTime(seconds: seconds, spoken: true))
                )
                .accessibilityIdentifier("navigation.remainingTime")
        } else {
            Text(verbatim: "–")
                .font(Typography.numericEmphasis)
                .foregroundStyle(Theme.textPrimary)
        }
    }

    /// Kalan yolun trafiğine göre: açık yeşil, orta turuncu, yoğun kırmızı; trafik bilgisi yoksa düz yazı rengi.
    private var timeColor: Color {
        switch summary.routePosition.flatMap({ overview?.remainingTraffic(after: $0) }) {
        case .low: Theme.textTrafficLow
        case .moderate: Theme.textTrafficModerate
        case .heavy, .severe: Theme.textTrafficHeavy
        case .unknown, nil: Theme.textPrimary
        }
    }

    private func nextStop(_ name: String) -> some View {
        HStack(spacing: Spacing.xs) {
            (summary.nextStopIsCharge ? AppIcon.charger : AppIcon.routeDestination)
                .font(Typography.captionSmall)
                .foregroundStyle(Theme.textSecondary)
            Text(name)
                .font(Typography.captionSmall)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
            if summary.nextStopIsCharge, let percent = summary.nextStopBatteryPercent {
                Text(NavigationText.format("navigation.nextStop.battery", percent))
                    .font(Typography.numericSmall)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("navigation.nextStop")
    }

    private var staleBadge: some View {
        Label {
            Text("navigation.stale", bundle: .onsarj)
        } icon: {
            AppIcon.warning
        }
        .font(Typography.captionSmall.weight(.semibold))
        .foregroundStyle(Theme.onCautionSubtle)
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, Spacing.xs)
        .background(Theme.cautionSubtle, in: Capsule())
        .accessibilityLabel(Text("navigation.stale.accessibility", bundle: .onsarj))
        .accessibilityIdentifier("navigation.stale")
    }
}
