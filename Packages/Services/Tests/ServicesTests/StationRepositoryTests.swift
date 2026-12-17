import Foundation
import Networking
import OnsarjDomain
import StationDTO
import Testing

@testable import StationService

@Suite("İstasyonlar: harita, yakındakiler ve istekler")
struct StationRepositoryTests {
    private static let box = GeoBoundingBox(
        southWest: GeoCoordinate(latitude: 36.8, longitude: 30.6),
        northEast: GeoCoordinate(latitude: 37.0, longitude: 30.9))

    @Test(
        "Durum → pin rengi: müsait yeşil; dolu, rezerve, arızalı kırmızı; bilinmeyen ve tanınmayan gri",
        arguments: [
            ("available", StationAvailability.available), ("occupied", .unavailable), ("reserved", .unavailable),
            ("out_of_service", .unavailable), ("unknown", .unknown), ("partial", .unknown), ("charging", .unknown),
        ])
    func statusColor(status: String, expected: StationAvailability) {
        #expect(StationSummaryMapper.availability(from: status) == expected)
        #expect(StationSummaryMapper.availability(from: nil) == .unknown)
    }

    @Test("Harita: kümesiz yanıt istasyonları verir; bbox batı,güney,doğu,kuzey; token gitmez")
    func mapStations() async throws {
        let noNetwork = StationHarness.summary(
            id: "33333333-3333-4333-8333-333333333333", status: "out_of_service",
            network: #""network_id":null,"network_name":null,"network_logo_url":null"#)
        let badLogo = StationHarness.summary(
            id: "44444444-4444-4444-8444-444444444444", status: "reserved",
            network: #""network_id":"n2","network_name":"Trugo","network_logo_url":"ftp://x/y.png""#)
        let harness = try StationHarness { _, _ in
            StationHarness.ok(
                #"{"stations":[\#(StationHarness.summary()),\#(noNetwork),\#(badLogo)],"clusters":[],"#
                    + #""clustered":false,"total":3}"#)
        }
        let content = try await harness.repository.stationMap(in: Self.box, zoom: 12.3456)
        #expect(harness.paths == ["/stations/map"])
        #expect(harness.lastQuery == ["bbox": "30.6,36.8,30.9,37", "zoom": "12.35"])
        #expect(!harness.lastAuthorized)
        guard case .stations(let stations) = content else {
            Issue.record("İstasyon bekleniyordu")
            return
        }
        #expect(stations.map(\.availability) == [.available, .unavailable, .unavailable])
        #expect(stations[0].network?.name == "ZES")
        #expect(stations[0].network?.logoURL?.absoluteString == "https://cdn.example.com/zes.png")
        #expect(stations[1].network == nil)
        #expect(stations[2].network?.name == "Trugo" && stations[2].network?.logoURL == nil)
    }

    @Test("Harita: kümeli yanıt backend kümelerini verir")
    func mapClusters() async throws {
        let harness = try StationHarness { _, _ in
            StationHarness.ok(
                #"{"stations":[],"clusters":[{"count":1820,"longitude":29.0,"latitude":41.0,"#
                    + #""bbox":[28.5,40.6,29.4,41.3],"expansion_zoom":9},"#
                    + #"{"count":12,"longitude":28.9,"latitude":41.1,"bbox":[28.88,41.09,28.92,41.11],"#
                    + #""expansion_zoom":14}],"clustered":true,"total":1832}"#)
        }
        let content = try await harness.repository.stationMap(in: Self.box, zoom: 7)
        #expect(
            content
                == .clusters([
                    StationCluster(
                        count: 1820, coordinate: GeoCoordinate(latitude: 41, longitude: 29), expansionZoom: 9),
                    StationCluster(
                        count: 12, coordinate: GeoCoordinate(latitude: 41.1, longitude: 28.9), expansionZoom: 14),
                ]))
    }

    @Test(
        "Harita: açılma yakınlaşması eksik ya da aralık dışı küme tüm yanıtı geçersiz kılar",
        arguments: ["", #","expansion_zoom":0"#, #","expansion_zoom":21"#])
    func mapClusterExpansionZoomInvalid(_ zoomField: String) async throws {
        let harness = try StationHarness { _, _ in
            StationHarness.ok(
                #"{"stations":[],"clusters":[{"count":5,"longitude":29.0,"latitude":41.0"# + zoomField
                    + #"}],"clustered":true,"total":5}"#)
        }
        await #expect(throws: (any Error).self) { try await harness.repository.stationMap(in: Self.box, zoom: 7) }
    }

    @Test("Harita: geçersiz kayıt tüm yanıtı geçersiz kılar")
    func mapInvalid() async throws {
        let harness = try StationHarness { _, _ in
            StationHarness.ok(
                #"{"stations":[{"id":"x","name":"A","longitude":30,"latitude":95,"status":"available"}],"#
                    + #""clusters":[],"clustered":false,"total":1}"#)
        }
        await #expect(throws: (any Error).self) { try await harness.repository.stationMap(in: Self.box, zoom: 12) }
    }

    @Test("Yakındakiler: varsayılan süzgeçler parametre üretmez")
    func nearbyDefaults() {
        let query = StationQuery(origin: GeoCoordinate(latitude: 36.8969, longitude: 30.7133))
        let items = Dictionary(uniqueKeysWithValues: StationRequests.nearbyItems(query).map { ($0.name, $0.value) })
        #expect(
            items == [
                "longitude": "30.7133", "latitude": "36.8969", "radius_m": "25000", "limit": "50", "sort": "distance",
            ])
    }

    @Test("Yakındakiler: her süzgeç sözleşmedeki parametreye; kümeler sıralı; sınırlar kırpılır")
    func nearbyFilters() {
        let query = StationQuery(
            origin: GeoCoordinate(latitude: 36.9, longitude: 30.7), radiusMeters: 500_000, limit: 500, sort: .power,
            minimumSpeed: .ultraFast, minimumUnits: 4, networkIDs: [ChargingNetwork.ID("b"), ChargingNetwork.ID("a")],
            onlyAvailable: true, connectorTypes: [.type2, .ccs2])
        let items = Dictionary(uniqueKeysWithValues: StationRequests.nearbyItems(query).map { ($0.name, $0.value) })
        #expect(items["radius_m"] == "100000")
        #expect(items["limit"] == "100")
        #expect(items["sort"] == "power")
        #expect(items["min_power_kw"] == "150")
        #expect(items["min_evse_count"] == "4")
        #expect(items["network_ids"] == "a,b")
        #expect(items["available_only"] == "true")
        #expect(items["connector_types"] == "ccs2,type2")
        let fast = StationQuery(origin: query.origin, minimumSpeed: .fast)
        #expect(StationRequests.nearbyItems(fast).contains(URLQueryItem(name: "min_power_kw", value: "50")))
        let normal = StationQuery(origin: query.origin, minimumSpeed: .normal)
        #expect(!StationRequests.nearbyItems(normal).contains { $0.name == "min_power_kw" })
    }

    @Test("Yakındakiler: güç, ünite sayısı, mesafe ve durum eşlenir; güç bilinmiyorsa nil")
    func nearbyMapping() async throws {
        let unknownPower =
            StationHarness.summary(
                id: "55555555-5555-4555-8555-555555555555", status: "unknown", extra: #","distance_m":1250"#
            )
            .replacingOccurrences(of: #""max_power_kw":180"#, with: #""max_power_kw":null"#)
        let harness = try StationHarness { _, _ in
            StationHarness.ok(
                #"{"stations":[\#(StationHarness.summary(extra: #","distance_m":320.5"#)),\#(unknownPower)]}"#)
        }
        let items = try await harness.repository.nearbyStations(
            StationQuery(origin: GeoCoordinate(latitude: 36.9, longitude: 30.7)))
        #expect(harness.paths == ["/stations/nearby"])
        #expect(!harness.lastAuthorized)
        #expect(items.map(\.maxPowerKw) == [180, nil])
        #expect(items.map(\.unitCount) == [4, 4])
        #expect(items.map(\.distanceMeters) == [320.5, 1250])
        #expect(items.map(\.availability) == [.available, .unknown])
        #expect(items.allSatisfy { $0.amenities == nil && $0.photoURL == nil })
    }
}
