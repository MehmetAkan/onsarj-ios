import DesignSystem
import Foundation
import OnsarjDomain
import Testing

@testable import RoutePlanningFeature
@testable import SavedPlacesFeature

/// Kayıtlı planların sahte kaynağı: yanıtlar sırayla verilir, çağrılar kaydedilir.
actor ScriptedSavedPlans: SavedPlans {
    var listResults: [Result<[SavedPlan], SavedPlanError>]
    var saveResult: Result<Void, SavedPlanError> = .success(())
    var renameResult: Result<Void, SavedPlanError> = .success(())
    var deleteResult: Result<Void, SavedPlanError> = .success(())
    private(set) var deleted: [SavedPlan.ID] = []
    private(set) var savedNames: [String] = []

    init(lists: [Result<[SavedPlan], SavedPlanError>] = []) {
        listResults = lists
    }

    func set(save: Result<Void, SavedPlanError>) {
        saveResult = save
    }

    func set(rename: Result<Void, SavedPlanError>) {
        renameResult = rename
    }

    func set(delete: Result<Void, SavedPlanError>) {
        deleteResult = delete
    }

    func savedPlans() async throws -> [SavedPlan] {
        guard !listResults.isEmpty else { return [] }
        return try listResults.removeFirst().get()
    }

    func save(_ planID: RoutePlan.ID, name: String) async throws -> SavedPlan {
        try saveResult.get()
        savedNames.append(name)
        return SavedPlanSamples.plan(planID.rawValue, name: name)
    }

    func rename(_ id: SavedPlan.ID, to name: String) async throws -> SavedPlan {
        try renameResult.get()
        return SavedPlanSamples.plan(id.rawValue, name: name)
    }

    func delete(_ id: SavedPlan.ID) async throws {
        try deleteResult.get()
        deleted.append(id)
    }
}

enum SavedPlanSamples {
    static func plan(_ id: String, name: String) -> SavedPlan {
        let point = SavedPlan.Point(name: nil, coordinate: GeoCoordinate(latitude: 41, longitude: 29))
        return SavedPlan(
            id: SavedPlan.ID(id), name: name, origin: point, via: [], destination: point, vehicleID: nil,
            startBattery: .initial, distanceKm: 100, totalDurationMinutes: 60, chargeStopCount: 1,
            createdAt: Date(timeIntervalSince1970: 0))
    }
}

@MainActor
@Suite("Kaydedilenler: planlar")
struct SavedPlansModelTests {
    private let first = SavedPlanSamples.plan("a", name: "Bir")
    private let second = SavedPlanSamples.plan("b", name: "İki")

    @Test("İlk yükleme başarısızsa hata; yenileme başarısızsa liste kalır ve bildirim çıkar")
    func loading() async {
        let source = ScriptedSavedPlans(lists: [.failure(.offline), .success([first]), .failure(.offline)])
        let model = SavedPlansModel(source: SavedListSource(source))
        await model.load()
        #expect(model.state == .failed)
        await model.load()
        #expect(model.items == [first])
        await model.load()
        #expect(model.items == [first])
        #expect(model.toast?.kind == .error)
    }

    @Test("Silme iyimser; başarısızsa satır yerine döner, kayıt zaten yoksa silinmiş sayılır")
    func deleting() async {
        let source = ScriptedSavedPlans(lists: [.success([first, second])])
        let model = SavedPlansModel(source: SavedListSource(source))
        await model.load()
        await source.set(delete: .failure(.offline))
        await model.delete(first)
        #expect(model.items == [first, second])
        #expect(model.toast?.kind == .error)
        await source.set(delete: .failure(.notFound))
        await model.delete(first)
        #expect(model.items == [second])
        await source.set(delete: .success(()))
        await model.delete(second)
        #expect(model.items.isEmpty)
        #expect(await source.deleted == [second.id])
    }

    @Test("Yeniden adlandırma satırı günceller; hata metni döner ve satır değişmez")
    func renaming() async {
        let source = ScriptedSavedPlans(lists: [.success([first, second])])
        let model = SavedPlansModel(source: SavedListSource(source))
        await model.load()
        #expect(await model.rename(first, to: "Yeni") == nil)
        #expect(model.items.map(\.name) == ["Yeni", "İki"])
        await source.set(rename: .failure(.unavailable))
        #expect(await model.rename(second, to: "Olmaz") != nil)
        #expect(model.items.map(\.name) == ["Yeni", "İki"])
        await source.set(rename: .failure(.notFound))
        #expect(await model.rename(second, to: "Olmaz") != nil)
        #expect(model.items.map(\.name) == ["Yeni"])
    }

    @Test("Kayıtlı plandan rota taslağı: adsız başlangıç Benim konumum, adsız diğer nokta adlandırılır")
    func draftFromPlan() throws {
        #expect(first.startsAtCurrentLocation)
        let draft = try #require(first.routeDraft)
        #expect(draft.points.count == 2)
        #expect(draft.origin.isCurrentLocation)
        #expect(draft.destination.displayName?.isEmpty == false)
        #expect(draft.destination.coordinate == first.destination.coordinate)
    }
}

@MainActor
@Suite("Plan sonucunda Kaydet")
struct PlanSaveModelTests {
    private let plan = PlanResultPlaceholder.plan

    @Test("Kayıt yer imini doldurur ve yeşil bildirim çıkarır")
    func saves() async {
        let source = ScriptedSavedPlans()
        let model = PlanSaveModel(source: source)
        #expect(await model.save(plan, name: "Yol") == nil)
        #expect(model.isSaved(plan))
        #expect(model.toast?.kind == .success)
        #expect(await source.savedNames == ["Yol"])
    }

    @Test("Sınır dolu ya da süre dolmuşsa hata metni döner, plan kaydedilmiş sayılmaz")
    func failures() async {
        let source = ScriptedSavedPlans()
        await source.set(save: .failure(.listFull))
        let model = PlanSaveModel(source: source)
        #expect(await model.save(plan, name: "Yol") == PlanSaveModel.message(for: .listFull))
        await source.set(save: .failure(.planExpired))
        #expect(await model.save(plan, name: "Yol") == PlanSaveModel.message(for: .planExpired))
        #expect(!model.isSaved(plan))
        #expect(model.toast == nil)
    }
}
