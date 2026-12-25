import Foundation
import OnsarjDomain

/// Arama geçmişini `UserDefaults`'ta tek anahtarda JSON olarak saklar; en çok `capacity` kayıt, en yenisi başta.
///
/// Kayıtta tür (istasyon ya da yer), kimlik, ad, alt başlık ve özet (konum, adres, logo, güç) bulunur. Yalnızca
/// cihazda durur; çıkış ve hesap silmede `removeAll()` ile temizlenir (K-29 ek notu, 2026-12-25). Okunurken tanınmayan
/// türdeki veya boş kimlikli kayıt atlanır; çözülemeyen kayıt boş geçmiş sayılır.
///
/// **Eşzamanlılık:** `UserDefaultsRoutePreferencesStore` ile aynı yaklaşım: depo yalnızca suite adını tutar ve
/// her çağrıda `UserDefaults`'u o adla açar.
public struct UserDefaultsSearchHistoryStore: SearchHistoryStoring {
    /// En çok kayıt sayısı.
    public static let capacity = 20
    static let key = "onsarj.searchHistory"

    private let suiteName: String?

    /// - Parameter suiteName: `UserDefaults` suite'i; `nil` uygulamanın standart deposudur. Testler kendi
    ///   suite'ini verir.
    public init(suiteName: String? = nil) {
        self.suiteName = suiteName
    }

    public func entries() async -> [SearchHistoryEntry] {
        guard let data = defaults()?.data(forKey: Self.key),
            let records = try? JSONDecoder().decode([SearchHistoryRecord].self, from: data)
        else { return [] }
        return records.compactMap(\.entry)
    }

    public func record(_ entry: SearchHistoryEntry) async {
        var entries = await entries()
        entries.removeAll { $0.target == entry.target }
        entries.insert(entry, at: 0)
        save(Array(entries.prefix(Self.capacity)))
    }

    public func remove(_ target: SearchHistoryEntry.Target) async {
        var entries = await entries()
        entries.removeAll { $0.target == target }
        save(entries)
    }

    public func removeAll() async {
        clear()
    }

    /// Tüm geçmişi hemen siler; açılışta beklemeden çağrılabilir (fixture sıfırlaması).
    public func clear() {
        defaults()?.removeObject(forKey: Self.key)
    }

    private func save(_ entries: [SearchHistoryEntry]) {
        guard let data = try? JSONEncoder().encode(entries.map(SearchHistoryRecord.init)) else { return }
        defaults()?.set(data, forKey: Self.key)
    }

    /// Suite adı geçersizse `nil`; depo o zaman boş davranır.
    private func defaults() -> UserDefaults? {
        guard let suiteName else { return .standard }
        return UserDefaults(suiteName: suiteName)
    }
}

/// Saklanan biçim (`kind`: `station` ya da `place`): `{"kind": "station", "id": "st_001", "title": "…",
/// "subtitle": "…", "latitude": 36.9, "longitude": 30.7, "address": "…", "logoUrl": "https://…", "maxPowerKw": 180}`.
/// Özet alanları isteğe bağlıdır; onlarsız eski istasyon kayıtları da okunur. Yer kaydında konum zorunludur.
struct SearchHistoryRecord: Codable, Equatable {
    static let stationKind = "station"
    static let placeKind = "place"

    let kind: String
    let id: String
    let title: String
    let subtitle: String?
    let latitude: Double?
    let longitude: Double?
    let address: String?
    let logoUrl: URL?
    let maxPowerKw: Double?

    init(_ entry: SearchHistoryEntry) {
        switch entry.target {
        case .station(let id):
            kind = Self.stationKind
            self.id = id.rawValue
        case .place(let id):
            kind = Self.placeKind
            self.id = id.rawValue
        }
        title = entry.title
        subtitle = entry.subtitle
        latitude = entry.coordinate?.latitude
        longitude = entry.coordinate?.longitude
        address = entry.address
        logoUrl = entry.logoURL
        maxPowerKw = entry.maxPowerKw
    }

    var entry: SearchHistoryEntry? {
        guard !id.isEmpty, !title.isEmpty, let target else { return nil }
        return SearchHistoryEntry(
            target: target, title: title, subtitle: subtitle, coordinate: coordinate,
            address: address, logoURL: logoUrl, maxPowerKw: maxPowerKw)
    }

    /// Yer kaydı konumsuz kullanılamaz (rota noktası konumdan kurulur); tanınmayan tür atlanır.
    private var target: SearchHistoryEntry.Target? {
        switch kind {
        case Self.stationKind: .station(Station.ID(id))
        case Self.placeKind where coordinate != nil: .place(PlaceSuggestion.ID(id))
        default: nil
        }
    }

    /// Konum yalnızca geçerli bir enlem ve boylam çiftiyse okunur; bozuk kayıtta uzaklık yazılmaz.
    private var coordinate: GeoCoordinate? {
        guard let latitude, let longitude, (-90...90).contains(latitude), (-180...180).contains(longitude) else {
            return nil
        }
        return GeoCoordinate(latitude: latitude, longitude: longitude)
    }
}
