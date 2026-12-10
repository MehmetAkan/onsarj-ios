#if DEBUG
import Foundation
import OnsarjDomain

/// Önizleme kaynakları: birkaç sabit yer, bir istasyon ve bir geçmiş kaydı. Yalnızca SwiftUI önizlemesinde
/// kullanılır.
enum PreviewSearchSources {
    static var sources: SearchSources {
        SearchSources(
            places: Places(), stations: Stations(), history: History(),
            locationUpdates: { AsyncStream { $0.finish() } })
    }

    private static let station = Station(
        id: Station.ID("preview-st"), name: "Antalya Dünyagöz Yaşam",
        network: ChargingNetwork(id: ChargingNetwork.ID("net_trugo"), name: "Trugo"),
        coordinate: GeoCoordinate(latitude: 36.8530, longitude: 30.7590), availability: .available)

    private struct Places: PlaceSearching {
        func beginSession() async {}

        func suggestions(for query: String, near: GeoCoordinate?) async throws -> [PlaceSuggestion] {
            [
                PlaceSuggestion(
                    id: PlaceSuggestion.ID("gaziantep"), title: "Gaziantep", subtitle: "Türkiye", category: nil,
                    distanceKm: nil),
                PlaceSuggestion(
                    id: PlaceSuggestion.ID("gazi-cd"), title: "Gazi Caddesi", subtitle: "Muratpaşa, Antalya, Türkiye",
                    category: nil, distanceKm: nil),
            ]
        }

        func resolve(_ id: PlaceSuggestion.ID) async throws -> RoutePoint {
            throw PlaceSearchError.notFound
        }
    }

    private struct Stations: StationRepository {
        func stations(in box: GeoBoundingBox) async throws -> [Station] { [station] }

        func stationDetail(_ id: Station.ID) async throws -> StationDetail {
            throw StationRepositoryError.stationNotFound
        }

        func nearbyStations(_ query: StationQuery) async throws -> [StationListItem] { [] }

        func searchStations(matching query: String, limit: Int) async throws -> [Station] { [station] }
    }

    private struct History: SearchHistoryStoring {
        func entries() async -> [SearchHistoryEntry] {
            [SearchResults.entry(for: station)]
        }

        func record(_ entry: SearchHistoryEntry) async {}

        func remove(_ target: SearchHistoryEntry.Target) async {}
    }
}
#endif
