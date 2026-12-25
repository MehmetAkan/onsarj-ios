import DesignSystem
import Localization
import OnsarjDomain
import SwiftUI

/// Arama sayfasının "Kategoriler" bölümü: köşeleri yuvarlatılmış açık gri karelerde ince çizgili simge, altında
/// tekil ad. Dört sütun, iki satır; yazı büyüyünce üç sütuna iner.
///
/// "Akaryakıt" bir yer türü değildir (`PlaceCategory`'de yok, backend türü bekleniyor); dokununca arama alanına
/// "Akaryakıt" yazılır ve yer önerileri gelir.
struct SearchCategoryTiles: View {
    /// Izgaradaki öğe.
    enum Item: Hashable, Identifiable {
        case category(PlaceCategory)
        case fuel

        /// Görselin sırası: Cami, Restoran, Kafe, Market, Eczane, ATM, Otel, Akaryakıt.
        static let all: [Item] = [
            .category(.mosque), .category(.restaurant), .category(.cafe), .category(.market),
            .category(.pharmacy), .category(.atm), .category(.hotel), .fuel,
        ]

        var id: String {
            switch self {
            case .category(let category): category.rawValue
            case .fuel: "fuel"
            }
        }
    }

    let onSelect: (Item) -> Void

    /// Kartın en/boy oranı: kareden biraz basık.
    private static let tileAspectRatio: CGFloat = 1.15

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        LazyVGrid(columns: columns, alignment: .center, spacing: Spacing.lg) {
            ForEach(Item.all) { item in
                tile(item)
            }
        }
        .padding(.horizontal, Spacing.screenMargin)
        .accessibilityElement(children: .contain)
    }

    private var columns: [GridItem] {
        let count = dynamicTypeSize >= .xxLarge ? 3 : 4
        return Array(repeating: GridItem(.flexible(), spacing: Spacing.md, alignment: .top), count: count)
    }

    private func tile(_ item: Item) -> some View {
        Button {
            onSelect(item)
        } label: {
            VStack(spacing: Spacing.sm) {
                RoundedRectangle(cornerRadius: Radius.button)
                    .fill(Theme.backgroundCard)
                    .aspectRatio(Self.tileAspectRatio, contentMode: .fit)
                    .overlay {
                        Self.icon(of: item)
                            .font(Typography.title)
                            .foregroundStyle(Theme.textPrimary)
                    }
                Text(Self.titleKey(of: item), bundle: .onsarj)
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("search.category.\(item.id)")
    }

    /// İnce çizgili simge: kareler büyük olduğu için varsayılan çizgi kalın duruyor.
    private static func icon(of item: Item) -> AppIcon {
        switch item {
        case .category(.mosque): .categoryMosqueThin
        case .category(.restaurant): .categoryRestaurantThin
        case .category(.cafe): .categoryCafeThin
        case .category(.market): .categoryMarketThin
        case .category(.pharmacy): .categoryPharmacyThin
        case .category(.atm): .categoryATMThin
        case .category(.hotel): .categoryHotelThin
        case .fuel: .categoryFuelThin
        }
    }

    /// Tekil ad ("Cami", "Restoran"); ana sayfa şeridindeki çoğul adlardan ayrıdır.
    static func titleKey(of item: Item) -> LocalizedStringKey {
        switch item {
        case .category(.mosque): "search.categoryTile.mosque"
        case .category(.restaurant): "search.categoryTile.restaurant"
        case .category(.cafe): "search.categoryTile.cafe"
        case .category(.market): "search.categoryTile.market"
        case .category(.pharmacy): "search.categoryTile.pharmacy"
        case .category(.atm): "search.categoryTile.atm"
        case .category(.hotel): "search.categoryTile.hotel"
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
