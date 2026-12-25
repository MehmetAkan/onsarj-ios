import Foundation
import OnsarjDomain
import Testing

@testable import StationDetailFeature

@MainActor
@Suite("StationDetailModel")
struct StationDetailModelTests {
    private let station = Station(
        id: Station.ID("st_001"),
        name: "Kepez Moda & Düğün Salonu",
        network: ChargingNetwork(id: ChargingNetwork.ID("4e0c7a10-0000-4000-8000-000000000002"), name: "Trugo"),
        coordinate: GeoCoordinate(latitude: 36.94, longitude: 30.71),
        availability: .available
    )

    private func detail(address: String = "2571. Sokak 4/2, Kepez", city: String? = "Antalya") -> StationDetail {
        StationDetail(
            station: station, address: address, city: city, access: .public, operatorName: nil, greenEnergy: nil,
            maxPowerKw: 160,
            units: Array(
                repeating: StationUnit(
                    availability: .available, connectors: [StationUnit.Connector(type: .ccs2, maxPowerKw: 160)]),
                count: 4),
            rating: nil, myRating: nil, isFavorite: false, attribution: nil, lastVerifiedAt: nil)
    }

    @Test("Yükleniyor halinde başlık pinden bilinen özetle hemen hazır; yükleme bitince detay gelir")
    func loadingShowsStationImmediately() async {
        let repository = ScriptedStationRepository(results: [.success(detail())])
        let model = StationDetailModel(station: station, sources: .testing(stations: repository))
        #expect(model.state == .loading)
        #expect(model.station.network?.name == "Trugo")
        #expect(model.station.name == "Kepez Moda & Düğün Salonu")

        await model.load()
        #expect(model.state == .loaded(detail()))
    }

    @Test("Yüklenen istasyon son arananlara yazılır; tekrar açılınca tek kayıt kalır, yükleme hatasında yazılmaz")
    func loadRecordsHistory() async {
        let history = InMemorySearchHistory()
        let repository = ScriptedStationRepository(results: [.failure, .success(detail()), .success(detail())])
        let model = StationDetailModel(station: station, sources: .testing(stations: repository, history: history))
        await model.load()
        #expect(await history.stored.isEmpty)
        await model.load()
        await model.load()
        #expect(await history.stored == [SearchHistoryEntry(station: detail())])
    }

    @Test("Hata halinden tekrar denemeyle detay yüklenir")
    func failureThenRetry() async {
        let repository = ScriptedStationRepository(results: [.failure, .success(detail())])
        let model = StationDetailModel(station: station, sources: .testing(stations: repository))
        await model.load()
        #expect(model.state == .failed)
        await model.load()
        #expect(model.state == .loaded(detail()))
        #expect(await repository.requestedIDs == [station.id, station.id])
    }

    @Test("Paylaşım metni: ad, ağ, adres ve şehir, kodlanmış Apple Haritalar bağlantısı")
    func shareText() async {
        let repository = ScriptedStationRepository(results: [.success(detail())])
        let model = StationDetailModel(station: station, sources: .testing(stations: repository))
        let link = "https://maps.apple.com/?ll=36.94,30.71&q=Kepez%20Moda%20%26%20D%C3%BC%C4%9F%C3%BCn%20Salonu"
        #expect(model.shareText == ["Kepez Moda & Düğün Salonu", "Trugo", link].joined(separator: "\n"))

        await model.load()
        let lines = model.shareText.split(separator: "\n").map(String.init)
        #expect(lines == ["Kepez Moda & Düğün Salonu", "Trugo", "2571. Sokak 4/2, Kepez, Antalya", link])
        #expect(StationShareText.mapsURL(for: station)?.query?.contains("&q=") == true)
    }

    @Test("Ağı olmayan istasyonun paylaşım metninde ağ satırı yok")
    func shareTextWithoutNetwork() {
        let plain = Station(
            id: station.id, name: station.name, network: nil, coordinate: station.coordinate,
            availability: .unknown)
        let lines = StationShareText.text(for: plain, address: nil).split(separator: "\n").map(String.init)
        #expect(lines.count == 2)
        #expect(lines.first == "Kepez Moda & Düğün Salonu")
    }
}

/// Sırayla verilen sonuçları dönen depo.
actor ScriptedStationRepository: StationRepository {
    enum Result {
        case success(StationDetail)
        case failure
    }

    private var results: [Result]
    private(set) var requestedIDs: [Station.ID] = []

    init(results: [Result]) {
        self.results = results
    }

    func stationMap(in box: GeoBoundingBox, zoom: Double) async throws -> StationMapContent { .stations([]) }

    func stationDetail(_ id: Station.ID) async throws -> StationDetail {
        requestedIDs.append(id)
        switch results.isEmpty ? .failure : results.removeFirst() {
        case .success(let detail): return detail
        case .failure: throw StationRepositoryError.stationNotFound
        }
    }
    func nearbyStations(_ query: StationQuery) async throws -> [StationListItem] { [] }
}
