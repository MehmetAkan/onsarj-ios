import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Arama sayfasının "Kategoriler" bölümü: köşeleri yuvarlatılmış açık gri karelerde ince çizgili simge, altında
/// tekil ad. Dört sütun, iki satır; yazı büyüyünce üç sütuna iner. Dokunulan tür `onSelect` ile bildirilir.
struct SearchCategoryTiles: View {
    /// Görselin sırası: Cami, Restoran, Kafe, Market, Eczane, ATM, Otel, Akaryakıt.
    static let categories: [PlaceCategory] = [.mosque, .restaurant, .cafe, .market, .pharmacy, .atm, .hotel, .fuel]

    let onSelect: (PlaceCategory) -> Void

    /// Kartın en/boy oranı: kareden biraz basık.
    private static let tileAspectRatio: CGFloat = 1.15

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        LazyVGrid(columns: columns, alignment: .center, spacing: Spacing.lg) {
            ForEach(Self.categories) { category in
                tile(category)
            }
        }
        .padding(.horizontal, Spacing.screenMargin)
        .accessibilityElement(children: .contain)
    }

    private var columns: [GridItem] {
        let count = dynamicTypeSize >= .xxLarge ? 3 : 4
        return Array(repeating: GridItem(.flexible(), spacing: Spacing.md, alignment: .top), count: count)
    }

    private func tile(_ category: PlaceCategory) -> some View {
        Button {
            onSelect(category)
        } label: {
            VStack(spacing: Spacing.sm) {
                RoundedRectangle(cornerRadius: Radius.button)
                    .fill(Theme.backgroundCard)
                    .aspectRatio(Self.tileAspectRatio, contentMode: .fit)
                    .overlay {
                        Self.icon(of: category)
                            .font(Typography.title)
                            .foregroundStyle(Theme.textPrimary)
                    }
                Text(Self.titleKey(of: category), bundle: .onsarj)
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("search.category.\(category.id)")
    }

    /// İnce çizgili simge: kareler büyük olduğu için varsayılan çizgi kalın duruyor.
    private static func icon(of category: PlaceCategory) -> AppIcon {
        switch category {
        case .mosque: .categoryMosqueThin
        case .restaurant: .categoryRestaurantThin
        case .cafe: .categoryCafeThin
        case .market: .categoryMarketThin
        case .pharmacy: .categoryPharmacyThin
        case .atm: .categoryATMThin
        case .hotel: .categoryHotelThin
        case .fuel: .categoryFuelThin
        }
    }

    /// Tekil ad ("Cami", "Restoran"); ana sayfa şeridindeki çoğul adlardan ayrıdır.
    static func titleKey(of category: PlaceCategory) -> LocalizedStringKey {
        switch category {
        case .mosque: "search.categoryTile.mosque"
        case .restaurant: "search.categoryTile.restaurant"
        case .cafe: "search.categoryTile.cafe"
        case .market: "search.categoryTile.market"
        case .pharmacy: "search.categoryTile.pharmacy"
        case .atm: "search.categoryTile.atm"
        case .hotel: "search.categoryTile.hotel"
        case .fuel: "search.categoryTile.fuel"
        }
    }
}

#if DEBUG
#Preview("Arama kategorileri") {
    SearchCategoryTiles(onSelect: { _ in })
        .padding(.vertical, Spacing.lg)
        .background(Theme.backgroundSheet)
}
#endif
