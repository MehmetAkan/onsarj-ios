import DesignSystem
import SwiftUI

/// Detay başlığının sağındaki favori düğmesi: boş ya da dolu kalp. Detay yüklenene kadar pasif.
struct FavoriteButton: View {
    let isFavorite: Bool
    let isEnabled: Bool
    let action: () -> Void

    private var labelKey: String {
        isFavorite ? "stationDetail.favorite.remove" : "stationDetail.favorite.add"
    }

    var body: some View {
        Button(action: action) {
            Group {
                if isFavorite {
                    AppIcon.favoriteSelected.foregroundStyle(Theme.brandPrimary)
                } else {
                    AppIcon.favorite.foregroundStyle(Theme.textSecondary)
                }
            }
            .font(Typography.title)
            .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0)
        .sensoryFeedback(.selection, trigger: isFavorite)
        .accessibilityLabel(StationDetailText.localized(labelKey))
        .accessibilityIdentifier("stationDetail.favorite")
    }
}
