#if DEBUG
import Foundation
import OnsarjDomain

/// Önizleme kaynakları: birkaç sabit yer ve bir istasyonun geçmiş kaydı; ayrıca yer aramasının kullanılamadığı hal.
/// Yalnızca SwiftUI önizlemesinde kullanılır.
enum PreviewSearchSources {
    static var sources: SearchSources {
        SearchSources(
            places: Places(), stations: Stations(), history: History(), savedPlaces: SavedPlacesStub(),
            locationUpdates: { AsyncStream { $0.finish() } })
    }

    /// Yer araması `503` döner: "Arama şu an kullanılamıyor".
    static var unavailableSources: SearchSources {
        SearchSources(
            places: UnavailablePlaces(), stations: Stations(), history: History(), savedPlaces: SavedPlacesStub(),
            locationUpdates: { AsyncStream { $0.finish() } })
    }

    private static let station = Station(
        id: Station.ID("preview-st"), name: "Antalya Dünyagöz Yaşam",
        network: ChargingNetwork(id: ChargingNetwork.ID("preview-trugo"), name: "Trugo"),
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

        func address(at coordinate: GeoCoordinate) async throws -> RoutePoint {
            RoutePoint(
                kind: .place(
                    name: "Yeniköy Mahallesi", subtitle: "Döşemealtı, Antalya, Türkiye", coordinate: coordinate))
        }
    }

    private struct UnavailablePlaces: PlaceSearching {
        func beginSession() async {}

        func suggestions(for query: String, near: GeoCoordinate?) async throws -> [PlaceSuggestion] {
            throw PlaceSearchError.unavailable
        }

        func resolve(_ id: PlaceSuggestion.ID) async throws -> RoutePoint {
            throw PlaceSearchError.unavailable
        }

        func address(at coordinate: GeoCoordinate) async throws -> RoutePoint {
            throw PlaceSearchError.unavailable
        }
    }

    private struct Stations: StationRepository {
        func stationMap(in box: GeoBoundingBox, zoom: Double) async throws -> StationMapContent {
            .stations([station])
        }

        func stationDetail(_ id: Station.ID) async throws -> StationDetail {
            throw StationRepositoryError.stationNotFound
        }

        func nearbyStations(_ query: StationQuery) async throws -> [StationListItem] { [] }
    }

    private struct History: SearchHistoryStoring {
        func entries() async -> [SearchHistoryEntry] {
            [
                SearchHistoryEntry(
                    station: StationDetail(
                        station: station, address: "Lara Yolu", city: "Muratpaşa", access: .public,
                        operatorName: nil, greenEnergy: nil, maxPowerKw: 180, units: [], rating: nil, myRating: nil,
                        isFavorite: false, attribution: nil, lastVerifiedAt: nil))
            ]
        }

        func record(_ entry: SearchHistoryEntry) async {}

        func removeAll() async {}

        func remove(_ target: SearchHistoryEntry.Target) async {}
    }

    /// Önizlemede kayıt yapılmaz.
    private struct SavedPlacesStub: SavedPlaces {
        /// Ev kayıtlı, iş kayıtlı değil: çiplerde "Ev" ve "İş ekle" birlikte görünür.
        func savedPlaces() async throws -> [SavedPlace] {
            [
                SavedPlace(
                    id: SavedPlace.ID("preview-home"), kind: .home, name: "Konyaaltı", address: "Antalya",
                    coordinate: GeoCoordinate(latitude: 36.88, longitude: 30.66), createdAt: .now)
            ]
        }

        func save(
            _ kind: SavedPlace.Kind, name: String, address: String?, coordinate: GeoCoordinate
        ) async throws -> SavedPlace {
            throw SavedPlaceError.unavailable
        }

        func rename(_ id: SavedPlace.ID, to name: String) async throws -> SavedPlace {
            throw SavedPlaceError.notFound
        }

        func delete(_ id: SavedPlace.ID) async throws {}
    }
}
#endif
