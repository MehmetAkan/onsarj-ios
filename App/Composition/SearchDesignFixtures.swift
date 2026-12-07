#if DEBUG
import Foundation
import OnsarjDomain
import SearchFeature

/// Arama sayfasının tasarım verisi. **Geçicidir** (K-23 ile aynı ilke): arama kaynağı
/// kararlaştırılıp bağlanınca bu dosya silinir. Yalnızca Debug derlemesinde var.
///
/// Satırlar yalnızca başlık taşır; Hedefler'in ihtiyaç duyduğu konum `routePoint(for:)` ile satır kimliğinden
/// çözülür. Adlar ve koordinatlar ÖRNEKTİR (şehir merkezlerinin yaklaşık konumu); istasyonlar haritadaki fixture
/// istasyonlarıyla ilgili değildir.
nonisolated enum SearchDesignFixtures {
    private struct Entry {
        let row: SearchRow
        let kind: RoutePoint.Kind
    }

    private static let entries = [
        Entry(
            row: SearchRow(id: "fixture-place-gaziantep", kind: .place, title: "Gaziantep Şehir Merkezi"),
            kind: .place(name: "Gaziantep", subtitle: "Şehir Merkezi", coordinate: coordinate(37.0662, 37.3833))
        ),
        Entry(
            row: SearchRow(id: "fixture-place-karaman", kind: .place, title: "Karaman, Türkiye"),
            kind: .place(name: "Karaman", subtitle: "Türkiye", coordinate: coordinate(37.1811, 33.2150))
        ),
        Entry(
            row: SearchRow(id: "fixture-place-ankara", kind: .place, title: "Ankara, Türkiye"),
            kind: .place(name: "Ankara", subtitle: "Türkiye", coordinate: coordinate(39.9334, 32.8597))
        ),
        Entry(
            row: SearchRow(id: "fixture-history-raw-coffe", kind: .history, title: "Raw Coffe Konyaaltı"),
            kind: .place(name: "Raw Coffe", subtitle: "Konyaaltı", coordinate: coordinate(36.8735, 30.6390))
        ),
        Entry(
            row: SearchRow(id: "fixture-charger-trugo", kind: .charger, title: "Trugo • Antalya Dünyagöz Yaşam"),
            kind: .station(
                station(
                    id: "fixture-st-trugo-dunyagoz", name: "Antalya Dünyagöz Yaşam",
                    network: ChargingNetwork(id: ChargingNetwork.ID("net_trugo"), name: "Trugo"),
                    coordinate: coordinate(36.8530, 30.7590)))
        ),
        Entry(
            row: SearchRow(id: "fixture-charger-en-yakit", kind: .charger, title: "En Yakıt • Bolu Wender Avm"),
            kind: .station(
                station(
                    id: "fixture-st-enyakit-bolu", name: "Bolu Wender Avm",
                    network: ChargingNetwork(id: ChargingNetwork.ID("net_enyakit"), name: "En Yakıt"),
                    coordinate: coordinate(40.7340, 31.6060)))
        ),
    ]

    /// Başlangıç halindeki geçmiş: yer önerisi dışındaki satırlar.
    static func history() -> [SearchRow] {
        entries.map(\.row).filter { $0.kind != .place }
    }

    /// Yazılan metni içeren satırlar; büyük-küçük harf ve aksan duyarsız, yerel süzme.
    static func suggestions(matching query: String) -> [SearchRow] {
        entries.map(\.row).filter { $0.title.localizedStandardContains(query) }
    }

    /// Satırın rota noktası; kimlik tanınmazsa `nil`.
    static func routePoint(for id: SearchRow.ID) -> RoutePoint? {
        entries.first { $0.row.id == id }.map { RoutePoint(kind: $0.kind) }
    }

    private static func coordinate(_ latitude: Double, _ longitude: Double) -> GeoCoordinate {
        GeoCoordinate(latitude: latitude, longitude: longitude)
    }

    private static func station(
        id: String, name: String, network: ChargingNetwork, coordinate: GeoCoordinate
    ) -> Station {
        Station(id: Station.ID(id), name: name, network: network, coordinate: coordinate, availability: .available)
    }
}
#endif
