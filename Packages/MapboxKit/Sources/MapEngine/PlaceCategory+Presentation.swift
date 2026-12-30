import DesignSystem
import OnsarjDomain
import SwiftUI

/// Yer türünün görünümü: simgesi ve etiketi. Ana sayfadaki kategori şeridi, arama sayfasının kategorileri ve
/// navigasyon haritasındaki arama sonuçları aynı eşlemeyi kullanır.
///
/// Domain simge ve metin bilmez (CLAUDE.md 5.1). Eşleme, yer türünü haritada gösteren özelliklerin hepsinin bağlı
/// olduğu harita modülünde durur; özellikler birbirini import etmeden aynı simgeyi ve etiketi kullanır (5.3).
extension PlaceCategory {
    public var icon: AppIcon {
        switch self {
        case .restaurant: .categoryRestaurant
        case .cafe: .categoryCafe
        case .mosque: .categoryMosque
        case .market: .categoryMarket
        case .pharmacy: .categoryPharmacy
        case .atm: .categoryATM
        case .hotel: .categoryHotel
        case .fuel: .categoryFuel
        }
    }

    /// Etiketin String Catalog anahtarı ("Restoran", "Eczane").
    public var titleKey: LocalizedStringKey {
        switch self {
        case .restaurant: "category.restaurant"
        case .cafe: "category.cafe"
        case .mosque: "category.mosque"
        case .market: "category.market"
        case .pharmacy: "category.pharmacy"
        case .atm: "category.atm"
        case .hotel: "category.hotel"
        case .fuel: "category.fuel"
        }
    }
}
