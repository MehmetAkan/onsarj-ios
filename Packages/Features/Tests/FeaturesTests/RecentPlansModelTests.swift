import Foundation
import OnsarjDomain
import Testing

@testable import SavedPlacesFeature

/// Son planların sahte kaynağı: liste ve silme sonucu verilir, silinenler kaydedilir.
actor ScriptedRecentPlans: RecentPlans {
    var listResult: Result<[RecentPlan], SavedPlanError>
    var deleteResult: Result<Void, SavedPlanError> = .success(())
    private(set) var deleted: [RoutePlan.ID] = []

    init(_ list: Result<[RecentPlan], SavedPlanError>) {
        listResult = list
    }

    func set(delete: Result<Void, SavedPlanError>) {
        deleteResult = delete
    }

    func recentPlans() async throws -> [RecentPlan] {
        try listResult.get()
    }

    func delete(_ id: RoutePlan.ID) async throws {
        try deleteResult.get()
        deleted.append(id)
    }
}

@MainActor
@Suite("Kaydedilenler: son planlar")
struct RecentPlansModelTests {
    private static func plan(_ id: String, origin: String?) -> RecentPlan {
        let coordinate = GeoCoordinate(latitude: 41, longitude: 29)
        return RecentPlan(
            id: RoutePlan.ID(id), origin: SavedPlan.Point(name: origin, coordinate: coordinate), via: [],
            destination: SavedPlan.Point(name: "Ankara", coordinate: GeoCoordinate(latitude: 39.9, longitude: 32.8)),
            vehicleID: nil, startBattery: .initial, distanceKm: nil, totalDurationMinutes: nil, chargeStopCount: nil,
            createdAt: Date(timeIntervalSince1970: 0))
    }

    @Test("Bağlantı yokken ilk yükleme hata gösterir; liste cihazda tutulmaz")
    func offlineFirstLoadFails() async {
        let model = RecentPlansModel(source: SavedListSource(ScriptedRecentPlans(.failure(.offline))))
        await model.load()
        #expect(model.state == .failed)
    }

    @Test("Listeden kaldırma iyimser; satır sunucuda yoksa kaldırılmış sayılır, diğer hatada yerine döner")
    func remove() async {
        let first = Self.plan("a", origin: "İzmir")
        let second = Self.plan("b", origin: nil)
        let source = ScriptedRecentPlans(.success([first, second]))
        let model = RecentPlansModel(source: SavedListSource(source))
        await model.load()
        await source.set(delete: .failure(.notFound))
        await model.delete(first)
        #expect(model.items == [second])
        await source.set(delete: .failure(.offline))
        await model.delete(second)
        #expect(model.items == [second])
        #expect(model.toast != nil)
    }

    @Test("Son plandan rota taslağı: adsız başlangıç Benim konumum; adlı başlangıç korunur")
    func draft() throws {
        let fromHere = try #require(Self.plan("a", origin: nil).routeDraft)
        #expect(fromHere.origin.isCurrentLocation)
        #expect(fromHere.destination.displayName == "Ankara")
        let fromIzmir = try #require(Self.plan("b", origin: "İzmir").routeDraft)
        #expect(fromIzmir.origin.displayName == "İzmir")
    }
}
