// Geçici veri (K-23, K-26): backend hazır olana kadar istasyon araması bu dosyadan gelir; backend bağlanınca
// dosya silinir.
#if DEBUG
import Foundation
import OnsarjDomain
import StationDTO

extension FixtureStationRepository {
    /// Backend gibi (`GET /stations/search`, `Docs/Backend/stations.md`): adı veya ağının adı sorguyu içeren
    /// istasyonlar; büyük-küçük harf ve aksan duyarsız. Adı sorguyla başlayanlar önce, sonra JSON sırası.
    ///
    /// Sonuç gerçek yanıt gibi JSON'a yazılıp `StationListDTO` → `StationMapper` yolundan geçer.
    public func searchStations(matching query: String, limit: Int) async throws -> [Station] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty, limit > 0 else { return [] }
        let matches = try all()
            .filter {
                $0.name.localizedStandardContains(query) || $0.network.name.localizedStandardContains(query)
            }
        let prefixed = matches.filter { Self.starts($0.name, with: query) }
        let ordered = prefixed + matches.filter { !Self.starts($0.name, with: query) }
        let response = StationListDTO(stations: ordered.prefix(limit).compactMap { summary(for: $0.id) })
        let data = try JSONEncoder().encode(response)
        return try StationMapper.stations(
            from: JSONDecoder().decode(StationListDTO.self, from: data), acceptsFileLogoURLs: true)
    }

    private static func starts(_ name: String, with query: String) -> Bool {
        name.range(of: query, options: [.anchored, .caseInsensitive, .diacriticInsensitive]) != nil
    }
}
#endif
