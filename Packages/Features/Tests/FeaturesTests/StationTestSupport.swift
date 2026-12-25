import OnsarjDomain

func station(_ id: String, _ latitude: Double, _ longitude: Double) -> Station {
    Station(
        id: Station.ID(id),
        name: id,
        network: ChargingNetwork(id: ChargingNetwork.ID("4e0c7a10-0000-4000-8000-000000000001"), name: "ZES"),
        coordinate: GeoCoordinate(latitude: latitude, longitude: longitude),
        availability: .available
    )
}

/// İstekleri kaydeden depo; kutudaki istasyonları döner, `clustersBelowZoom`'un altında tek bir küme olarak.
/// İstenirse ilk istekte hata verir.
actor RecordingStationRepository: StationRepository {
    struct Failure: Error {}
    struct Request: Equatable {
        let box: GeoBoundingBox
        let zoom: Double
    }

    private let stations: [Station]
    private let clustersBelowZoom: Double
    private var failsNext: Bool
    private(set) var requests: [Request] = []

    init(stations: [Station] = [], clustersBelowZoom: Double = 0, failsFirst: Bool = false) {
        self.stations = stations
        self.clustersBelowZoom = clustersBelowZoom
        failsNext = failsFirst
    }

    func stationMap(in box: GeoBoundingBox, zoom: Double) async throws -> StationMapContent {
        requests.append(Request(box: box, zoom: zoom))
        if failsNext {
            failsNext = false
            throw Failure()
        }
        let inside = stations.filter { box.contains($0.coordinate) }
        guard zoom < clustersBelowZoom, let first = inside.first else { return .stations(inside) }
        return .clusters([StationCluster(count: inside.count, coordinate: first.coordinate, expansionZoom: zoom + 2)])
    }

    func stationDetail(_ id: Station.ID) async throws -> StationDetail {
        throw StationRepositoryError.stationNotFound
    }

    func nearbyStations(_ query: StationQuery) async throws -> [StationListItem] { [] }
}
