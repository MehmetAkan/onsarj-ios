/// Geçmiş kayıtlarının tek kurulduğu yer: arama sayfası (seçilen yer) ve istasyon detayı (açılan istasyon) aynı
/// kurucuları kullanır. Kaydın içeriği değişecekse yalnızca burası değişir.
extension SearchHistoryEntry {
    /// Açılan ya da seçilen istasyon: ad, ağ, konum, adres, ağ logosu ve en yüksek güç.
    public init(station detail: StationDetail) {
        let station = detail.station
        let address = [detail.address, detail.city].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
        self.init(
            target: .station(station.id), title: station.name, subtitle: station.network?.name,
            coordinate: station.coordinate, address: address.isEmpty ? nil : address,
            logoURL: station.network?.logoURL, maxPowerKw: detail.maxPowerKw)
    }

    /// Aramada seçilen yer: ad, adres ve konum. Yer olmayan nokta ("Benim konumum", istasyon) için `nil`.
    public init?(place point: RoutePoint, id: PlaceSuggestion.ID) {
        guard case .place(let name, let subtitle, let coordinate) = point.kind else { return nil }
        self.init(target: .place(id), title: name, subtitle: subtitle, coordinate: coordinate, address: subtitle)
    }
}
