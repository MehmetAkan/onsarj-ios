import OnsarjDomain
import Testing

@testable import MapEngine

@MainActor
@Suite("StationFeed")
struct StationFeedTests {
    /// Antalya merkezinde bir görünüm.
    private let antalya = box(south: 36.85, west: 30.65, north: 36.95, east: 30.75)
    /// Kümesiz yanıt alınan yakınlaşma.
    private let streetZoom = 12.0

    @Test("Kamera durunca istek beklemeyle atılır; art arda durmalarda yalnızca sonuncusu gider")
    func debouncesAndKeepsLast() async {
        let repository = RecordingStationRepository(stations: [station("a", 36.9, 30.7)])
        let feed = StationFeed(repository: repository, debounce: .milliseconds(50))
        let first = box(south: 36.0, west: 29.0, north: 36.1, east: 29.1)

        feed.cameraDidIdle(first, zoom: streetZoom)
        feed.cameraDidIdle(antalya, zoom: streetZoom)
        #expect(await repository.requests.isEmpty)
        await feed.pendingLoad?.value

        let requests = await repository.requests
        #expect(requests.map(\.box) == [antalya.scaled(by: StationFeed.requestScale)])
        #expect(requests.map(\.zoom) == [streetZoom])
        #expect(feed.stations.map(\.id.rawValue) == ["a"])
        #expect(feed.clusters.isEmpty)
    }

    @Test("Kümesiz alınmış bölgenin içindeki görünüm için yakınlaşma değişse de yeniden istenmez")
    func remembersStationRegions() async {
        let repository = RecordingStationRepository()
        let feed = StationFeed(repository: repository, debounce: .zero)

        feed.cameraDidIdle(antalya, zoom: streetZoom)
        await feed.pendingLoad?.value
        feed.cameraDidIdle(box(south: 36.86, west: 30.66, north: 36.94, east: 30.74), zoom: streetZoom + 2)
        await feed.pendingLoad?.value

        #expect(await repository.requests.count == 1)
        #expect(feed.pendingLoad == nil)
    }

    @Test("Eşikten uzak yakınlaşmada istek atılmaz, eldeki istasyonlar kalır")
    func skipsFarZoom() async {
        let repository = RecordingStationRepository(stations: [station("a", 36.9, 30.7)])
        let feed = StationFeed(repository: repository, debounce: .zero)
        feed.cameraDidIdle(antalya, zoom: streetZoom)
        await feed.pendingLoad?.value

        feed.cameraDidIdle(box(south: 30, west: 20, north: 45, east: 45), zoom: StationFeed.minimumRequestZoom - 0.1)
        await feed.pendingLoad?.value

        #expect(await repository.requests.count == 1)
        #expect(feed.stations.count == 1)
    }

    @Test("Backend kümeleri gösterilir; aynı tam sayı yakınlaşmada bölge hatırlanır, yakınlaşınca yeniden istenir")
    func showsServerClusters() async {
        let repository = RecordingStationRepository(
            stations: [station("a", 36.9, 30.7)], clustersBelowZoom: 9)
        let feed = StationFeed(repository: repository, debounce: .zero)

        feed.cameraDidIdle(antalya, zoom: 7.2)
        await feed.pendingLoad?.value
        #expect(feed.clusters.map(\.count) == [1])
        #expect(feed.stations.isEmpty)
        #expect(feed.station(withID: Station.ID("a")) == nil)

        feed.cameraDidIdle(antalya, zoom: 7.8)
        await feed.pendingLoad?.value
        #expect(await repository.requests.count == 1)

        feed.cameraDidIdle(antalya, zoom: 8.1)
        await feed.pendingLoad?.value
        #expect(await repository.requests.count == 2)

        feed.cameraDidIdle(antalya, zoom: streetZoom)
        await feed.pendingLoad?.value
        #expect(await repository.requests.count == 3)
        #expect(feed.clusters.isEmpty)
        #expect(feed.stations.map(\.id.rawValue) == ["a"])

        feed.cameraDidIdle(box(south: 36.4, west: 30.1, north: 37.4, east: 31.3), zoom: 7.5)
        await feed.pendingLoad?.value
        #expect(await repository.requests.count == 4)
        #expect(feed.stations.isEmpty)
        #expect(feed.station(withID: Station.ID("a"))?.name == "a")
    }

    @Test("İstasyonlar kimliğe göre birleşir, hata kullanıcıya taşınmaz ve bölge yeniden denenir")
    func mergesAndRetriesAfterFailure() async {
        let repository = RecordingStationRepository(stations: [station("a", 36.9, 30.7)], failsFirst: true)
        let feed = StationFeed(repository: repository, debounce: .zero)

        feed.cameraDidIdle(antalya, zoom: streetZoom)
        await feed.pendingLoad?.value
        #expect(feed.stations.isEmpty)

        feed.cameraDidIdle(antalya, zoom: streetZoom)
        await feed.pendingLoad?.value
        feed.cameraDidIdle(box(south: 36.80, west: 30.60, north: 37.00, east: 30.80), zoom: streetZoom)
        await feed.pendingLoad?.value

        #expect(await repository.requests.count == 3)
        #expect(feed.stations.map(\.id.rawValue) == ["a"])
    }
}

private func box(south: Double, west: Double, north: Double, east: Double) -> GeoBoundingBox {
    GeoBoundingBox(
        southWest: GeoCoordinate(latitude: south, longitude: west),
        northEast: GeoCoordinate(latitude: north, longitude: east)
    )
}

private func station(_ id: String, _ latitude: Double, _ longitude: Double) -> Station {
    Station(
        id: Station.ID(id),
        name: id,
        network: ChargingNetwork(id: ChargingNetwork.ID("4e0c7a10-0000-4000-8000-000000000001"), name: "ZES"),
        coordinate: GeoCoordinate(latitude: latitude, longitude: longitude),
        availability: .available
    )
}

/// İstekleri kaydeden depo (FeaturesTests/StationTestSupport ile aynı davranış); kutudaki istasyonları döner,
/// `clustersBelowZoom`'un altında tek bir küme olarak.
/// İstenirse ilk istekte hata verir.
private actor RecordingStationRepository: StationRepository {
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
