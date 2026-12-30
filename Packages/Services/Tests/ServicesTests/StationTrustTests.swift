#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import StationService

/// API 1.7.0: istasyonda son şarj ve son sorun bildirimleri; şarj sonucunun gönderilmesi (`charge-feedback`).
@Suite("İstasyon güveni: son şarj, son bildirimler, şarj sonucu")
struct StationTrustTests {
    private static let lara = Station.ID("st_001")
    private static let second = Station.ID("st_002")
    private static let journey = Journey.ID("jr_1")

    private let stations: RemoteStationRepository
    private let feedback: RemoteChargeFeedback

    init() {
        let backend = FixtureStationBackend(scenario: .default) { _ in nil }
        let client = APIClient(
            configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: backend.routes),
            tokens: StaticTokens())
        stations = RemoteStationRepository(fixtureClient: client)
        feedback = RemoteChargeFeedback(client: client)
    }

    private static func date(_ text: String) throws -> Date {
        try Date.ISO8601FormatStyle().parse(text)
    }

    @Test("Fixture detayı son şarjları ve son bildirim özetini taşır")
    func fixtureDetail() async throws {
        let lara = try await stations.stationDetail(Self.lara)
        #expect(lara.lastChargedAt == (try Self.date("2026-12-29T14:00:00Z")))
        #expect(lara.lastSuccessfulChargeAt == (try Self.date("2026-12-28T09:00:00Z")))
        #expect(lara.recentReports == nil)

        let reports = try #require(try await stations.stationDetail(Self.second).recentReports)
        #expect(reports.kinds == [.outOfService, .accessProblem])
        #expect(reports.reporterCount == 3)
        #expect(reports.isOpen)
    }

    @Test("Son bildirimler: tanınmayan tür atlanır; tür, tarih ya da sayı yoksa özet gösterilmez")
    func recentReportsMapping() throws {
        let dto = RecentReportsDTO(
            lastReportedAt: "2026-12-29T18:00:00Z", kinds: ["out_of_service", "laser_beam"], count7d: 2,
            resolvedAt: "2026-12-30T08:00:00Z")
        let reports = try #require(StationDetailMapper.recentReports(from: dto))
        #expect(reports.kinds == [.outOfService])
        #expect(reports.resolvedAt == (try Self.date("2026-12-30T08:00:00Z")))
        #expect(!reports.isOpen)

        var unknownOnly = dto
        unknownOnly.kinds = ["laser_beam"]
        #expect(StationDetailMapper.recentReports(from: unknownOnly) == nil)
        var noDate = dto
        noDate.lastReportedAt = "dün"
        #expect(StationDetailMapper.recentReports(from: noDate) == nil)
        var noCount = dto
        noCount.count7d = 0
        #expect(StationDetailMapper.recentReports(from: noCount) == nil)
        #expect(StationDetailMapper.recentReports(from: nil) == nil)
    }

    @Test("Şarj sonucu gövdesi: ok türsüz; problem türüyle ya da türsüz; yorum gönderilmez")
    func feedbackBody() throws {
        let ok =
            try JSONSerialization.jsonObject(
                with: JSONEncoder().encode(ChargeFeedbackDTO(.ok, journey: Self.journey))) as? [String: String]
        #expect(ok == ["journey_id": "jr_1", "outcome": "ok"])
        let problem = ChargeFeedbackDTO(.problem(.accessProblem), journey: Self.journey)
        #expect(problem == ChargeFeedbackDTO(journeyID: "jr_1", outcome: "problem", kind: "access_problem"))
        #expect(ChargeFeedbackDTO(.problem(nil), journey: Self.journey).kind == nil)

        let request = try StationUserRequests.chargeFeedback(.ok, station: Self.lara, journey: Self.journey)
        #expect(request.method == .post)
        #expect(request.pathTemplate == "/stations/{id}/charge-feedback")
        #expect(request.requiresAuthorization)
    }

    @Test("Şarj sonucu fixture'a gider; bilinmeyen istasyon stationNotFound")
    func sendFeedback() async throws {
        try await feedback.send(.ok, station: Self.lara, journey: Self.journey)
        try await feedback.send(.problem(.outOfService), station: Self.second, journey: Self.journey)
        await #expect(throws: StationRepositoryError.stationNotFound) {
            try await feedback.send(.ok, station: Station.ID("st_yok"), journey: Self.journey)
        }
    }
}
#endif
