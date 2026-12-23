import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import StationService

@Suite("İstasyon detayı")
struct StationDetailTests {
    private static let id = Station.ID("11111111-1111-4111-8111-111111111111")

    private static func evse(_ status: String, _ connectors: String) -> String {
        #"{"id":"e","status":"\#(status)","status_observed_at":null,"connectors":[\#(connectors)]}"#
    }

    private static func connector(_ type: String, _ power: String) -> String {
        #"{"id":"c","connector_type":"\#(type)","current_type":"dc","max_power_kw":\#(power)}"#
    }

    private static func detailJSON(evses: [String], extra: String) -> String {
        let summary = StationHarness.summary(id: id.rawValue)
        return String(summary.dropLast()) + #","country_code":"TR","time_zone":"Europe/Istanbul","#
            + #""evses":[\#(evses.joined(separator: ","))],"source":"ocm","source_updated_at":null,"#
            + #""updated_at":"2026-12-12T06:00:00Z","is_favorite":true,\#(extra)}"#
    }

    private static let fullExtra =
        #""address":"Lara Cd. 1","city":"Antalya","access_type":"public","operator_name":"Örnek Enerji A.Ş.","#
        + #""green_energy":true,"rating":{"average":4.6,"count":23,"distribution":{"4":9,"5":14}},"my_rating":5,"#
        + #""attribution":"Veri: Örnek","last_verified_at":"2026-12-12T07:30:00.250Z""#

    @Test("Üniteler tür ve güce göre gruplanır; boş üniteler sayılır; diğer alanlar eşlenir; token gider")
    func mapping() async throws {
        let json = Self.detailJSON(
            evses: [
                Self.evse("available", Self.connector("ccs2", "180") + "," + Self.connector("chademo", "50")),
                Self.evse("occupied", Self.connector("ccs2", "180")),
                Self.evse("reserved", Self.connector("ccs2", "180")),
                Self.evse("unknown", Self.connector("type2", "22")),
                Self.evse("out_of_service", Self.connector("mennekes", "22")),
            ], extra: Self.fullExtra)
        let harness = try StationHarness { _, _ in StationHarness.ok(json) }
        let detail = try await harness.repository.stationDetail(Self.id)
        #expect(harness.paths == ["/stations/\(Self.id.rawValue)"])
        #expect(harness.lastAuthorized)
        #expect(
            detail.connectorGroups == [
                ConnectorGroup(type: .ccs2, maxPowerKw: 180, total: 3, available: 1),
                ConnectorGroup(type: .chademo, maxPowerKw: 50, total: 1, available: 1),
                ConnectorGroup(type: .type2, maxPowerKw: 22, total: 1, available: nil),
            ])
        #expect(detail.unitCount == 5)
        #expect(detail.availableUnitCount == 1)
        #expect(detail.fullAddress == "Lara Cd. 1, Antalya")
        #expect(detail.access == .public)
        #expect(detail.operatorName == "Örnek Enerji A.Ş.")
        #expect(detail.greenEnergy == true)
        #expect(detail.rating == RatingSummary(average: 4.6, count: 23))
        #expect(detail.myRating == 5)
        #expect(detail.isFavorite)
        #expect(detail.attribution == "Veri: Örnek")
        #expect(detail.lastVerifiedAt == Date(timeIntervalSince1970: 1_797_060_600.25))
        #expect(detail.maxPowerKw == 180)
    }

    @Test("Bütün üniteler bilinmiyorsa grup ve özet gri; eksik alanların satırları gizlenir")
    func allUnknownAndHidden() async throws {
        let json = Self.detailJSON(
            evses: [
                Self.evse("unknown", Self.connector("ccs2", "120")),
                Self.evse("unknown", Self.connector("ccs2", "120")),
            ],
            extra: #""address":"  ","city":null,"access_type":"unknown","operator_name":null,"green_energy":null,"#
                + #""rating":null,"my_rating":9,"attribution":null,"last_verified_at":"dün""#)
        let harness = try StationHarness { _, _ in StationHarness.ok(json) }
        let detail = try await harness.repository.stationDetail(Self.id)
        #expect(detail.connectorGroups == [ConnectorGroup(type: .ccs2, maxPowerKw: 120, total: 2, available: nil)])
        #expect(detail.availableUnitCount == nil && detail.availability == .unknown)
        #expect(detail.fullAddress == nil)
        #expect(detail.access == .unknown)
        #expect(detail.operatorName == nil && detail.greenEnergy == nil && detail.attribution == nil)
        #expect(detail.rating == nil && detail.myRating == nil && detail.lastVerifiedAt == nil)
        #expect(detail.openingHours == nil && detail.tariffs == nil && detail.amenities == nil)
        #expect(detail.lastSuccessfulChargeAt == nil)
    }

    @Test("Erişim: public, restricted, unknown; tanınmayan değer unknown")
    func access() {
        #expect(StationDetailMapper.access(from: "public") == .public)
        #expect(StationDetailMapper.access(from: "restricted") == .restricted)
        #expect(StationDetailMapper.access(from: "unknown") == .unknown)
        #expect(StationDetailMapper.access(from: "members") == .unknown)
        #expect(StationDetailMapper.access(from: nil) == .unknown)
    }

    @Test("404 stationNotFound olur; diğer hatalar olduğu gibi")
    func notFound() async throws {
        let harness = try StationHarness { path, _ in
            path.hasSuffix("missing")
                ? URLProtocolStub.Reply(404, json: #"{"error":{"code":"not_found","message":"x","request_id":"r"}}"#)
                : URLProtocolStub.Reply(503, json: #"{"error":{"code":"unavailable","message":"x","request_id":"r"}}"#)
        }
        await #expect(throws: StationRepositoryError.stationNotFound) {
            try await harness.repository.stationDetail(Station.ID("missing"))
        }
        await #expect(throws: APIError.self) { try await harness.repository.stationDetail(Station.ID("other")) }
    }
}
