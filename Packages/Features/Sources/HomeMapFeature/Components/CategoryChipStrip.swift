import DesignSystem
import Localization
import MapEngine
import OnsarjDomain
import SwiftUI

/// Ana sayfadaki yatay kayan kategori şeridi. Kullanıcının kayıtlı evi varsa ilk çip "Ev"dir (`HomeShortcutModel`).
///
/// Şerit ekranın iki kenarına dayanır; ilk çipin solundaki `Spacing.screenMargin` boşluk
/// içeriğin parçasıdır, bu yüzden çipler kayarken kenara kadar gider ve sağ kenarda kesilen çip
/// şeridin kaydırılabildiğini gösterir.
///
/// Yatay sürükleme şeridi kaydırır; dikey sürükleme alt sayfaya kalır (`DetentSheet` yatay
/// başlayan sürüklemeyi yok sayar).
///
/// Akaryakıt şeritte yoktur; arama sayfasının "Kategoriler" ızgarasında durur.
struct CategoryChipStrip: View {
    /// Şeritteki türler, `PlaceCategory.allCases` sırasıyla.
    private static let categories = PlaceCategory.allCases.filter { $0 != .fuel }

    let home: SavedPlace?
    let onHome: (SavedPlace) -> Void
    let onSelect: (PlaceCategory) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Spacing.sm) {
                if let home {
                    CategoryChip("saved.places.home", icon: .home, bundle: .onsarj) { onHome(home) }
                        .accessibilityIdentifier("home.shortcut.home")
                }
                ForEach(Self.categories) { category in
                    CategoryChip(category.titleKey, icon: category.icon, bundle: .onsarj) {
                        onSelect(category)
                    }
                }
            }
            .padding(.horizontal, Spacing.screenMargin)
        }
        .scrollIndicators(.hidden)
        .accessibilityElement(children: .contain)
    }
}
