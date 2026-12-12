import Foundation
import OnsarjDomain

/// Arama geçmişini `UserDefaults`'ta tek anahtarda JSON olarak saklar; en çok `capacity` kayıt, en yenisi başta.
///
/// Kayıtta yalnızca tür, kimlik, ad ve alt başlık bulunur; **koordinat yoktur** (K-29). Okunurken tanınmayan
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

/// Saklanan biçim: `{"kind": "station", "id": "st_001", "title": "…", "subtitle": "…"}`.
struct SearchHistoryRecord: Codable, Equatable {
    static let stationKind = "station"

    let kind: String
    let id: String
    let title: String
    let subtitle: String?

    init(_ entry: SearchHistoryEntry) {
        switch entry.target {
        case .station(let id):
            kind = Self.stationKind
            self.id = id.rawValue
        }
        title = entry.title
        subtitle = entry.subtitle
    }

    var entry: SearchHistoryEntry? {
        guard kind == Self.stationKind, !id.isEmpty, !title.isEmpty else { return nil }
        return SearchHistoryEntry(target: .station(Station.ID(id)), title: title, subtitle: subtitle)
    }
}
