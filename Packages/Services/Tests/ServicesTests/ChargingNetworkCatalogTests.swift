import Foundation
import OnsarjDomain
import Testing

@testable import StationService

@Suite("Şarj ağları")
struct ChargingNetworkCatalogTests {
    private static func list(_ ids: [String]) -> String {
        let items = ids.map { #"{"id":"\#($0)","name":"Ağ \#($0)","logo_url":null}"# }
        return #"{"networks":[\#(items.joined(separator: ","))]}"#
    }

    @Test("Arama query ile gider; boş sorgu parametresiz; logo https ise alınır; token gitmez")
    func search() async throws {
        let harness = try StationHarness { _, _ in
            StationHarness.ok(
                #"{"networks":[{"id":"a","name":"Eşarj","logo_url":"https://cdn.example.com/e.png"},"#
                    + #"{"id":"b","name":"ZES","logo_url":"http://"}]}"#)
        }
        let networks = try await harness.catalog.networks(matching: "  eşarj ")
        #expect(harness.paths == ["/charging-networks"])
        #expect(harness.lastQuery == ["query": "eşarj"])
        #expect(!harness.lastAuthorized)
        #expect(networks.map(\.name) == ["Eşarj", "ZES"])
        #expect(networks[0].logoURL?.absoluteString == "https://cdn.example.com/e.png")
        #expect(networks[1].logoURL == nil)
        _ = try await harness.catalog.networks(matching: "")
        #expect(harness.lastQuery.isEmpty)
    }

    @Test("Kimlikten ad: ids virgülle, istek sırası korunur; 100'den çok kimlik bölünür; boş liste istek atmaz")
    func ids() async throws {
        let harness = try StationHarness { _, query in
            StationHarness.ok(Self.list((query["ids"] ?? "").split(separator: ",").map(String.init)))
        }
        #expect(try await harness.catalog.networks(withIDs: []).isEmpty)
        #expect(harness.paths.isEmpty)
        let two = try await harness.catalog.networks(withIDs: [ChargingNetwork.ID("b"), ChargingNetwork.ID("a")])
        #expect(two.map(\.id.rawValue) == ["b", "a"])
        #expect(harness.lastQuery == ["ids": "b,a"])
        let many = (1...130).map { ChargingNetwork.ID("n\($0)") }
        let all = try await harness.catalog.networks(withIDs: many)
        #expect(all.map(\.id) == many)
        #expect(harness.queries.suffix(2).map { $0["ids"]?.split(separator: ",").count } == [100, 30])
    }

    @Test("Adı ya da kimliği olmayan ağ yanıtı geçersiz kılar")
    func invalid() async throws {
        let harness = try StationHarness { _, _ in StationHarness.ok(#"{"networks":[{"id":"x","name":"  "}]}"#) }
        await #expect(throws: (any Error).self) { try await harness.catalog.networks(matching: "x") }
    }
}
