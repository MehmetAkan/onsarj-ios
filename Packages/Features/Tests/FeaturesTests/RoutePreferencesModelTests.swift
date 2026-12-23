import OnsarjDomain
import Testing

@testable import RoutePlanningFeature

/// Kayıtları sayan tercih deposu. Okuma ve yazma başarısız kılınabilir; yazma, backend gibi düzeltilmiş hali döndürür
/// (`correction`) ve istenirse bekler (`saveDuration`, iptal edilebilir).
actor SpyPreferencesStore: RoutePreferencesStoring {
    private let initial: RoutePreferences
    private(set) var saved: [RoutePreferences] = []
    /// `save` çağrıları; bekleme sırasında iptal edilenler dahil.
    private(set) var started = 0
    var loadFails = false
    var saveFails = false
    private let correction: @Sendable (RoutePreferences) -> RoutePreferences
    private let saveDuration: Duration

    init(
        initial: RoutePreferences = .default,
        saveDuration: Duration = .zero,
        correction: @escaping @Sendable (RoutePreferences) -> RoutePreferences = { $0 }
    ) {
        self.initial = initial
        self.saveDuration = saveDuration
        self.correction = correction
    }

    func setLoadFails(_ value: Bool) { loadFails = value }
    func setSaveFails(_ value: Bool) { saveFails = value }

    func load() async throws -> RoutePreferences {
        if loadFails { throw RoutePreferencesError.offline }
        return initial
    }

    func save(_ preferences: RoutePreferences) async throws -> RoutePreferences {
        started += 1
        try await Task.sleep(for: saveDuration)
        if saveFails { throw RoutePreferencesError.unavailable }
        saved.append(preferences)
        return correction(preferences)
    }
}

/// Sonucu ayarlanabilen ağ kataloğu.
actor FakeNetworkCatalog: ChargingNetworkCatalog {
    struct Failure: Error {}

    static let zes = ChargingNetwork(id: ChargingNetwork.ID("zes"), name: "ZES")
    static let trugo = ChargingNetwork(id: ChargingNetwork.ID("trugo"), name: "Trugo")

    var fails: Bool
    private(set) var queries: [String] = []

    init(fails: Bool = false) {
        self.fails = fails
    }

    func setFails(_ value: Bool) { fails = value }

    func networks(matching query: String) async throws -> [ChargingNetwork] {
        queries.append(query)
        if fails { throw Failure() }
        return [Self.trugo, Self.zes]
    }

    func networks(withIDs ids: [ChargingNetwork.ID]) async throws -> [ChargingNetwork] {
        if fails { throw Failure() }
        return ids.compactMap { id in [Self.trugo, Self.zes].first { $0.id == id } }
    }
}

@MainActor
@Suite("RoutePreferencesModel")
struct RoutePreferencesModelTests {
    private let store = SpyPreferencesStore()
    private let catalog = FakeNetworkCatalog()

    private func loadedModel(
        _ store: SpyPreferencesStore? = nil, saveDelay: Duration = .milliseconds(20)
    ) async -> RoutePreferencesModel {
        let model = RoutePreferencesModel(
            store: store ?? self.store, catalog: catalog, stationRepository: PlanTestStations(), saveDelay: saveDelay)
        await model.load()
        return model
    }

    @Test("Art arda değişiklikler birleşir: tek kayıt, son hal")
    func changesAreCoalesced() async {
        let model = await loadedModel()

        model.setChargeStops(.fewest)
        model.toggle(.tolls)
        model.prefer(FakeNetworkCatalog.zes)
        model.avoid(FakeNetworkCatalog.trugo)
        model.remove(FakeNetworkCatalog.trugo.id)
        #expect(model.preferences.chargeStops == .fewest)
        await model.waitForPendingSave()

        let saved = await store.saved
        #expect(saved.count == 1)
        #expect(saved.last == model.preferences)
        #expect(await store.started == 1)
    }

    @Test("Süren kayıt yeni değişiklikle iptal edilir; ekrana yalnızca son kaydın sonucu yansır")
    func inFlightSaveIsCancelled() async throws {
        let store = SpyPreferencesStore(saveDuration: .milliseconds(300))
        let model = await loadedModel(store, saveDelay: .zero)

        model.setChargeStops(.fewer)
        while await store.started == 0 { try await Task.sleep(for: .milliseconds(5)) }
        model.setChargeStops(.fewest)
        await model.waitForPendingSave()

        #expect(await store.started == 2)
        #expect(await store.saved == [RoutePreferences(chargeStops: .fewest)])
        #expect(model.preferences.chargeStops == .fewest)
    }

    @Test("Saklanan (düzeltilmiş) hal ekrana yansır")
    func correctedResponseIsApplied() async {
        let store = SpyPreferencesStore { preferences in
            RoutePreferences(chargeStops: preferences.chargeStops, avoid: preferences.avoid)
        }
        let model = await loadedModel(store)

        model.setChargeStops(.fewer)
        model.avoid(FakeNetworkCatalog.zes)
        #expect(model.preferences.avoidedNetworks == [FakeNetworkCatalog.zes.id])
        await model.waitForPendingSave()

        #expect(model.preferences == RoutePreferences(chargeStops: .fewer))
        #expect(model.saveFailure == nil)
    }

    @Test("Saklanamazsa ekran son saklanan hale döner ve şerit görünür")
    func failedSaveReverts() async {
        let store = SpyPreferencesStore(initial: RoutePreferences(chargeStops: .fewer))
        let model = await loadedModel(store)
        await store.setSaveFails(true)

        model.setChargeStops(.fewest)
        model.toggle(.highways)
        await model.waitForPendingSave()

        #expect(model.preferences == RoutePreferences(chargeStops: .fewer))
        let failure = model.saveFailure
        #expect(failure != nil)
        model.dismissSaveFailure()
        #expect(model.saveFailure == nil)

        await store.setSaveFails(false)
        model.toggle(.tolls)
        await model.waitForPendingSave()
        #expect(model.preferences == RoutePreferences(chargeStops: .fewer, avoid: [.tolls]))
        #expect(model.saveFailure == nil)
    }

    @Test("Sonucu değiştirmeyen işlem kaydetmez")
    func noOpDoesNotSave() async {
        let model = await loadedModel()

        model.setChargeStops(.optimal)
        model.remove(FakeNetworkCatalog.zes.id)
        await model.waitForPendingSave()
        #expect(await store.started == 0)
        model.prefer(FakeNetworkCatalog.zes)
        await model.waitForPendingSave()
        model.prefer(FakeNetworkCatalog.zes)
        await model.waitForPendingSave()

        #expect(await store.saved.count == 1)
    }

    @Test("Okunamazsa hata hali; değişiklik yapılmaz; Tekrar dene okur")
    func loadFailureThenRetry() async {
        let store = SpyPreferencesStore(initial: RoutePreferences(chargeStops: .fewest))
        await store.setLoadFails(true)
        let model = await loadedModel(store)

        #expect(model.loadState == .failed)
        #expect(!model.isLoaded)
        model.setChargeStops(.fewer)
        await model.waitForPendingSave()
        #expect(model.preferences == .default)
        #expect(await store.started == 0)

        await store.setLoadFails(false)
        await model.load()
        #expect(model.loadState == .loaded)
        #expect(model.preferences.chargeStops == .fewest)
    }

    @Test("Kayıtlı ağların adları çözülür; çözülemeyen nil kalır")
    func resolvesNames() async {
        let store = SpyPreferencesStore(
            initial: RoutePreferences(
                preferredNetworks: [FakeNetworkCatalog.zes.id],
                avoidedNetworks: [ChargingNetwork.ID("yok")]
            )
        )
        let model = await loadedModel(store)

        #expect(model.name(for: FakeNetworkCatalog.zes.id) == "ZES")
        #expect(model.name(for: ChargingNetwork.ID("yok")) == nil)
        #expect(model.preferences.avoidedNetworks == [ChargingNetwork.ID("yok")])
    }
}

@MainActor
@Suite("NetworkPickerModel")
struct NetworkPickerModelTests {
    private let store = SpyPreferencesStore()

    private func makePicker(
        mode: NetworkPickerMode,
        catalog: FakeNetworkCatalog = FakeNetworkCatalog()
    ) async -> (NetworkPickerModel, RoutePreferencesModel) {
        let preferences = RoutePreferencesModel(store: store, catalog: catalog, stationRepository: PlanTestStations())
        await preferences.load()
        let picker = NetworkPickerModel(mode: mode, preferences: preferences, catalog: catalog, debounce: .zero)
        return (picker, preferences)
    }

    @Test("Diğer listedeki ağ pasif ve dokunmak bir şey yapmaz")
    func otherListIsDisabled() async {
        let (picker, preferences) = await makePicker(mode: .prefer)
        preferences.avoid(FakeNetworkCatalog.zes)

        #expect(picker.status(of: FakeNetworkCatalog.zes) == .inOtherList)
        picker.toggle(FakeNetworkCatalog.zes)
        #expect(preferences.preferences.avoidedNetworks == [FakeNetworkCatalog.zes.id])
        #expect(preferences.preferences.preferredNetworks.isEmpty)
    }

    @Test("Ekle, eklenen ağa tekrar dokunmak geri alır", arguments: [NetworkPickerMode.prefer, .avoid])
    func toggleAddsAndUndoes(mode: NetworkPickerMode) async {
        let (picker, preferences) = await makePicker(mode: mode)

        #expect(picker.status(of: FakeNetworkCatalog.zes) == .available)
        picker.toggle(FakeNetworkCatalog.zes)
        picker.toggle(FakeNetworkCatalog.trugo)
        #expect(picker.status(of: FakeNetworkCatalog.zes) == .added)
        let ids = mode == .prefer ? preferences.preferences.preferredNetworks : preferences.preferences.avoidedNetworks
        #expect(ids == [FakeNetworkCatalog.zes.id, FakeNetworkCatalog.trugo.id])

        picker.toggle(FakeNetworkCatalog.zes)
        #expect(picker.status(of: FakeNetworkCatalog.zes) == .available)
        #expect(preferences.preferences == RoutePreferences.default.adding(FakeNetworkCatalog.trugo.id, mode: mode))
    }

    @Test("Arama hatası hata haline düşer; retry sonrası düzelir")
    func failureThenRetry() async {
        let catalog = FakeNetworkCatalog(fails: true)
        let (picker, _) = await makePicker(mode: .prefer, catalog: catalog)

        await picker.search()
        #expect(picker.phase == .failed)

        await catalog.setFails(false)
        let before = picker.request
        picker.retry()
        #expect(picker.phase == .loading)
        #expect(picker.request != before)
        await picker.search()
        #expect(picker.phase == .loaded([FakeNetworkCatalog.trugo, FakeNetworkCatalog.zes]))
    }

    @Test("Bulunan ağların adları paylaşılan modele eklenir")
    func searchRemembersNames() async {
        let (picker, preferences) = await makePicker(mode: .avoid)
        picker.query = "z"
        await picker.search()
        #expect(preferences.name(for: FakeNetworkCatalog.trugo.id) == "Trugo")
    }
}

extension RoutePreferences {
    fileprivate func adding(_ id: ChargingNetwork.ID, mode: NetworkPickerMode) -> RoutePreferences {
        var copy = self
        switch mode {
        case .prefer: copy.prefer(id)
        case .avoid: copy.avoid(id)
        }
        return copy
    }
}
