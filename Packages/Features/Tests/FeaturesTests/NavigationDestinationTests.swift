import Foundation
import NavigationEngine
import OnsarjDomain
import Testing

@testable import NavigationFeature

/// Navigasyonda "Buraya": aynı yolculukta yolda yeniden plan (`destination`), batarya sorusu, hedef değişiminin
/// tanınması ve plan uygulanamazsa eski navigasyonun sürmesi.
@Suite("Navigasyon: Buraya")
@MainActor
struct NavigationDestinationTests {
    private nonisolated static let antalya = GeoCoordinate(latitude: 36.88, longitude: 30.70)
    private static let gaziantep = GeoCoordinate(latitude: 37.06, longitude: 37.38)
    private nonisolated static let karaman = GeoCoordinate(latitude: 37.18, longitude: 33.22)
    private static let karamanPoint = RoutePoint(kind: .place(name: "Karaman", subtitle: nil, coordinate: karaman))

    @Test("Buraya: aynı yolculuğa konum ve yeni hedefle istek gider; batarya ve ara nokta gönderilmez")
    func goHereProposesPlan() async {
        let replanner = DestinationReplanner()
        let model = Self.model(replanner: replanner)
        model.showPlace(Self.karamanPoint)
        await model.goHere()
        let request = await replanner.requests.last
        #expect(request?.journeyID == Journey.ID("j1"))
        #expect(request?.position == Self.antalya)
        #expect(request?.battery == nil)
        #expect(request?.via.isEmpty == true)
        #expect(request?.destination?.coordinate == Self.karaman)
        #expect(request?.destination?.name == "Karaman")
        #expect(model.proposal?.id == RoutePlan.ID("plan_karaman"))
        #expect(model.proposal.map(model.changesDestination) == true)
        #expect(model.placePreview == nil)
    }

    @Test("Plan alınamazsa kart kapanır, hata bildirimi çıkar, plan değişmez")
    func goHereFailure() async {
        let model = Self.model(replanner: DestinationReplanner(failure: .offline))
        model.showPlace(Self.karamanPoint)
        await model.goHere()
        #expect(model.proposal == nil)
        #expect(model.placePreview == nil)
        #expect(model.toast != nil)
        #expect(model.plan.id == RoutePlan.ID("p1"))
    }

    @Test("Sunucu bataryayı tahmin edemezse kart açık kalır, tahminle sorulur; sürücünün değeriyle yinelenir")
    func batteryRequired() async {
        let replanner = DestinationReplanner(failure: .batteryRequired)
        let model = Self.model(replanner: replanner)
        model.showPlace(Self.karamanPoint)
        await model.goHere()
        #expect(model.placePreview?.batteryPercent == 80)
        #expect(model.placePreview?.isPlanning == false)
        #expect(model.toast == nil)
        model.setPlaceBattery(85)
        #expect(model.placePreview?.batteryPercent == 85)
        model.setPlaceBattery(-10)
        #expect(model.placePreview?.batteryPercent == 0)
        model.setPlaceBattery(85)
        await model.goHere()
        #expect(await replanner.requests.last?.battery?.percent == 85)
        #expect(model.proposal?.id == RoutePlan.ID("plan_karaman"))
    }

    @Test("Aynı hedefe giden plan hedef değiştirmez")
    func sameDestination() {
        let model = Self.model(replanner: DestinationReplanner())
        #expect(!model.changesDestination(Self.plan("p2", to: Self.gaziantep)))
        #expect(model.changesDestination(Self.plan("p3", to: Self.karaman)))
    }

    /// Başarılı uygulama navigasyon oturumunu yeniden başlatır (Mapbox); birim testte yalnızca istek ve hata yolu
    /// denetlenir: uygulama aynı yolculuğa gider, yolculuk açılmaz ve iptal edilmez.
    @Test("Uygula: plan aynı yolculuğa uygulanmak istenir; uygulanamazsa eski plan sürer, hata bildirimi çıkar")
    func applyFails() async {
        let journeys = DestinationJourneys(journey: Self.journey, applyFails: true)
        let model = Self.model(replanner: DestinationReplanner(), journeys: journeys)
        model.proposal = Self.plan("plan_karaman", to: Self.karaman)
        await model.applyProposal()
        #expect(await journeys.attempted == [RoutePlan.ID("plan_karaman")])
        #expect(await journeys.created == 0)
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
        replanner: DestinationReplanner,
        journeys: DestinationJourneys = DestinationJourneys(journey: journey)
    ) -> NavigationScreenModel {
        NavigationScreenModel(
            session: NavigationSession(mode: .simulated), plan: plan("p1", to: gaziantep), journey: journey,
            journeys: journeys, replanner: replanner, liveUpdates: SilentLiveUpdates(), onPlanApplied: { _ in },
            onClose: {})
    }

    /// Antalya (çıkış %80) → hedef.
    nonisolated static func plan(_ id: String, to destination: GeoCoordinate) -> RoutePlan {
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
            basis: nil)
    }
}

/// İstekleri kaydeden yolda yeniden plan. `failure` verilirse batarya gönderilmeyen isteklerde (ya da `batteryRequired`
/// dışındaki hatalarda her istekte) hata verir.
private actor DestinationReplanner: JourneyReplanning {
    private let failure: RoutePlanError?
    private(set) var requests: [JourneyReplanRequest] = []

    init(failure: RoutePlanError? = nil) {
        self.failure = failure
    }

    func pendingPlan(_ id: RoutePlan.ID) async throws -> RoutePlan {
        throw RoutePlanError.unavailable
    }

    func replan(_ request: JourneyReplanRequest) async throws -> RoutePlan {
        requests.append(request)
        if let failure, failure != .batteryRequired || request.battery == nil { throw failure }
        return NavigationDestinationTests.plan(
            "plan_karaman", to: request.destination?.coordinate ?? GeoCoordinate(latitude: 0, longitude: 0))
    }
}

/// Yolculuk kaydı: uygulanmak istenen planları, oluşturma ve eylemleri kaydeder; uygulama hata verebilir.
private actor DestinationJourneys: JourneyRepository {
    private let current: Journey
    private let applyFails: Bool
    private(set) var performed: [JourneyAction] = []
    private(set) var attempted: [RoutePlan.ID] = []
    private(set) var created = 0

    init(journey: Journey, applyFails: Bool = false) {
        current = journey
        self.applyFails = applyFails
    }

    func create(from planID: RoutePlan.ID) async throws -> Journey {
        created += 1
        return current
    }

    func perform(_ action: JourneyAction, on id: Journey.ID, expectedVersion: Int?) async throws -> Journey {
        performed.append(action)
        return current
    }

    func applyPlan(_ planID: RoutePlan.ID, to id: Journey.ID) async throws -> Journey {
        attempted.append(planID)
        if applyFails { throw JourneyError.offline }
        return current
    }

    func journey(_ id: Journey.ID) async throws -> Journey { current }
    func journeys(activeOnly: Bool) async throws -> [JourneySummary] { [] }
    func report(_ position: JourneyPosition, for id: Journey.ID) async throws {}
    func sendPendingPosition(for id: Journey.ID) async throws {}
    func lastKnownActiveJourney() async -> Journey? { nil }
    func keepPendingActions(_ actions: [JourneyAction], for id: Journey.ID) async {}
    func pendingActions(for id: Journey.ID) async -> [JourneyAction] { [] }
}
