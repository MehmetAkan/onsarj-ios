#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import StationService

/// Fixture backend'e bağlı gerçek depo ve katalog: istekler `FixtureTransport` ile bellekte yanıtlanır.
@Suite("İstasyon fixture backend'i")
struct FixtureStationBackendTests {
    private static func harness(
        _ scenario: FixtureStationScenario = .default
    ) -> (
        RemoteStationRepository, RemoteChargingNetworkCatalog
    ) {
        let backend = FixtureStationBackend(scenario: scenario) { _ in nil }
        let client = APIClient(
            configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: backend.routes),
            tokens: StaticTokens())
        return (RemoteStationRepository(fixtureClient: client), RemoteChargingNetworkCatalog(fixtureClient: client))
    }

    private static let antalya = GeoBoundingBox(
        southWest: GeoCoordinate(latitude: 36.80, longitude: 30.45),
        northEast: GeoCoordinate(latitude: 37.10, longitude: 30.95))
    private static let region = GeoBoundingBox(
        southWest: GeoCoordinate(latitude: 36.4, longitude: 30.4),
        northEast: GeoCoordinate(latitude: 37.5, longitude: 32.7))

    @Test("Varsayılan senaryo: kutudaki istasyonlar; özet ünitelerden türetilir")
    func defaultMap() async throws {
        let (repository, _) = Self.harness()
        guard case .stations(let stations) = try await repository.stationMap(in: Self.antalya, zoom: 12) else {
            Issue.record("İstasyon bekleniyordu")
            return
        }
        #expect(stations.count > 30)
        #expect(stations.allSatisfy { Self.antalya.contains($0.coordinate) })
        let lara = try #require(stations.first { $0.id == Station.ID("st_001") })
        #expect(lara.network?.name == "Trugo" && lara.availability == .available)
        #expect(Set(stations.map(\.availability)) == [.available, .unavailable, .unknown])
    }

    @Test("Yoğun senaryo: eşik aşılınca kümeler, şehir ölçeğinde istasyonlar")
    func denseClusters() async throws {
        let (repository, _) = Self.harness(.dense)
        guard case .clusters(let clusters) = try await repository.stationMap(in: Self.region, zoom: 7) else {
            Issue.record("Küme bekleniyordu")
            return
        }
        #expect(clusters.reduce(0) { $0 + $1.count } == 2400)
        #expect(clusters.allSatisfy { (8...20).contains($0.expansionZoom) })
        guard case .stations(let stations) = try await repository.stationMap(in: Self.antalya, zoom: 10) else {
            Issue.record("İstasyon bekleniyordu")
            return
        }
        #expect(stations.count == 1000)
    }

    @Test("Yakındakiler: süzgeçler, sıra ve sınır backend gibi uygulanır")
    func nearby() async throws {
        let (repository, _) = Self.harness()
        let origin = GeoCoordinate(latitude: 36.8849, longitude: 30.7046)
        let all = try await repository.nearbyStations(StationQuery(origin: origin, limit: 100))
        #expect(all.first?.station.id == Station.ID("st_002"))
        #expect(zip(all, all.dropFirst()).allSatisfy { ($0.distanceMeters ?? 0) <= ($1.distanceMeters ?? 0) })
        let ultra = try await repository.nearbyStations(StationQuery(origin: origin, minimumSpeed: .ultraFast))
        #expect(!ultra.isEmpty && ultra.allSatisfy { ($0.maxPowerKw ?? 0) >= 150 })
        let units = try await repository.nearbyStations(StationQuery(origin: origin, minimumUnits: 6))
        #expect(units.allSatisfy { $0.unitCount >= 6 })
        let available = try await repository.nearbyStations(StationQuery(origin: origin, onlyAvailable: true))
        #expect(!available.isEmpty && available.allSatisfy { $0.availability == .available })
        let power = try await repository.nearbyStations(StationQuery(origin: origin, limit: 5, sort: .power))
        #expect(power.count == 5)
        #expect(zip(power, power.dropFirst()).allSatisfy { ($0.maxPowerKw ?? 0) >= ($1.maxPowerKw ?? 0) })
        let trugo = ChargingNetwork.ID("4e0c7a10-0000-4000-8000-000000000002")
        let byNetwork = try await repository.nearbyStations(StationQuery(origin: origin, networkIDs: [trugo]))
        #expect(!byNetwork.isEmpty && byNetwork.allSatisfy { $0.station.network?.id == trugo })
    }

    @Test("Detay ve 404")
    func detail() async throws {
        let (repository, _) = Self.harness()
        let detail = try await repository.stationDetail(Station.ID("st_002"))
        #expect(detail.unitCount == detail.connectorGroups.reduce(0) { $0 + $1.total })
        #expect(detail.access == .restricted)
        await #expect(throws: StationRepositoryError.stationNotFound) {
            try await repository.stationDetail(Station.ID("net_zes"))
        }
    }

    @Test("Ağlar: arama Türkçe ve aksan duyarsız, ada göre sıralı; kimlikler istek sırasıyla")
    func networks() async throws {
        let (_, catalog) = Self.harness()
        #expect(try await catalog.networks(matching: "esarj").map(\.name) == ["Eşarj"])
        #expect(try await catalog.networks(matching: "").count == 16)
        let ids = [
            ChargingNetwork.ID("4e0c7a10-0000-4000-8000-000000000002"), ChargingNetwork.ID("yok"),
            ChargingNetwork.ID("4e0c7a10-0000-4000-8000-000000000001"),
        ]
        #expect(try await catalog.networks(withIDs: ids).map(\.name) == ["Trugo", "ZES"])
    }
}
#endif
