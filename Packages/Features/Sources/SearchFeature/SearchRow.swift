/// Arama sayfasındaki bir satır: yer önerisi, geçmiş kaydı veya şarj istasyonu; yalnızca görünen metin.
///
/// Satırlar `SearchResults` ile Domain tiplerinden kurulur. Tip yalnızca bu özelliğe aittir, Domain'e girmez.
struct SearchRow: Sendable, Identifiable, Hashable {
    enum Kind: Sendable, Hashable {
        /// Konum önerisi.
        case place
        /// Geçmişteki bir arama.
        case history
        /// Şarj istasyonu.
        case charger
    }

    let id: String
    let kind: Kind
    /// Görünen başlık. Yerde "Ad, alt başlık"; istasyonda "Ağ • İstasyon" (ad ağı içeriyorsa yalnızca ad).
    let title: String
}
