import OnsarjDomain

/// Arama sayfasında bir satır ve seçilince neye çözüleceği.
struct SearchItem: Sendable, Hashable, Identifiable {
    enum Target: Sendable, Hashable {
        /// İstasyon araması sonucu; konumu zaten bilinir.
        case station(Station)
        /// Yer önerisi; konumu seçilince `PlaceSearching.resolve(_:)` ile alınır.
        case place(PlaceSuggestion.ID)
        /// Geçmiş kaydı; hedefi seçilince yeniden çözülür.
        case history(SearchHistoryEntry)
    }

    let row: SearchRow
    let target: Target

    var id: SearchRow.ID { row.id }
}

/// Arama sonuçlarının satırları: önce eşleşen istasyonlar (en çok `stationLimit`), sonra yerler.
enum SearchResults {
    /// Öneri listesinde en çok istasyon sayısı.
    static let stationLimit = 3

    static func items(stations: [Station], places: [PlaceSuggestion]) -> [SearchItem] {
        stations.prefix(stationLimit).map(item) + places.map(item)
    }

    static func item(_ station: Station) -> SearchItem {
        SearchItem(
            row: SearchRow(id: "station:\(station.id.rawValue)", kind: .charger, title: title(station)),
            target: .station(station))
    }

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
        SearchHistoryEntry(target: .station(station.id), title: title(station), subtitle: station.network.name)
    }

    /// "Ağ • İstasyon"; istasyonun adı ağın adını zaten içeriyorsa yalnızca ad.
    static func title(_ station: Station) -> String {
        station.name.localizedStandardContains(station.network.name)
            ? station.name : "\(station.network.name) • \(station.name)"
    }
}
