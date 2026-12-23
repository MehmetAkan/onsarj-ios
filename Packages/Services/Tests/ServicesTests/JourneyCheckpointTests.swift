#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Storage
import Testing

@testable import TripService

/// Konum bildirimi: sıra numarası, bağlantı yokken saklanan son konum ve uygulama yeniden açılınca etkin yolculuk.
@Suite("Yolculuk konumu")
struct JourneyCheckpointTests {
    private let harness: JourneyRepositoryTests

    init() throws {
        harness = try JourneyRepositoryTests()
    }

    @Test("Bağlantı yokken konum hata vermeden saklanır, bağlantı gelince gönderilir")
    func offlinePosition() async throws {
        let journey = try await harness.created()
        await harness.setOnline(false)
        try await harness.repository.report(harness.position(at: 10), for: journey.id)
        try await harness.repository.report(harness.position(at: 20, percent: 55), for: journey.id)
        await harness.setOnline(true)
        #expect(try await harness.repository.journey(journey.id).lastCheckpoint == nil)
        try await harness.repository.sendPendingPosition(for: journey.id)
        let sent = try #require(try await harness.repository.journey(journey.id).lastCheckpoint)
        #expect(sent.position.battery == BatteryLevel(percent: 55))
        #expect(sent.position.recordedAt == harness.position(at: 20).recordedAt)
        try await harness.repository.sendPendingPosition(for: journey.id)
    }

    @Test("Sıra numarası her bildirimde artar ve en az bildirim anındaki milisaniyedir")
    func sequence() async throws {
        let journey = try await harness.created()
        try await harness.repository.report(harness.position(at: 10), for: journey.id)
        let first = try #require(try await harness.repository.journey(journey.id).lastCheckpoint?.sequence)
        try await harness.repository.report(harness.position(at: 20), for: journey.id)
        let second = try #require(try await harness.repository.journey(journey.id).lastCheckpoint?.sequence)
        #expect(first >= Int64(JourneyRepositoryTests.startMilliseconds))
        #expect(second > first)
    }

    @Test("Etkin yolculuk aynı veritabanıyla açılan yeni depoda da bulunur")
    func survivesRestart() async throws {
        let journey = try await harness.created()
        let reopened = RemoteJourneyRepository(client: harness.client, database: harness.database)
        #expect(await reopened.lastKnownActiveJourney()?.id == journey.id)
    }

    @Test("Bekleyen eylemler sırayla saklanır, yeniden açılışta okunur; boş sıra kaydı siler")
    func pendingActions() async throws {
        let journey = try await harness.created()
        let actions: [JourneyAction] = [.arriveAtCharger, .startCharging, .finishCharging(stationID: Station.ID("s1"))]
        await harness.repository.keepPendingActions(actions, for: journey.id)
        let reopened = RemoteJourneyRepository(client: harness.client, database: harness.database)
        #expect(await reopened.pendingActions(for: journey.id) == actions)
        await reopened.keepPendingActions([], for: journey.id)
        #expect(await harness.repository.pendingActions(for: journey.id).isEmpty)
    }
}
#endif
