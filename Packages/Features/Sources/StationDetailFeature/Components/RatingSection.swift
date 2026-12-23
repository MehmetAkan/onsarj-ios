import DesignSystem
import OnsarjDomain
import SwiftUI

/// "Derecelendirme": puan varsa "4,6 ★ (23)", yoksa "Değerlendirme yok". `onShowReviews` verilirse başlığın sağında
/// "Oyları göster" çıkar (olanaklar bölümü yokken oylara giden tek yol).
struct RatingSection: View {
    let rating: RatingSummary?
    let onShowReviews: (() -> Void)?
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle(key: "stationDetail.rating")
                if let onShowReviews {
                    Spacer(minLength: Spacing.sm)
                    ShowReviewsLink(action: onShowReviews)
                }
            }
            if let rating {
                let average = rating.average.formatted(.number.precision(.fractionLength(1)).locale(locale))
                HStack(spacing: Spacing.xs) {
                    Text(verbatim: average).font(Typography.numeric).foregroundStyle(Theme.textPrimary)
                    AppIcon.rating.foregroundStyle(Theme.textPrimary)
                    Text(verbatim: "(\(rating.count.formatted(.number.locale(locale))))")
                        .foregroundStyle(Theme.textSecondary)
                }
                .font(Typography.body)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(
                    StationDetailText.format("stationDetail.rating.accessibility", average, rating.count))
            } else {
                Text(StationDetailText.localized("stationDetail.noRating"))
                    .font(Typography.body)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }
}

/// "Oyları göster" bağlantısı (olanaklar ve derecelendirme başlıklarının sağında).
struct ShowReviewsLink: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(StationDetailText.localized("stationDetail.showReviews"))
                .font(Typography.body)
                .foregroundStyle(Theme.brandPrimary)
                .frame(minHeight: Spacing.minTapTarget)
        }
        .buttonStyle(.plain)
    }
}
