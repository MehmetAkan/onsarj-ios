import DesignSystem
import Localization
import SwiftUI

/// Alt şerit, tek satır: varış saati, kalan mesafe ve navigasyonu bitiren "×"; altında küçük yazıyla sıradaki durak
/// (şarj durağında varıştaki batarya). Rakamların başlığı ekranda yazmaz (saat ve birim ayırt ettirir), VoiceOver
/// okur.
struct TripSummaryBar: View {
    let summary: NavigationSummary
    let onEnd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(spacing: Spacing.lg) {
                metric("navigation.arrival", value: summary.arrival.map { NavigationText.clock($0) } ?? "–")
                metric(
                    "navigation.remaining",
                    value: summary.remainingMeters.map { NavigationText.remainingDistance(meters: $0) } ?? "–")
                Spacer(minLength: 0)
                CircleIconButton(
                    icon: .close, accessibilityLabel: Text("navigation.end", bundle: .onsarj), action: onEnd
                )
                .accessibilityIdentifier("navigation.end")
            }
            if let name = summary.nextStopName {
                nextStop(name)
            }
        }
        .padding(.vertical, Spacing.sm)
        .padding(.leading, Spacing.lg)
        .padding(.trailing, Spacing.sm)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.card))
    }

    private func metric(_ titleKey: LocalizedStringKey, value: String) -> some View {
        Text(value)
            .font(Typography.numericStrong)
            .foregroundStyle(Theme.textPrimary)
            .accessibilityLabel(Text(titleKey, bundle: .onsarj))
            .accessibilityValue(value)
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
        .padding(.bottom, Spacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("navigation.nextStop")
    }
}
