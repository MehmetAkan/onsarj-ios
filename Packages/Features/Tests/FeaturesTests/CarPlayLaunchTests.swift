import Foundation
import OnsarjDomain
import Testing

@testable import CarPlayFeature

/// Araçtan başlatma: plan isteği (telefondaki plan sonucuyla aynı girdiler), batarya tazeliği, hata eşlemesi ve
/// açılış akışının adımları.
@Suite("CarPlay: araçtan plan başlatma")
@MainActor
struct CarPlayLaunchTests {
    private nonisolated static let now = Date(timeIntervalSince1970: 1_796_817_600)
    private nonisolated static let here = GeoCoordinate(latitude: 36.8849, longitude: 30.7046)
    private static let konya = RoutePoint(
        kind: .place(name: "Konya", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.87, longitude: 32.48)))

    // MARK: - Planlayıcı

    @Test("Güncel batarya hazır; 6 saatten eski ya da hiç yoksa sorulur, son değer önerilir")
    func batteryFreshness() async {
        #expect(await planner(batteryAge: 60 * 60).battery() == .ready(BatteryLevel(percent: 64)))
        #expect(await planner(batteryAge: 7 * 60 * 60).battery() == .ask(suggested: 64))
        #expect(await planner(batteryAge: nil).battery() == .ask(suggested: nil))
        #expect(await planner(vehicles: []).battery() == .noVehicle)
    }

    @Test("İstek etkin aracı, etkin profili, seçilen bataryayı, konumu, tercihleri ve kayıtlı girdiyi taşır")
    func requestContents() async throws {
        let recorder = LaunchPlanner()
        let preferences = RoutePreferences(chargeStops: .fewest)
        let planner = planner(recorder: recorder, preferences: preferences)
        let draft = try #require(RouteDraft(fromCurrentLocationTo: Self.konya))
        let result = await planner.plan(draft, savedPlanID: SavedPlan.ID("sp_1"), battery: BatteryLevel(percent: 40))
        #expect((try? result.get())?.map(\.id) == [RoutePlan.ID("p1")])
        let request = try #require(await recorder.requests.first)
        #expect(request.vehicleID == Vehicle.ID("veh_1"))
        #expect(request.drivingProfileID == TestVehicles.standard.id)
        #expect(request.startBatteryPercent == 40)
        #expect(request.currentLocation == Self.here)
        #expect(request.preferences == preferences)
        #expect(request.departureTime == Self.now)
        #expect(request.savedPlanID == SavedPlan.ID("sp_1"))
    }

    @Test("Süresi dolan plan bir kez yeniden istenir; hatalar plan sonucunun metinlerine eşlenir")
    func errors() async throws {
        let draft = try #require(RouteDraft(fromCurrentLocationTo: Self.konya))
        let battery = BatteryLevel(percent: 50)
        let expiring = LaunchPlanner(errors: [.expired])
        let retried = await planner(recorder: expiring).plan(draft, savedPlanID: nil, battery: battery)
        #expect((try? retried.get()) != nil)
        #expect(await expiring.requests.count == 2)

        let offlinePlanner = planner(recorder: LaunchPlanner(errors: [.offline]))
        let offline = await offlinePlanner.plan(draft, savedPlanID: nil, battery: battery)
        #expect(offline == .failure(.offline))
        #expect(CarPlayPlanFailure.offline.isRetryable)
        #expect(!CarPlayPlanFailure.noRoute.isRetryable)
        let noVehicle = await planner(vehicles: []).plan(draft, savedPlanID: nil, battery: battery)
        #expect(noVehicle == .failure(.noVehicle))
    }

    @Test("Seçilen batarya etkin aracın son değeri olarak saklanır")
    func rememberBattery() async {
        let store = LaunchBatteryStore(percent: nil, age: nil)
        let planner = planner(store: store)
        await planner.remember(BatteryLevel(percent: 60))
        #expect(await store.saved == [BatteryLevel(percent: 60)])
    }

    // MARK: - Akış

    @Test("Liste açılır; misafir ve konum izni olmayan kullanıcı listeyi değil nedenini görür")
    func openList() async {
        let entries = Self.entries
        let model = CarPlayLaunchModel(sources: sources(entries: entries))
        await model.open()
        #expect(model.phase == .list(entries))

        let guest = CarPlayLaunchModel(sources: sources(blocker: .signInRequired))
        await guest.open()
        #expect(guest.phase == .blocked(.signInRequired))
        let noLocation = CarPlayLaunchModel(sources: sources(blocker: .locationRequired))
        await noLocation.resume()
        #expect(noLocation.phase == .blocked(.locationRequired))
    }

    @Test("Güncel bataryayla seçim doğrudan özete gider; \"Başlat\" planı başlatır ve akışı kapatır")
    func selectAndStart() async {
        let started = StartedPlans()
        let model = CarPlayLaunchModel(sources: sources(started: started))
        await model.open()
        let entry = Self.entries.recent[0]
        await model.select(entry)
        guard case .preview(let shown, let plans) = model.phase else {
            Issue.record("Özet açılmadı: \(model.phase)")
            return
        }
        #expect(shown == entry)
        #expect(plans.map(\.id) == [RoutePlan.ID("p1")])
        await model.start(RoutePlan.ID("p1"))
        #expect(started.ids == [RoutePlan.ID("p1")])
        #expect(model.phase == .closed)
    }

    @Test("Eski bataryada liste açılır; seçilen değer saklanır ve plan onunla istenir")
    func staleBattery() async throws {
        let recorder = LaunchPlanner()
        let store = LaunchBatteryStore(percent: 64, age: 8 * 60 * 60)
        let model = CarPlayLaunchModel(sources: sources(planner: planner(recorder: recorder, store: store)))
        let entry = Self.entries.saved[0]
        await model.select(entry)
        #expect(model.phase == .battery(entry, suggested: 64))
        await model.chooseBattery(80)
        #expect(await store.saved == [BatteryLevel(percent: 80)])
        #expect(await recorder.requests.first?.startBatteryPercent == 80)
        #expect(await recorder.requests.first?.savedPlanID == SavedPlan.ID("sp_1"))
        if case .preview = model.phase {} else { Issue.record("Özet açılmadı: \(model.phase)") }
    }

    @Test("Hata gösterilir; \"Tekrar dene\" aynı planı yeniden ister, başlatılamayan yolculuk hata olur")
    func failures() async {
        let recorder = LaunchPlanner(errors: [.offline])
        let model = CarPlayLaunchModel(
            sources: sources(planner: planner(recorder: recorder), started: StartedPlans(succeeds: false)))
        let entry = Self.entries.recent[0]
        await model.select(entry)
        #expect(model.phase == .failed(entry, .plan(.offline)))
        await model.retry()
        if case .preview = model.phase {} else { Issue.record("Özet açılmadı: \(model.phase)") }
        await model.start(RoutePlan.ID("p1"))
        #expect(model.phase == .failed(entry, .startFailed))
    }

    @Test("Özetten \"Vazgeç\" listeye döner; kapanan akışta gelen plan yok sayılır")
    func cancel() async {
        let model = CarPlayLaunchModel(sources: sources())
        await model.open()
        await model.select(Self.entries.recent[0])
        model.showList()
        #expect(model.phase == .list(Self.entries))
        model.close()
        #expect(model.phase == .closed)
    }

    @Test("Yarım kalan yolculuk tek dokunuşla sürer")
    func resume() async {
        var resumed = 0
        let model = CarPlayLaunchModel(sources: sources(onResume: { resumed += 1 }))
        await model.open()
        await model.resume()
        #expect(resumed == 1)
        #expect(model.phase == .closed)
    }

    @Test("Boş liste ve alınamayan liste ayrı metin taşır")
    func emptyText() {
        let empty = CarPlayLaunchEntries(resume: nil, recent: [], saved: [], isIncomplete: false)
        let failed = CarPlayLaunchEntries(resume: nil, recent: [], saved: [], isIncomplete: true)
        #expect(empty.isEmpty && failed.isEmpty)
        #expect(CarPlayLaunchText.empty(empty).title != CarPlayLaunchText.empty(failed).title)
        #expect(CarPlayLaunchText.batteryOptions(suggested: 64) == [64, 20, 40, 60, 80, 100])
        #expect(CarPlayLaunchText.batteryNote(suggested: nil) == nil)
    }

    // MARK: - Kayıtlı yerler (5b)

    @Test("Liste kısa kalır: Son planlardan 3, Kayıtlı planlardan 5 satır; yerler boş listeyi doldurur")
    func entryLimits() {
        let many = (1...8).map { Self.place("p\($0)") }
        let entries = CarPlayLaunchEntries(
            resume: nil, shortcuts: [], recent: many, saved: many, places: [], isIncomplete: false)
        #expect(entries.recent.count == CarPlayLaunchEntries.recentLimit)
        #expect(entries.saved.count == CarPlayLaunchEntries.savedLimit)
        let onlyPlaces = CarPlayLaunchEntries(
            resume: nil, recent: [], saved: [], places: [Self.place("o")], isIncomplete: false)
        #expect(!onlyPlaces.isEmpty)
    }

    @Test("Ev tek dokunuşla plan ister; konumdan yere, kayıtlı girdi olmadan")
    func shortcutPlans() async throws {
        let recorder = LaunchPlanner()
        let model = CarPlayLaunchModel(sources: sources(planner: planner(recorder: recorder)))
        let home = Self.place("shortcut-home")
        await model.select(home)
        if case .preview = model.phase {} else { Issue.record("Özet açılmadı: \(model.phase)") }
        let request = try #require(await recorder.requests.first)
        #expect(request.savedPlanID == nil)
        #expect(request.currentLocation == Self.here)
    }

    @Test("Kayıtlı yerler ayrı listede açılır, geri açılış listesine döner; araç yoksa mesaj")
    func placesList() async {
        let other = Self.place("place-1")
        let entries = CarPlayLaunchEntries(
            resume: nil, recent: [], saved: [], places: [other], isIncomplete: false)
        let model = CarPlayLaunchModel(sources: sources(entries: entries, planner: planner(vehicles: [])))
        await model.open()
        model.showPlaces()
        #expect(model.phase == .places([other]))
        model.showList()
        #expect(model.phase == .list(entries))
        await model.select(other)
        #expect(model.phase == .failed(other, .plan(.noVehicle)))
        #expect(!CarPlayLaunchFailure.plan(.noVehicle).isRetryable)
    }

    private static func place(_ id: String) -> CarPlayPlanEntry {
        CarPlayPlanEntry(id: id, title: id, detail: nil, draft: draft, savedPlanID: nil)
    }

    // MARK: - Yardımcılar

    private static let draft: RouteDraft = {
        guard let draft = RouteDraft(fromCurrentLocationTo: konya) else { fatalError("Konya geçerli bir hedef") }
        return draft
    }()

    private static var entries: CarPlayLaunchEntries {
        CarPlayLaunchEntries(
            resume: CarPlayResumeEntry(destinationName: "Ankara"),
            recent: [CarPlayPlanEntry(id: "recent-1", title: "Konya", detail: nil, draft: draft, savedPlanID: nil)],
            saved: [
                CarPlayPlanEntry(
                    id: "saved-1", title: "Ev", detail: "Konya", draft: draft, savedPlanID: SavedPlan.ID("sp_1"))
            ],
            isIncomplete: false)
    }

    private func planner(
        recorder: LaunchPlanner = LaunchPlanner(),
        vehicles: [Vehicle] = [TestVehicles.dolphin()],
        store: LaunchBatteryStore? = nil,
        batteryAge: TimeInterval? = 60,
        preferences: RoutePreferences = .default
    ) -> CarPlayRoutePlanner {
        CarPlayRoutePlanner(
            vehicles: PlanTestVehicles(vehicles: vehicles),
            batteryStore: store ?? LaunchBatteryStore(percent: batteryAge.map { _ in 64 }, age: batteryAge),
            preferences: SpyPreferencesStore(initial: preferences), planning: recorder,
            currentLocation: { Self.here }, now: { Self.now })
    }

    private func sources(
        blocker: CarPlayLaunchBlocker? = nil,
        entries: CarPlayLaunchEntries = entries,
        planner: CarPlayRoutePlanner? = nil,
        started: StartedPlans = StartedPlans(),
        onResume: @escaping @MainActor () -> Void = {}
    ) -> CarPlayLaunchSources {
        CarPlayLaunchSources(
            blocker: { blocker }, entries: { entries }, resume: onResume, planner: planner ?? self.planner(),
            start: { plan in started.start(plan) })
    }
}

/// Başlatılan planları kaydeder.
@MainActor
private final class StartedPlans {
    private(set) var ids: [RoutePlan.ID] = []
    private let succeeds: Bool

    init(succeeds: Bool = true) {
        self.succeeds = succeeds
    }

    func start(_ plan: RoutePlan) -> Bool {
        ids.append(plan.id)
        return succeeds
    }
}

/// İstekleri kaydeden plan kaynağı; verilen hatalar sırayla atılır, sonra tek plan döner.
private actor LaunchPlanner: RoutePlanning {
    private(set) var requests: [RoutePlanRequest] = []
    private var errors: [RoutePlanError]

    init(errors: [RoutePlanError] = []) {
        self.errors = errors
    }

    func plan(
        _ request: RoutePlanRequest, onStage: @escaping @Sendable (RoutePlanStage) async -> Void
    ) async throws -> [RoutePlan] {
        requests.append(request)
        if !errors.isEmpty { throw errors.removeFirst() }
        return [Self.plan]
    }

    func alternatives(
        for stopIndex: Int, in plan: RoutePlan, request: RoutePlanRequest
    ) async throws -> [StopAlternative] { [] }

    private static let plan = RoutePlan(
        id: RoutePlan.ID("p1"), label: .recommended, totalDurationMinutes: 180, drivingMinutes: 160,
        chargingMinutes: 20, distanceKm: 300, energyKwh: 50, geometry: [], deltaMinutes: nil, advantage: nil,
        stops: [])
}

/// Kayıt zamanı verilebilen batarya deposu; yazılanları tutar.
private actor LaunchBatteryStore: BatteryLevelStoring {
    private let stored: StoredBatteryLevel?
    private(set) var saved: [BatteryLevel] = []

    init(percent: Int?, age: TimeInterval?) {
        stored = percent.map { percent in
            StoredBatteryLevel(
                level: BatteryLevel(percent: percent),
                recordedAt: Date(timeIntervalSince1970: 1_796_817_600 - (age ?? 0)))
        }
    }

    func storedLevel(for vehicleID: Vehicle.ID) async -> StoredBatteryLevel? { stored }
    func save(_ level: BatteryLevel, for vehicleID: Vehicle.ID, at date: Date) async { saved.append(level) }
}
