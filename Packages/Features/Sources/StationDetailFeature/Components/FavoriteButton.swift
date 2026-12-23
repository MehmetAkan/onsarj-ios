import DesignSystem
import SwiftUI

/// Favori düğmesi: gri daire içinde boş ya da dolu kalp, nötr renkte. Pin detayında "Yol tarifi al"ın yanında büyük,
/// başka bir yığında itilen detayda üstte paylaşın yanında normal boyutta durur. Detay yüklenene kadar soluk ve pasif.
struct FavoriteButton: View {
    let isFavorite: Bool
    let isEnabled: Bool
    var size: CircleIconButton.Size = .regular
    let action: () -> Void

    private var labelKey: String {
        isFavorite ? "stationDetail.favorite.remove" : "stationDetail.favorite.add"
    }

    var body: some View {
        CircleIconButton(
            icon: isFavorite ? .favoriteSelected : .favorite,
            accessibilityLabel: Text(StationDetailText.localized(labelKey)),
            size: size,
            action: action
        )
        .disabled(!isEnabled)
        .sensoryFeedback(.selection, trigger: isFavorite)
        .accessibilityIdentifier("stationDetail.favorite")
    }
}
