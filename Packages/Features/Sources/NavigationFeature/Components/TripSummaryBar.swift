import DesignSystem
import Localization
import SwiftUI

/// Alt şerit: varış saati, kalan mesafe, sıradaki durak (şarj durağında varıştaki batarya) ve "Bitir".
struct TripSummaryBar: View {
    let summary: NavigationSummary
    let onEnd: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack(spacing: Spacing.lg) {
                metric("navigation.arrival", value: summary.arrival.map { NavigationText.clock($0) } ?? "–")
                metric(
                    "navigation.remaining",
                    value: summary.remainingMeters.map { NavigationText.remainingDistance(meters: $0) } ?? "–")
                Spacer(minLength: 0)
                SecondaryButton("navigation.end", bundle: .onsarj, fillsWidth: false, action: onEnd)
                    .accessibilityIdentifier("navigation.end")
            }
            if let name = summary.nextStopName {
                nextStop(name)
            }
        }
        .padding(Spacing.lg)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.sheet))
    }

    private func metric(_ titleKey: LocalizedStringKey, value: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(titleKey, bundle: .onsarj)
                .font(Typography.caption)
                .foregroundStyle(Theme.textSecondary)
            Text(value)
                .font(Typography.numericLarge)
                .foregroundStyle(Theme.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }

    private func nextStop(_ name: String) -> some View {
        HStack(spacing: Spacing.sm) {
            (summary.nextStopIsCharge ? AppIcon.charger : AppIcon.routeDestination)
                .foregroundStyle(Theme.textSecondary)
            Text(name)
                .font(Typography.secondary)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
            if summary.nextStopIsCharge, let percent = summary.nextStopBatteryPercent {
                Text(NavigationText.format("navigation.nextStop.battery", percent))
                    .font(Typography.numeric)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("navigation.nextStop")
    }
}
