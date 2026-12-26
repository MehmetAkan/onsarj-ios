import Foundation
import NavigationEngine
import OnsarjDomain
import Testing

@testable import NavigationFeature

/// Navigasyonda menüden seçilen yer ve "Uğra": isteğin girdisi, öneri, hata, vazgeçme, ara nokta sınırı ve önerinin
/// yer aramasını kaldırıp kaldırmadığı. Haritada seçilen ara durak ve "Rotadan çıkar": aynı akışın girdisi ve sonuçları
/// (kartın haritadaki işaretten açılması oturumun yönlendirmesini ister, UI testinde denetlenir).
@Suite("Navigasyon: yer kartı ve Uğra")
@MainActor
struct NavigationPlaceTests {
    private static let antalya = GeoCoordinate(latitude: 36.88, longitude: 30.70)
    private static let home = RoutePoint(
        kind: .place(name: "Ev", subtitle: "Muratpaşa", coordinate: GeoCoordinate(latitude: 36.9, longitude: 30.8)))

    @Test("Uğra: yer sıradaki ara nokta olur, geçilmemiş ara noktalar korunur; sonuç öneri olarak sunulur")
    func addStopProposesPlan() async {
        let replanner = RecordingReplanner()
        let model = Self.model(replanner: replanner)
        model.showPlace(Self.home)
        #expect(model.awaitsDecision)
        await model.addStop()
        let request = await replanner.requests.last
        #expect(request?.via.map(\.name) == ["Ev", "Karaman"])
        #expect(request?.battery == nil)
        #expect(request?.position == Self.antalya)
        #expect(model.proposal?.id == RoutePlan.ID("plan_new"))
        #expect(model.placePreview == nil)
        #expect(model.toast == nil)
    }

    @Test("Uğra: sunucu bataryayı tahmin edemezse kart açık kalır, batarya sorulur ve istek bu değerle yinelenir")
    func addStopAsksBattery() async {
        let replanner = RecordingReplanner(needsBattery: true)
        let model = Self.model(replanner: replanner)
        model.showPlace(Self.home)
        await model.addStop()
        #expect(model.placePreview?.batteryPercent == 80)
        #expect(model.proposal == nil)
        model.setPlaceBattery(75)
        await model.addStop()
        #expect(await replanner.requests.last?.battery?.percent == 75)
        #expect(model.proposal?.id == RoutePlan.ID("plan_new"))
    }

    @Test("Hesap alınamazsa kart kapanır, hata bildirimi çıkar, plan değişmez")
    func addStopFailure() async {
        let model = Self.model(replanner: RecordingReplanner(fails: true))
        model.showPlace(Self.home)
        await model.addStop()
        #expect(model.proposal == nil)
        #expect(model.placePreview == nil)
        #expect(model.toast != nil)
        #expect(model.plan.id == RoutePlan.ID("p1"))
    }

    @Test("Vazgeç süren hesabı bırakır; sonuç öneri olmaz")
    func cancelWhilePlanning() async {
        let model = Self.model(replanner: RecordingReplanner(delay: .milliseconds(200)))
        model.showPlace(Self.home)
        let planning = Task { await model.addStop() }
        try? await Task.sleep(for: .milliseconds(30))
        #expect(model.placePreview?.isPlanning == true)
        model.dismissPlace()
        await planning.value
        #expect(model.proposal == nil)
        #expect(model.placePreview == nil)
        #expect(model.toast == nil)
    }

    @Test("Ara nokta sınırı doluysa Uğra istek göndermez")
    func waypointLimit() async {
        let replanner = RecordingReplanner()
        let waypoints = (1...NavigationScreenModel.maximumWaypoints).map { "Ara \($0)" }
        let model = Self.model(replanner: replanner, waypoints: waypoints)
        model.showPlace(Self.home)
        #expect(model.canAddStop == false)
        await model.addStop()
        #expect(await replanner.requests.isEmpty)
        #expect(model.placePreview != nil)
    }

    /// Başarılı uygulama navigasyon oturumunu yeniden başlatır (Mapbox); birim testte önerinin kaynağı ve uygulanamayan
    /// öneri denetlenir. Başarılı uygulamanın aramayı kaldırması UI'da görülür.
    @Test("Yer kartından gelen öneri işaretlenir; reddedilir ya da uygulanamazsa yer araması kalkmaz")
    func placeProposalKeepsSearchUnlessApplied() async {
        let journeys = RecordingJourneys(journey: Self.journey)
        await journeys.setOnline(false)
        let model = Self.model(replanner: RecordingReplanner(), journeys: journeys)
        model.showPlace(Self.home)
        await model.addStop()
        #expect(model.isPlaceProposal)
        model.dismissProposal()
        #expect(!model.isPlaceProposal)
        model.showPlace(Self.home)
        await model.addStop()
        await model.applyProposal()
        #expect(model.plan.id == RoutePlan.ID("p1"))
        #expect(model.appliedPlacePlans == 0)
        #expect(!model.isPlaceProposal)
    }

    @Test("Sunucunun kendiliğinden önerdiği plan yer kartından sayılmaz")
    func automaticProposalIsNotPlace() {
        let model = Self.model(replanner: RecordingReplanner())
        model.propose(NavigationReplanTests.plan("plan_auto"))
        #expect(model.proposal?.id == RoutePlan.ID("plan_auto"))
        #expect(!model.isPlaceProposal)
    }

    // MARK: - Rotadan çıkar

    @Test("Rotadan çıkar: durak dışındaki geçilmemiş ara noktalar gönderilir; sonuç öneri olarak sunulur")
    func removeStopProposesPlan() async {
        let replanner = RecordingReplanner()
        let model = Self.model(replanner: replanner, waypoints: ["Karaman", "Niğde"])
        model.selectedStop = Self.routeStop(index: 0, name: "Karaman")
        #expect(model.awaitsDecision)
        await model.removeStop()
        let request = await replanner.requests.last
        #expect(request?.via.map(\.name) == ["Niğde"])
        #expect(request?.battery == nil)
        #expect(request?.destination == nil)
        #expect(model.proposal?.id == RoutePlan.ID("plan_new"))
        #expect(!model.isPlaceProposal)
        #expect(model.selectedStop == nil)
        #expect(model.toast == nil)
    }

    @Test("Son ara durak çıkarılınca ara nokta gönderilmez")
    func removeLastStop() async {
        let replanner = RecordingReplanner()
        let model = Self.model(replanner: replanner)
        model.selectedStop = Self.routeStop(index: 0, name: "Karaman")
        await model.removeStop()
        #expect(await replanner.requests.last?.via.isEmpty == true)
        #expect(model.proposal?.id == RoutePlan.ID("plan_new"))
    }

    @Test("Rotadan çıkar: sunucu bataryayı tahmin edemezse kart batarya sorar ve istek bu değerle yinelenir")
    func removeStopAsksBattery() async {
        let replanner = RecordingReplanner(needsBattery: true)
        let model = Self.model(replanner: replanner)
        model.selectedStop = Self.routeStop(index: 0, name: "Karaman")
        await model.removeStop()
        #expect(model.selectedStop?.batteryPercent == 80)
        #expect(model.proposal == nil)
        model.setStopBattery(70)
        await model.removeStop()
        #expect(await replanner.requests.last?.battery?.percent == 70)
        #expect(model.proposal?.id == RoutePlan.ID("plan_new"))
    }

    @Test("Rotadan çıkar: plan alınamazsa kart kapanır, hata bildirimi çıkar, plan değişmez")
    func removeStopFailure() async {
        let model = Self.model(replanner: RecordingReplanner(fails: true))
        model.selectedStop = Self.routeStop(index: 0, name: "Karaman")
        await model.removeStop()
        #expect(model.proposal == nil)
        #expect(model.selectedStop == nil)
        #expect(model.toast != nil)
        #expect(model.plan.id == RoutePlan.ID("p1"))
    }

    @Test("Vazgeç süren hesabı bırakır; yer kartı açılınca durak kartı kapanır")
    func dismissStopWhilePlanning() async {
        let model = Self.model(replanner: RecordingReplanner(delay: .milliseconds(200)))
        model.selectedStop = Self.routeStop(index: 0, name: "Karaman")
        let planning = Task { await model.removeStop() }
        try? await Task.sleep(for: .milliseconds(30))
        #expect(model.selectedStop?.isPlanning == true)
        model.showPlace(Self.home)
        await planning.value
        #expect(model.selectedStop == nil)
        #expect(model.placePreview != nil)
        #expect(model.proposal == nil)
        #expect(model.toast == nil)
    }

    // MARK: - Yardımcılar

    private static func routeStop(index: Int, name: String) -> RouteStopPreview {
        RouteStopPreview(stopIndex: index, number: index + 1, point: place(name), coordinate: antalya)
    }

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
        replanner: RecordingReplanner, waypoints: [String] = ["Karaman"], journeys: RecordingJourneys? = nil
    ) -> NavigationScreenModel {
        NavigationScreenModel(
            session: NavigationSession(mode: .simulated), plan: plan(waypoints: waypoints), journey: journey,
            journeys: journeys ?? RecordingJourneys(journey: journey), replanner: replanner,
            liveUpdates: SilentLiveUpdates(), onPlanApplied: { _ in }, onClose: {})
    }

    /// Antalya (çıkış %80) → ara noktalar → Gaziantep.
    private static func plan(waypoints: [String]) -> RoutePlan {
        let middle = waypoints.enumerated()
            .map {
                stop("w\($0.offset)", .waypoint(place($0.element)), arrival: 60, departure: 60, legKm: 50)
            }
        let origin = stop("o", .origin, arrival: nil, departure: 80, legKm: 100)
        let destination = stop("d", .destination(place("Gaziantep")), arrival: 20, departure: nil, legKm: nil)
        let stops = [origin] + middle + [destination]
        return RoutePlan(
            id: RoutePlan.ID("p1"), label: nil, totalDurationMinutes: 300, drivingMinutes: 300, chargingMinutes: 0,
            distanceKm: 400, energyKwh: 60, geometry: [], deltaMinutes: nil, advantage: nil, stops: stops)
    }

    private static func place(_ name: String) -> RoutePoint {
        RoutePoint(kind: .place(name: name, subtitle: nil, coordinate: antalya))
    }

    private static func stop(
        _ id: String, _ kind: RoutePlanStop.Kind, arrival: Int?, departure: Int?, legKm: Double?
    ) -> RoutePlanStop {
        RoutePlanStop(
            id: RoutePlanStop.ID(id), kind: kind, coordinate: antalya, arrivalTime: nil, departureTime: nil,
            arrivalBatteryPercent: arrival, departureBatteryPercent: departure, charging: nil,
            legToNext: legKm.map { RouteLeg(durationMinutes: Int($0), distanceKm: $0) })
    }
}

/// İstekleri kaydeden planlayıcı: isteğe göre bekler ya da hata verir.
private actor RecordingReplanner: JourneyReplanning {
    private let fails: Bool
    private let needsBattery: Bool
    private let delay: Duration
    private(set) var requests: [JourneyReplanRequest] = []

    init(fails: Bool = false, needsBattery: Bool = false, delay: Duration = .zero) {
        self.fails = fails
        self.needsBattery = needsBattery
        self.delay = delay
    }

    func pendingPlan(_ id: RoutePlan.ID) async throws -> RoutePlan {
        throw RoutePlanError.unavailable
    }

    func replan(_ request: JourneyReplanRequest) async throws -> RoutePlan {
        requests.append(request)
        try await Task.sleep(for: delay)
        if fails { throw RoutePlanError.unavailable }
        if needsBattery, request.battery == nil { throw RoutePlanError.batteryRequired }
        return NavigationReplanTests.plan("plan_new")
    }
}
