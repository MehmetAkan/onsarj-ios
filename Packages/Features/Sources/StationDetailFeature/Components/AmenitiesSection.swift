import DesignSystem
import OnsarjDomain
import SwiftUI

/// "Olanaklar": başlık, sağda "Oyları göster" bağlantısı ve olanak çipleri. Olanak yoksa bölüm gösterilmez.
struct AmenitiesSection: View {
    let amenities: [Amenity]
    let onShowReviews: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle(key: "stationDetail.amenities")
                Spacer(minLength: Spacing.sm)
                ShowReviewsLink(action: onShowReviews)
            }
            WrappingHStack(spacing: Spacing.sm) {
                ForEach(amenities, id: \.self) { AmenityChip(amenity: $0) }
            }
        }
    }
}

/// Olanak çipi: simge ve ad. Bilgi gösterir, dokunulamaz.
struct AmenityChip: View {
    let amenity: Amenity

    var body: some View {
        Label(title: { Text(StationDetailText.localized(amenity.nameKey)) }, icon: { amenity.icon })
            .font(Typography.secondary)
            .foregroundStyle(Theme.textPrimary)
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.chip))
    }
}
