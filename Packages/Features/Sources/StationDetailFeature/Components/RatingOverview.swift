import DesignSystem
import OnsarjDomain
import SwiftUI

/// Oylar sayfasının üstü: büyük ortalama ve oy sayısı, altında 5'ten 1'e puanların çubukları.
struct RatingOverview: View {
    let distribution: RatingDistribution
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            summary
            VStack(spacing: Spacing.sm) {
                ForEach(Array(RatingDistribution.scores.reversed()), id: \.self) { score in
                    row(score)
                }
            }
        }
    }

    private var summary: some View {
        let average = distribution.summary.average.formatted(.number.precision(.fractionLength(1)).locale(locale))
        let count = distribution.summary.count.formatted(.number.locale(locale))
        return HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
            Text(verbatim: average)
                .font(Typography.numericLarge)
                .foregroundStyle(Theme.textPrimary)
            AppIcon.rating
                .font(Typography.headline)
                .foregroundStyle(Theme.brandPrimary)
            Text(StationDetailText.format("stationRatings.count", count))
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            StationDetailText.format("stationDetail.rating.accessibility", average, distribution.summary.count))
    }

    private func row(_ score: Int) -> some View {
        let count = distribution.count(of: score)
        return HStack(spacing: Spacing.sm) {
            Text(verbatim: score.formatted(.number.locale(locale)))
                .font(Typography.numeric)
                .foregroundStyle(Theme.textSecondary)
            ProgressView(value: Double(count), total: Double(max(distribution.summary.count, 1)))
                .tint(Theme.brandPrimary)
            Text(verbatim: count.formatted(.number.locale(locale)))
                .font(Typography.numeric)
                .foregroundStyle(Theme.textSecondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(StationDetailText.format("stationRatings.row.accessibility", score, count))
    }
}
