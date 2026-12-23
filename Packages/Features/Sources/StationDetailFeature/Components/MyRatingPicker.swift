import DesignSystem
import SwiftUI

/// "Oyunuz": beş yıldız; dokunulan yıldıza kadar dolar ve oy kaydedilir. Oy varsa altında "Oyumu sil". İstek
/// sürerken dokunuşlar kapalıdır.
struct MyRatingPicker: View {
    let myRating: Int?
    let isSaving: Bool
    let onRate: (Int) -> Void
    let onRemove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            SectionTitle(key: "stationRatings.yours")
            Text(StationDetailText.localized("stationRatings.yours.hint"))
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
            HStack(spacing: Spacing.xs) {
                ForEach(1...5, id: \.self) { score in
                    star(score)
                }
            }
            if myRating != nil {
                Button(action: onRemove) {
                    Text(StationDetailText.localized("stationRatings.remove"))
                        .font(Typography.body)
                        .foregroundStyle(Theme.textError)
                        .frame(minHeight: Spacing.minTapTarget)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("stationRatings.remove")
            }
        }
        .disabled(isSaving)
        .sensoryFeedback(.selection, trigger: myRating)
    }

    private func star(_ score: Int) -> some View {
        let isFilled = score <= (myRating ?? 0)
        return Button {
            onRate(score)
        } label: {
            AppIcon.rating
                .font(Typography.title)
                .foregroundStyle(isFilled ? Theme.brandPrimary : Theme.textDisabled)
                .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(StationDetailText.format("stationRatings.star.accessibility", score))
        .accessibilityAddTraits(score == myRating ? .isSelected : [])
        .accessibilityIdentifier("stationRatings.star.\(score)")
    }
}
