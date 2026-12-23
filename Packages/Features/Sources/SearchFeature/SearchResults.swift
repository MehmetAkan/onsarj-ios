import OnsarjDomain

/// Arama sayfasında bir satır ve seçilince neye çözüleceği.
struct SearchItem: Sendable, Hashable, Identifiable {
    enum Target: Sendable, Hashable {
        /// Yer önerisi; konumu seçilince `PlaceSearching.resolve(_:)` ile alınır.
        case place(PlaceSuggestion.ID)
        /// Geçmiş kaydı; hedefi seçilince yeniden çözülür.
        case history(SearchHistoryEntry)
    }

    let row: SearchRow
    let target: Target

    var id: SearchRow.ID { row.id }
}

/// Arama sonuçlarının ve geçmişin satırları. Backend istasyon adıyla aramayı sunmadığı için yazarken yalnızca yer
/// önerileri gelir (`Docs/Backend/api-inceleme.md`); istasyonlar geçmişte kalır.
enum SearchResults {
    static func item(_ place: PlaceSuggestion) -> SearchItem {
        let title = place.subtitle.map { "\(place.title), \($0)" } ?? place.title
        return SearchItem(
            row: SearchRow(id: "place:\(place.id.rawValue)", kind: .place, title: title), target: .place(place.id))
    }

    static func item(_ entry: SearchHistoryEntry) -> SearchItem {
        let id: String
        switch entry.target {
        case .station(let station): id = "history:station:\(station.rawValue)"
        }
        return SearchItem(row: SearchRow(id: id, kind: .history, title: entry.title), target: .history(entry))
    }

    /// İstasyonun geçmiş kaydı: ad (satırdaki başlık), ağ ve kimlik; koordinat yok.
    static func entry(for station: Station) -> SearchHistoryEntry {
        SearchHistoryEntry(target: .station(station.id), title: title(station), subtitle: station.network?.name)
    }

    /// "Ağ • İstasyon"; ağ bilinmiyorsa ya da istasyonun adı ağın adını zaten içeriyorsa yalnızca ad.
    static func title(_ station: Station) -> String {
        guard let network = station.network?.name, !station.name.localizedStandardContains(network) else {
            return station.name
        }
        return "\(network) • \(station.name)"
    }
}
