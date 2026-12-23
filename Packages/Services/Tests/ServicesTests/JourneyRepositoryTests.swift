#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Storage
import Testing

@testable import TripService

/// Yolculuklar: gerçek istemci (`RemoteJourneyRepository`) bellekteki yolculuk sunucusuna (`FixtureJourneyBackend`)
/// bağlı. Bağlantı `Link` ile kesilir.
@Suite("Yolculuklar")
struct JourneyRepositoryTests {
    /// Fixture'ın bağlantısı; kapalıyken her istek bağlantı hatasıyla düşer.
    actor Link {
        private(set) var isOnline = true

        func set(online: Bool) {
            isOnline = online
        }
    }

    /// Fixture sunucusunun saati; ileri alınabilir.
    final class Clock: @unchecked Sendable {
        private let lock = NSLock()
        private var date: Date

        init(_ date: Date) {
            self.date = date
        }

        var now: Date {
            lock.withLock { date }
        }

        func advance(hours: Double) {
            lock.withLock { date.addTimeInterval(hours * 3600) }
        }
    }

    private static let feasible = "plan_ok"
    private static let infeasible = "plan_bad"
    private static let pending = "plan_next"
    private static let start = Date(timeIntervalSince1970: 1_796_817_600)

    static var startMilliseconds: Double { start.timeIntervalSince1970 * 1000 }

    private let backend: FixtureJourneyBackend
    private let link: Link
    private let clock: Clock
    let database: LocalDatabase
    let client: APIClient
    let repository: RemoteJourneyRepository

    init() throws {
        let clock = Clock(Self.start)
        self.clock = clock
        backend = FixtureJourneyBackend(
            plans: { id in
                switch id {
                case Self.feasible, Self.pending: Self.plan(isFeasible: true)
                case Self.infeasible: Self.plan(isFeasible: false)
                default: nil
                }
            },
            now: { clock.now })
        let link = Link()
        self.link = link
        let routes = backend.routes.map { route in
            FixtureTransport.Route(route.method, route.path) { request in
                await link.isOnline ? await route.respond(request) : .notConnected
            }
        }
        client = APIClient(
            configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: routes),
            tokens: StaticTokens())
        database = try LocalDatabase.inMemory()
        repository = RemoteJourneyRepository(client: client, database: database)
    }

    private static func plan(isFeasible: Bool) -> FixtureJourneyPlan {
        FixtureJourneyPlan(
            isFeasible: isFeasible, originName: "Antalya", destinationName: "Gaziantep", distanceM: 623_000,
            totalDurationS: 33_480, chargeStopCount: 6)
    }

    func created() async throws -> Journey {
        try await repository.create(from: RoutePlan.ID(Self.feasible))
    }

    func setOnline(_ online: Bool) async {
        await link.set(online: online)
    }

    func position(at seconds: TimeInterval, percent: Int = 60) -> JourneyPosition {
        JourneyPosition(
            coordinate: GeoCoordinate(latitude: 36.9, longitude: 30.7), horizontalAccuracyMeters: 8,
            battery: BatteryLevel(percent: percent), recordedAt: Self.start.addingTimeInterval(seconds))
    }

    @Test("Şarj duraklı yolculuk baştan sona; her eylemde sürüm artar, bitince cihazdaki kayıt silinir")
    func lifecycle() async throws {
        let created = try await repository.create(from: RoutePlan.ID(Self.feasible))
        #expect(created.state == .created)
        #expect(try await repository.create(from: RoutePlan.ID(Self.feasible)).id == created.id)
        #expect(await repository.lastKnownActiveJourney()?.id == created.id)
        var journey = created
        let steps: [(JourneyAction, JourneyState)] = [
            (.start, .navigating), (.arriveAtCharger, .atCharger), (.startCharging, .charging),
            (.finishCharging(stationID: Station.ID("st_1")), .navigating), (.complete, .completed),
        ]
        for (action, state) in steps {
            let next = try await repository.perform(action, on: journey.id, expectedVersion: journey.version)
            #expect(next.state == state)
            #expect(next.version == journey.version + 1)
            journey = next
        }
        #expect(journey.endedAt == Self.start)
        #expect(await repository.lastKnownActiveJourney() == nil)
    }

    @Test("Liste en yeni başta; yalnızca bitmemişler istenebilir; özet alanları eşlenir")
    func list() async throws {
        let first = try await repository.create(from: RoutePlan.ID(Self.feasible))
        let second = try await repository.create(from: RoutePlan.ID(Self.pending))
        _ = try await repository.perform(.cancel, on: first.id, expectedVersion: nil)
        #expect(try await repository.journeys(activeOnly: false).map(\.id) == [second.id, first.id])
        let active = try await repository.journeys(activeOnly: true)
        #expect(active.map(\.id) == [second.id])
        #expect(active.first?.destinationName == "Gaziantep")
        #expect(active.first?.distanceKm == 623)
        #expect(active.first?.totalDurationMinutes == 558)
    }

    @Test("Sunucu hataları Domain hatalarına eşlenir")
    func failures() async throws {
        await #expect(throws: JourneyError.notFound) { try await repository.create(from: RoutePlan.ID("yok")) }
        await #expect(throws: JourneyError.planNotFeasible) {
            try await repository.create(from: RoutePlan.ID(Self.infeasible))
        }
        let journey = try await repository.create(from: RoutePlan.ID(Self.feasible))
        await #expect(throws: JourneyError.invalidTransition) {
            try await repository.perform(.startCharging, on: journey.id, expectedVersion: nil)
        }
        await #expect(throws: JourneyError.versionConflict) {
            try await repository.perform(.start, on: journey.id, expectedVersion: journey.version + 5)
        }
        await #expect(throws: JourneyError.notFound) { try await repository.journey(Journey.ID("yok")) }
    }

    @Test("Haber alınmayan yolculuğu sunucu kapatır: yolda 12, şarjda 36 saat; bitmiş sayılır, cihaz kaydı silinir")
    func abandoned() async throws {
        let driving = try await repository.perform(.start, on: try await created().id, expectedVersion: nil)
        clock.advance(hours: 11)
        #expect(try await repository.journey(driving.id).state == .navigating)
        clock.advance(hours: 2)
        #expect(await repository.lastKnownActiveJourney()?.id == driving.id)
        let closed = try await repository.journey(driving.id)
        #expect(closed.state == .cancelled)
        #expect(try await client.send(JourneyRequests.journey(driving.id)).endReason == "abandoned")
        #expect(await repository.lastKnownActiveJourney() == nil)

        var charging = try await repository.create(from: RoutePlan.ID(Self.pending))
        for action in [JourneyAction.start, .arriveAtCharger, .startCharging] {
            charging = try await repository.perform(action, on: charging.id, expectedVersion: nil)
        }
        clock.advance(hours: 35)
        #expect(try await repository.journeys(activeOnly: true).map(\.id) == [charging.id])
        clock.advance(hours: 2)
        #expect(try await repository.journeys(activeOnly: true).isEmpty)
        #expect(try await repository.journey(charging.id).state == .cancelled)
    }

    @Test("Bitişte end_reason durumun adıdır")
    func endReason() async throws {
        let journey = try await created()
        _ = try await repository.perform(.cancel, on: journey.id, expectedVersion: nil)
        #expect(try await client.send(JourneyRequests.journey(journey.id)).endReason == "cancelled")
    }

    @Test("Bekleyen plan uygulanır; bekleyen olmayan plan stalePlan")
    func applyPlan() async throws {
        let journey = try await repository.create(from: RoutePlan.ID(Self.feasible))
        await #expect(throws: JourneyError.stalePlan) {
            try await repository.applyPlan(RoutePlan.ID(Self.pending), to: journey.id)
        }
        await backend.setPendingPlan(Self.pending, for: journey.id.rawValue)
        #expect(try await repository.journey(journey.id).pendingPlanID == RoutePlan.ID(Self.pending))
        let applied = try await repository.applyPlan(RoutePlan.ID(Self.pending), to: journey.id)
        #expect(applied.activePlanID == RoutePlan.ID(Self.pending))
        #expect(applied.pendingPlanID == nil)
    }
}
#endif
