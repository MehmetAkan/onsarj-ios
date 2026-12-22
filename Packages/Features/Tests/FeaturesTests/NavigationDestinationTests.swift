import Foundation
import NavigationEngine
import OnsarjDomain
import Testing

@testable import NavigationFeature

/// Navigasyonda "Buraya": isteğin girdisi, öneri, hedef değişiminin tanınması ve yeni yolculuk alınamazsa eski
/// navigasyonun sürmesi.
@Suite("Navigasyon: Buraya")
@MainActor
struct NavigationDestinationTests {
    private nonisolated static let antalya = GeoCoordinate(latitude: 36.88, longitude: 30.70)
    private static let gaziantep = GeoCoordinate(latitude: 37.06, longitude: 37.38)
    private static let karaman = GeoCoordinate(latitude: 37.18, longitude: 33.22)
    private static let basis = RoutePlanBasis(vehicleID: Vehicle.ID("v1"), preferences: .default)
    private static let karamanPoint = RoutePoint(kind: .place(name: "Karaman", subtitle: nil, coordinate: karaman))

    @Test("Buraya: konum, tahmini batarya ve planın aracıyla yeni hedefe plan istenir; sonuç öneri olur")
    func goHereProposesPlan() async {
        let destinations = RecordingDestinations()
        let model = Self.model(destinations: destinations)
        #expect(model.canChangeDestination)
        model.showPlace(Self.karamanPoint)
        await model.goHere()
        let request = await destinations.requests.last
        #expect(request?.position == Self.antalya)
        #expect(request?.battery.percent == 80)
        #expect(request?.destination == Self.karaman)
        #expect(request?.basis == Self.basis)
        #expect(model.proposal?.id == RoutePlan.ID("plan_karaman"))
        #expect(model.proposal.map(model.changesDestination) == true)
        #expect(model.placePreview == nil)
    }

    @Test("Plan alınamazsa kart kapanır, hata bildirimi çıkar")
    func goHereFailure() async {
        let model = Self.model(destinations: RecordingDestinations(fails: true))
        model.showPlace(Self.karamanPoint)
        await model.goHere()
        #expect(model.proposal == nil)
        #expect(model.placePreview == nil)
        #expect(model.toast != nil)
    }

    @Test("Kaynak yoksa ya da plan garaj aracıyla yapılmadıysa Buraya sunulmaz")
    func unavailable() {
        #expect(!Self.model(destinations: nil).canChangeDestination)
        #expect(!Self.model(destinations: RecordingDestinations(), basis: nil).canChangeDestination)
    }

    @Test("Aynı hedefe giden plan hedef değiştirmez")
    func sameDestination() {
        let model = Self.model(destinations: RecordingDestinations())
        #expect(!model.changesDestination(Self.plan("p2", to: Self.gaziantep)))
        #expect(model.changesDestination(Self.plan("p3", to: Self.karaman)))
    }

    @Test("Yeni yolculuk alınamazsa eski yolculuk iptal edilmez, plan değişmez")
    func journeyCreationFails() async {
        let journeys = DestinationJourneys(journey: Self.journey, createFails: true)
        let model = Self.model(destinations: RecordingDestinations(), journeys: journeys)
        model.proposal = Self.plan("plan_karaman", to: Self.karaman)
        await model.applyProposal()
        #expect(await journeys.performed.isEmpty)
        #expect(model.plan.id == RoutePlan.ID("p1"))
        #expect(model.sync.journey.id == Journey.ID("j1"))
        #expect(model.toast != nil)
    }

    // MARK: - Yardımcılar

    private static let journey: Journey = {
        let checkpoint = JourneyCheckpoint(
            sequence: 1,
            position: JourneyPosition(
                coordinate: antalya, horizontalAccuracyMeters: nil, battery: nil, recordedAt: .distantPast))
        return Journey(
            id: Journey.ID("j1"), state: .navigating, activePlanID: RoutePlan.ID("p1"), pendingPlanID: nil,
            version: 1, lastCheckpoint: checkpoint, createdAt: .distantPast, updatedAt: .distantPast, endedAt: nil)
    }()

    private static func model(
        destinations: RecordingDestinations?,
        basis: RoutePlanBasis? = basis,
        journeys: DestinationJourneys = DestinationJourneys(journey: journey)
    ) -> NavigationScreenModel {
        NavigationScreenModel(
            session: NavigationSession(mode: .simulated), plan: plan("p1", to: gaziantep, basis: basis),
            journey: journey, journeys: journeys, replanner: UnusedReplanner(), destinations: destinations,
            onPlanApplied: { _ in }, onClose: {})
    }

    /// Antalya (çıkış %80) → hedef.
    nonisolated static func plan(_ id: String, to destination: GeoCoordinate, basis: RoutePlanBasis? = nil) -> RoutePlan
    {
        let origin = RoutePlanStop(
            id: RoutePlanStop.ID("o"), kind: .origin, coordinate: antalya, arrivalTime: nil, departureTime: nil,
            arrivalBatteryPercent: nil, departureBatteryPercent: 80, charging: nil,
            legToNext: RouteLeg(durationMinutes: 300, distanceKm: 400))
        let end = RoutePlanStop(
            id: RoutePlanStop.ID("d"),
            kind: .destination(RoutePoint(kind: .place(name: "Hedef", subtitle: nil, coordinate: destination))),
            coordinate: destination, arrivalTime: nil, departureTime: nil, arrivalBatteryPercent: 20,
            departureBatteryPercent: nil, charging: nil, legToNext: nil)
        return RoutePlan(
            id: RoutePlan.ID(id), label: nil, totalDurationMinutes: 300, drivingMinutes: 300, chargingMinutes: 0,
            distanceKm: 400, energyKwh: 60, geometry: [], deltaMinutes: nil, advantage: nil, stops: [origin, end],
            basis: basis)
    }
}

/// İstekleri kaydeden "Buraya" kaynağı.
private actor RecordingDestinations: NavigationDestinationChanging {
    struct Request {
        let position: GeoCoordinate
        let battery: BatteryLevel
        let destination: GeoCoordinate?
        let basis: RoutePlanBasis
    }

    private let fails: Bool
    private(set) var requests: [Request] = []

    init(fails: Bool = false) {
        self.fails = fails
    }

    func plan(
        from position: GeoCoordinate, battery: BatteryLevel, to destination: RoutePoint, basis: RoutePlanBasis
    ) async throws -> RoutePlan {
        requests.append(
            Request(position: position, battery: battery, destination: destination.coordinate, basis: basis))
        if fails { throw RoutePlanError.unavailable }
        return NavigationDestinationTests.plan(
            "plan_karaman", to: destination.coordinate ?? GeoCoordinate(latitude: 0, longitude: 0))
    }
}

/// Yolculuk kaydı: yeni yolculuk istenirse hata verebilir; eylemleri kaydeder.
private actor DestinationJourneys: JourneyRepository {
    private let current: Journey
    private let createFails: Bool
    private(set) var performed: [JourneyAction] = []

    init(journey: Journey, createFails: Bool = false) {
        current = journey
        self.createFails = createFails
    }

    func create(from planID: RoutePlan.ID) async throws -> Journey {
        if createFails { throw JourneyError.offline }
        return current
    }

    func perform(_ action: JourneyAction, on id: Journey.ID, expectedVersion: Int?) async throws -> Journey {
        performed.append(action)
        return current
    }

    func journey(_ id: Journey.ID) async throws -> Journey { current }
    func journeys(activeOnly: Bool) async throws -> [JourneySummary] { [] }
    func applyPlan(_ planID: RoutePlan.ID, to id: Journey.ID) async throws -> Journey { current }
    func report(_ position: JourneyPosition, for id: Journey.ID) async throws {}
    func sendPendingPosition(for id: Journey.ID) async throws {}
    func lastKnownActiveJourney() async -> Journey? { nil }
}

/// Bu testlerde yolda yeniden plan istenmez.
private struct UnusedReplanner: JourneyReplanning {
    func replan(_ request: JourneyReplanRequest) async throws -> RoutePlan {
        throw RoutePlanError.unavailable
    }
}
