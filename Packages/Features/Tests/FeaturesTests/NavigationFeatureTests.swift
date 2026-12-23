import Foundation
import NavigationEngine
import OnsarjCore
import OnsarjDomain
import Testing

@testable import NavigationFeature

/// Navigasyon ekranının hesapları: sürdürülecek durak, alt şerit özeti ve yolculuk eylemlerinin sırası.
@Suite("Navigasyon ekranı")
@MainActor
struct NavigationFeatureTests {
    private static let antalya = GeoCoordinate(latitude: 36.88, longitude: 30.70)
    private static let konya = GeoCoordinate(latitude: 37.87, longitude: 32.48)
    private static let adana = GeoCoordinate(latitude: 37.00, longitude: 35.32)
    private static let gaziantep = GeoCoordinate(latitude: 37.07, longitude: 37.38)

    @Test("Konum hangi bacaktaysa o bacağın durağı sıradakidir")
    func resumePoint() {
        let points = [Self.antalya, Self.konya, Self.adana, Self.gaziantep]
        #expect(ResumePoint.nextStopIndex(points: points, location: Self.antalya) == 0)
        let betweenKonyaAndAdana = GeoCoordinate(latitude: 37.4, longitude: 34)
        let beforeGaziantep = GeoCoordinate(latitude: 37.03, longitude: 36.5)
        #expect(ResumePoint.nextStopIndex(points: points, location: betweenKonyaAndAdana) == 1)
        #expect(ResumePoint.nextStopIndex(points: points, location: beforeGaziantep) == 2)
        #expect(ResumePoint.nextStopIndex(points: [Self.antalya], location: Self.konya) == 0)
    }

    @Test("Varış saatine kalan şarj süreleri eklenir; sıradaki durak ve varıştaki batarya plandan")
    func summary() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        let stops = [
            Self.stop("c1", .charge(Self.station("Konya")), battery: 22, chargeMinutes: 25),
            Self.stop("c2", .charge(Self.station("Adana")), battery: 18, chargeMinutes: 30),
            Self.stop("d", .destination(Self.place("Gaziantep", Self.gaziantep)), battery: 30),
        ]
        let status = NavigationStatus(
            phase: .guiding, nextStopIndex: 1, distanceRemainingMeters: 300_000, drivingTimeRemaining: 3600,
            routePosition: 0.4)
        let summary = NavigationSummary(status: status, stops: stops, now: now)
        #expect(summary.arrival == now.addingTimeInterval(3600 + 30 * 60))
        #expect(summary.remainingTime == TimeInterval(3600 + 30 * 60))
        #expect(summary.routePosition == 0.4)
        #expect(summary.nextStopName == "Adana")
        #expect(summary.nextStopIsCharge)
        #expect(summary.nextStopBatteryPercent == 18)
    }

    @Test("Kalan süre dakikaya yukarı yuvarlanır")
    func remainingTimeRoundsUp() {
        let locale = Locale(identifier: "tr_TR")
        #expect(
            NavigationText.remainingTime(seconds: 61, locale: locale)
                == TravelFormat.duration(minutes: 2, locale: locale))
        #expect(
            NavigationText.remainingTime(seconds: 0, locale: locale)
                == TravelFormat.duration(minutes: 0, locale: locale))
    }

    @Test("Eylemler sırayla gider; bağlantı yokken bekler, gelince gönderilir; geçersiz eylem eklenmez")
    func journeySync() async throws {
        let repository = RecordingJourneys(journey: Self.journey(.created))
        let sync = JourneySync(journey: Self.journey(.created), repository: repository)
        await sync.send(.start, when: { $0 == .created })
        #expect(sync.journey.state == .navigating)
        await repository.setOnline(false)
        await sync.send(.arriveAtCharger, when: { $0 == .navigating })
        #expect(sync.localState == .atCharger)
        #expect(sync.journey.state == .navigating)
        await sync.send(.startCharging, when: { $0 == .navigating })
        await repository.setOnline(true)
        await sync.send(.startCharging, when: { $0 == .atCharger })
        #expect(sync.journey.state == .charging)
        #expect(await repository.performed == [.start, .arriveAtCharger, .startCharging])
    }

    @Test("Konum değiştikçe bildirilir; aynı konum ve bilinmeyen konum bildirilmez; tur bekleyen eylemi gönderir")
    func positionReporter() async throws {
        let repository = RecordingJourneys(journey: Self.journey(.created))
        let sync = JourneySync(journey: Self.journey(.created), repository: repository)
        let reporter = PositionReporter(journeyID: Journey.ID("j1"), repository: repository, sync: sync)
        await repository.setOnline(false)
        await sync.send(.start, when: { $0 == .created })
        await reporter.tick(location: nil)
        #expect(await repository.reported.isEmpty)
        await repository.setOnline(true)
        await reporter.tick(location: Self.antalya)
        await reporter.tick(location: Self.antalya)
        await reporter.tick(location: Self.konya)
        #expect(await repository.reported == [Self.antalya, Self.konya])
        #expect(await repository.performed == [.start])
        #expect(sync.journey.state == .navigating)
    }

    // MARK: - Yardımcılar

    nonisolated static func journey(_ state: JourneyState, version: Int = 1) -> Journey {
        Journey(
            id: Journey.ID("j1"), state: state, activePlanID: RoutePlan.ID("p1"), pendingPlanID: nil,
            version: version, lastCheckpoint: nil, createdAt: .distantPast, updatedAt: .distantPast, endedAt: nil)
    }

    private static func place(_ name: String, _ coordinate: GeoCoordinate) -> RoutePoint {
        RoutePoint(kind: .place(name: name, subtitle: nil, coordinate: coordinate))
    }

    private static func station(_ name: String) -> Station {
        Station(id: Station.ID(name), name: name, network: nil, coordinate: konya, availability: .available)
    }

    private static func stop(
        _ id: String, _ kind: RoutePlanStop.Kind, battery: Int, chargeMinutes: Int? = nil
    ) -> RoutePlanStop {
        RoutePlanStop(
            id: RoutePlanStop.ID(id), kind: kind, coordinate: konya, arrivalTime: nil, departureTime: nil,
            arrivalBatteryPercent: battery, departureBatteryPercent: nil,
            charging: chargeMinutes.map {
                RoutePlanCharging(
                    chargeMinutes: $0, chargerPowerKw: 150, availableCount: nil, totalCount: 4, amenities: [],
                    rating: nil)
            },
            legToNext: nil)
    }
}

/// Eylemleri kaydeden, bağlantısı kesilebilen yolculuk deposu.
actor RecordingJourneys: JourneyRepository {
    private var current: Journey
    private var isOnline = true
    private(set) var performed: [JourneyAction] = []
    private(set) var reported: [GeoCoordinate] = []
    private(set) var reportedBatteries: [BatteryLevel] = []
    /// Cihazda saklanan bekleyen eylemler.
    private(set) var kept: [JourneyAction] = []

    init(journey: Journey, kept: [JourneyAction] = []) {
        current = journey
        self.kept = kept
    }

    func setOnline(_ online: Bool) {
        isOnline = online
    }

    func perform(_ action: JourneyAction, on id: Journey.ID, expectedVersion: Int?) async throws -> Journey {
        guard isOnline else { throw JourneyError.offline }
        guard let next = current.state.applying(action) else { throw JourneyError.invalidTransition }
        performed.append(action)
        current = Journey(
            id: current.id, state: next, activePlanID: current.activePlanID, pendingPlanID: current.pendingPlanID,
            version: current.version + 1, lastCheckpoint: current.lastCheckpoint, createdAt: current.createdAt,
            updatedAt: current.updatedAt, endedAt: nil)
        return current
    }

    func journey(_ id: Journey.ID) async throws -> Journey { current }
    func create(from planID: RoutePlan.ID) async throws -> Journey { current }
    func journeys(activeOnly: Bool) async throws -> [JourneySummary] { [] }
    func applyPlan(_ planID: RoutePlan.ID, to id: Journey.ID) async throws -> Journey {
        guard isOnline else { throw JourneyError.offline }
        current = Journey(
            id: current.id, state: current.state, activePlanID: planID, pendingPlanID: nil,
            version: current.version + 1, lastCheckpoint: nil, createdAt: .distantPast, updatedAt: .distantPast,
            endedAt: nil)
        return current
    }
    func report(_ position: JourneyPosition, for id: Journey.ID) async throws {
        reported.append(position.coordinate)
        if let battery = position.battery { reportedBatteries.append(battery) }
    }
    func sendPendingPosition(for id: Journey.ID) async throws {}
    func lastKnownActiveJourney() async -> Journey? { nil }
    func keepPendingActions(_ actions: [JourneyAction], for id: Journey.ID) async { kept = actions }
    func pendingActions(for id: Journey.ID) async -> [JourneyAction] { kept }
}

/// Canlı akışı olmayan yolculuk (bağlantı yok gibi).
struct SilentLiveUpdates: JourneyLiveUpdating {
    func updates(for id: Journey.ID) -> AsyncStream<JourneyUpdate> {
        AsyncStream { $0.finish() }
    }
}
