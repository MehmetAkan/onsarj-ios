import Foundation
import OnsarjDomain

@testable import SearchFeature

/// Kaydeden sahte kaynaklar: yer araması verilen hatayla başarısız olabilir; istasyon detayı yalnızca bilinen
/// istasyonlar için döner.
actor FakeSearch: PlaceSearching, StationRepository, SearchHistoryStoring {
    static let gaziantep = GeoCoordinate(latitude: 37.0662, longitude: 37.3833)

    var stations: [Station] = []
    var places: [PlaceSuggestion] = []
    var placesError: PlaceSearchError?
    var resolveFails = false
    private(set) var queries: [String] = []
    private(set) var history: [SearchHistoryEntry] = []
    private(set) var sessions = 0
    private(set) var resolved: [PlaceSuggestion.ID] = []
    private(set) var addressLookups: [GeoCoordinate] = []
    private var addressFails = false

    func set(
        stations: [Station] = [],
        places: [PlaceSuggestion] = [],
        placesError: PlaceSearchError? = nil,
        resolveFails: Bool = false,
        history: [SearchHistoryEntry] = []
    ) {
        self.stations = stations
        self.places = places
        self.placesError = placesError
        self.resolveFails = resolveFails
        self.history = history
    }

    func beginSession() { sessions += 1 }

    func suggestions(for query: String, near: GeoCoordinate?) throws -> [PlaceSuggestion] {
        queries.append(query)
        if let placesError { throw placesError }
        return places
    }

    func resolve(_ id: PlaceSuggestion.ID) throws -> RoutePoint {
        resolved.append(id)
        if resolveFails { throw PlaceSearchError.unavailable }
        return RoutePoint(kind: .place(name: "Gaziantep", subtitle: "Türkiye", coordinate: Self.gaziantep))
    }

    func address(at coordinate: GeoCoordinate) throws -> RoutePoint {
        addressLookups.append(coordinate)
        if addressFails { throw PlaceSearchError.notFound }
        return RoutePoint(kind: .place(name: "Yeniköy Mahallesi", subtitle: "Döşemealtı", coordinate: coordinate))
    }

    func failAddress() { addressFails = true }

    func stationMap(in box: GeoBoundingBox, zoom: Double) -> StationMapContent { .stations(stations) }

    func stationDetail(_ id: Station.ID) throws -> StationDetail {
        guard let station = stations.first(where: { $0.id == id }) else {
            throw StationRepositoryError.stationNotFound
        }
        return .minimal(station)
    }

    func nearbyStations(_ query: StationQuery) -> [StationListItem] { [] }

    func entries() -> [SearchHistoryEntry] { history }

    func record(_ entry: SearchHistoryEntry) {
        history.removeAll { $0.target == entry.target }
        history.insert(entry, at: 0)
    }

    func remove(_ target: SearchHistoryEntry.Target) {
        history.removeAll { $0.target == target }
    }

    func removeAll() {
        history.removeAll()
    }
}
