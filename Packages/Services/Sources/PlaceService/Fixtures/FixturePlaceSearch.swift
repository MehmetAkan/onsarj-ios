// Geçici veri (K-23 ilkesi): UI testleri internete bağlı kalmasın diye yer araması bu dosyadan gelir
// (`-onsarjPlaceSearch fixture`). Yalnızca Debug derlemesinde var.
#if DEBUG
import Foundation
import OnsarjDomain

/// Sabit birkaç yerle çalışan yer araması. Search Box gibi önerilerde koordinat yoktur; konum `resolve(_:)` ile
/// kimlikten çözülür. Adlar ve koordinatlar ÖRNEKTİR (şehir merkezlerinin yaklaşık konumu).
public struct FixturePlaceSearch: PlaceSearching {
    struct Entry: Sendable {
        let id: String
        let name: String
        let subtitle: String
        let category: String?
        let coordinate: GeoCoordinate
    }

    static let entries = [
        Entry(
            id: "fixture-place-gaziantep", name: "Gaziantep", subtitle: "Türkiye", category: nil,
            coordinate: GeoCoordinate(latitude: 37.0662, longitude: 37.3833)),
        Entry(
            id: "fixture-place-karaman", name: "Karaman", subtitle: "Türkiye", category: nil,
            coordinate: GeoCoordinate(latitude: 37.1811, longitude: 33.2150)),
        Entry(
            id: "fixture-place-ankara", name: "Ankara", subtitle: "Türkiye", category: nil,
            coordinate: GeoCoordinate(latitude: 39.9334, longitude: 32.8597)),
        Entry(
            id: "fixture-place-izmir", name: "İzmir", subtitle: "Türkiye", category: nil,
            coordinate: GeoCoordinate(latitude: 38.4237, longitude: 27.1428)),
        Entry(
            id: "fixture-place-raw-coffe", name: "Raw Coffe", subtitle: "Konyaaltı, Antalya, Türkiye",
            category: "cafe", coordinate: GeoCoordinate(latitude: 36.8735, longitude: 30.6390)),
    ]

    public init() {}

    public func beginSession() async {}

    /// Adı veya alt başlığı sorguyu içeren yerler; büyük-küçük harf ve aksan duyarsız. `near` verilirse uzaklık
    /// kuş uçuşu hesaplanır.
    public func suggestions(for query: String, near: GeoCoordinate?) async throws -> [PlaceSuggestion] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        return Self.entries
            .filter { $0.name.localizedStandardContains(query) || $0.subtitle.localizedStandardContains(query) }
            .map { entry in
                PlaceSuggestion(
                    id: PlaceSuggestion.ID(entry.id), title: entry.name, subtitle: entry.subtitle,
                    category: entry.category,
                    distanceKm: near.map { GeoDistance.kilometers(from: $0, to: entry.coordinate) })
            }
    }

    public func resolve(_ id: PlaceSuggestion.ID) async throws -> RoutePoint {
        guard let entry = Self.entries.first(where: { $0.id == id.rawValue }) else {
            throw PlaceSearchError.notFound
        }
        return RoutePoint(kind: .place(name: entry.name, subtitle: entry.subtitle, coordinate: entry.coordinate))
    }
}
#endif
