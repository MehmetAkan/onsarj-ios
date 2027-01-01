import Foundation
import MapEngine
import OnsarjDomain
import Testing

@testable import RoutePlanningFeature

@MainActor
@Suite("Durağı düzenle: süzgeçler, değiştirme, kaçınma ve geri alma")
struct StopEditTests {
    /// Kısıtlara göre plan dönen kaynak: şarj durağı değiştirilen istasyondur; özgün istasyondan kaçınılırsa
    /// `other`. `failsAfter` istekten sonrakiler hata verir.
    private actor ConstraintPlanner: RoutePlanning {
        private(set) var requests: [RoutePlanRequest] = []
        private let failsAfter: Int?

        init(failsAfter: Int? = nil) {
            self.failsAfter = failsAfter
        }

        func plan(
            _ request: RoutePlanRequest, onStage: @escaping @Sendable (RoutePlanStage) async -> Void
        ) async throws -> [RoutePlan] {
            requests.append(request)
            if let failsAfter, requests.count > failsAfter { throw RoutePlanError.unreachable }
            let constraints = request.constraints
            let station =
                constraints.replacedStops.first?.replacementStationID
                ?? (constraints.avoidedStationIDs.contains(EditPlans.original.id)
                    ? EditPlans.other.id : EditPlans.original.id)
            return [EditPlans.plan(chargingAt: station)]
        }

        func alternatives(
            for stopIndex: Int, in plan: RoutePlan, request: RoutePlanRequest
        ) async throws -> [StopAlternative] {
            EditPlans.alternatives
        }
    }

    private func loadedModel(_ planner: ConstraintPlanner) async throws -> PlanResultModel {
        let model = PlanResultModel(
            planner: planner, vehicleRepository: PlanTestVehicles(vehicles: [TestVehicles.dolphin()]),
            batteryStore: PlanTestBattery(percent: 64), now: { Date(timeIntervalSince1970: 1_796_817_600) })
        model.request(try EditPlans.input(), currentLocation: EditPlans.origin)
        await settle(model)
        return model
    }

    /// Modellerin süren plan isteklerinin bitmesini bekler.
    private func settle(_ models: PlanResultModel...) async {
        for model in models { await model.waitForPendingRequest() }
    }

    private func chargeStation(_ model: PlanResultModel) -> Station.ID? {
        model.selectedPlan?.stops.first(where: \.isCharge)?.station?.id
    }

    // MARK: - Süzgeçler

    @Test("Süzgeçler birlikte uygulanır, liste süre farkıyla sıralıdır; temizlemek hepsini kaldırır")
    func filters() async {
        let model = StopEditModel(stopIndex: 1, stop: EditPlans.plan(chargingAt: EditPlans.original.id).stops[1]) {
            EditPlans.alternatives
        }
        await model.load()
        #expect(model.visibleAlternatives.map(\.tripDeltaMinutes) == [-6, 2, 4, 9])
        model.toggle(.food)
        #expect(model.visibleAlternatives.map(\.id.rawValue) == ["fast_food", "slow_food"])
        model.toggle(.fast)
        #expect(model.visibleAlternatives.map(\.id.rawValue) == ["fast_food"])
        model.toggle(.sameSide)
        #expect(model.visibleAlternatives.isEmpty && model.message == .filteredEmpty)
        model.clearFilters()
        #expect(model.visibleAlternatives.count == 4 && model.message == nil)
        model.toggle(.restroom)
        model.toggle(.cafe)
        #expect(model.visibleAlternatives.map(\.id.rawValue) == ["cafe_wc"])
    }

    @Test("Alternatifler alınamazsa hata hali; tekrar dene yeniden ister")
    func loadFailure() async {
        var attempts = 0
        let model = StopEditModel(stopIndex: 1, stop: EditPlans.plan(chargingAt: EditPlans.original.id).stops[1]) {
            attempts += 1
            if attempts == 1 { throw RoutePlanError.unavailable }
            return EditPlans.alternatives
        }
        await model.load()
        #expect(model.state == .failed)
        await model.load()
        #expect(model.visibleAlternatives.count == 4)
    }

    // MARK: - Kart şeridi ve harita

    private func editModel() async -> StopEditModel {
        let model = StopEditModel(stopIndex: 1, stop: EditPlans.plan(chargingAt: EditPlans.original.id).stops[1]) {
            EditPlans.alternatives
        }
        await model.load()
        return model
    }

    @Test("İlk kart mevcut duraktır; kartlar süre farkı sırasıyla, harita aynı sırayla numaralanır")
    func cardsAndMarkers() async throws {
        let model = await editModel()
        #expect(model.selectedCard == .current && model.selectedIndex == 0)
        #expect(
            model.cards == [.current]
                + ["fast_food", "cafe_wc", "slow_food", "bare"].map { .alternative(Station.ID($0)) })
        let map = try #require(model.mapStopEdit)
        #expect(map.current.stationID == EditPlans.original.id)
        #expect(map.alternatives.map(\.stationID) == model.visibleAlternatives.map(\.id))
        #expect(map.selectedStationID == EditPlans.original.id)
        #expect(model.mapFocus.coordinate == model.stop.coordinate)
        #expect(model.mapFocus.zoom == MapRoutePreview.Focus.streetZoom)
    }

    @Test("Kart seçimi haritadaki seçimi ve odağı değiştirir; haritada işarete dokunmak kartı seçer")
    func cardMapSelection() async throws {
        let model = await editModel()
        let second = model.visibleAlternatives[1]
        model.select(.alternative(second.id))
        #expect(model.selectedIndex == 2 && model.selectedAlternative == second)
        #expect(model.mapStopEdit?.selectedStationID == second.id)
        #expect(model.mapFocus.coordinate == second.station.coordinate)
        #expect(model.number(of: second) == 2)

        let last = try #require(model.visibleAlternatives.last)
        model.selectStation(last.id)
        #expect(model.selectedCard == .alternative(last.id))
        model.selectStation(EditPlans.original.id)
        #expect(model.selectedCard == .current)
        model.selectStation(Station.ID("yok"))
        #expect(model.selectedCard == .current, "Şeritte olmayan kart seçilmez")
    }

    @Test("Seçili kart süzgeçte kalırsa korunur, süzgeçten çıkarsa ilk kart seçilir; harita işaretleri de süzülür")
    func selectionAfterFilter() async {
        let model = await editModel()
        model.select(.alternative(Station.ID("fast_food")))
        model.toggle(.food)
        #expect(model.selectedCard == .alternative(Station.ID("fast_food")))
        #expect(model.mapStopEdit?.alternatives.map(\.stationID.rawValue) == ["fast_food", "slow_food"])
        model.toggle(.sameSide)
        #expect(model.selectedCard == .current)
        model.toggle(.fast)
        #expect(model.cards == [.current, .message] && model.message == .filteredEmpty)
        #expect(model.mapStopEdit?.alternatives.isEmpty == true)
        model.clearFilters()
        #expect(model.cards.count == 5)
    }

    @Test("Kaydırmak planı değiştirmez: kısıt ve istek yok")
    func scrollingDoesNotEdit() async throws {
        let planner = ConstraintPlanner()
        let plan = try await loadedModel(planner)
        let model = StopEditModel(stopIndex: 1, stop: try #require(plan.selectedPlan?.stops[1])) {
            try await plan.alternatives(forStopAt: 1)
        }
        await model.load()
        for card in model.cards { model.select(card) }
        model.selectStation(EditPlans.alternatives[2].id)
        await settle(plan)
        #expect(plan.constraints == .none && plan.change == nil)
        #expect(await planner.requests.count == 1)
    }

    // MARK: - Düzenleme

    @Test("Değiştirme kısıtı istekle gider; şerit özetler, geri al önceki planı istek atmadan getirir")
    func replaceAndUndo() async throws {
        let planner = ConstraintPlanner()
        let model = try await loadedModel(planner)
        let previous = model.plans
        let alternative = try #require(EditPlans.alternatives.first)
        model.replace(stopAt: 1, with: alternative)
        await settle(model)
        let request = try #require(await planner.requests.last)
        #expect(
            request.constraints.replacedStops == [
                StopReplacement(originalStationID: EditPlans.original.id, replacementStationID: alternative.id)
            ])
        #expect(chargeStation(model) == alternative.id)
        let change = try #require(model.change)
        #expect(change.canUndo && change.deltaMinutes == EditPlans.delta(for: alternative.id))
        #expect(
            change.kind
                == .replaced(
                    from: EditPlans.original, to: alternative.station, arrivalBefore: 19, arrivalAfter: 22))
        model.undo()
        #expect(model.plans == previous && model.constraints == .none && model.change == nil)
        await settle(model)
        #expect(await planner.requests.count == 2)
    }

    @Test("Bu yolculukta kaçınma tercihlere yazılmaz; her zaman kaçınma yazılır ve geri alınca çıkar")
    func avoidAndUndo() async throws {
        let store = SpyPreferencesStore()
        let preferences = RoutePreferencesModel(
            store: store, catalog: FakeNetworkCatalog(), stationRepository: PlanTestStations())
        await preferences.load()
        let planner = ConstraintPlanner()
        let model = try await loadedModel(planner)

        model.avoid(stopAt: 1, permanently: false, preferences: preferences)
        await settle(model)
        #expect(model.constraints.avoidedStationIDs == [EditPlans.original.id])
        #expect(preferences.preferences.avoidedStationIDs.isEmpty)
        #expect(chargeStation(model) == EditPlans.other.id)
        model.undo()

        model.avoid(stopAt: 1, permanently: true, preferences: preferences)
        #expect(preferences.preferences.avoidedStationIDs == [EditPlans.original.id])
        #expect(preferences.station(for: EditPlans.original.id) == EditPlans.original)
        await settle(model)
        #expect(await planner.requests.last?.preferences.avoidedStationIDs == [EditPlans.original.id])
        #expect(model.change?.kind == .avoided(EditPlans.original))
        model.undo()
        #expect(preferences.preferences.avoidedStationIDs.isEmpty)
        #expect(chargeStation(model) == EditPlans.original.id)
    }

    @Test("Düzenlemeyle plan alınamazsa önceki plan ve kısıtlar kalır, şerit geri alınamaz hatayı söyler")
    func editFailure() async throws {
        let model = try await loadedModel(ConstraintPlanner(failsAfter: 1))
        let previous = model.plans
        model.replace(stopAt: 1, with: try #require(EditPlans.alternatives.first))
        await settle(model)
        #expect(model.plans == previous && model.constraints == .none)
        #expect(model.change?.kind == .failed && model.change?.canUndo == false)
    }

    @Test("Taslak değişince kısıtlar sıfırlanır")
    func draftChangeResetsConstraints() async throws {
        let model = try await loadedModel(ConstraintPlanner())
        model.replace(stopAt: 1, with: try #require(EditPlans.alternatives.first))
        await settle(model)
        let other = try #require(
            RouteDraft(
                fromCurrentLocationTo: RoutePoint(
                    kind: .place(
                        name: "Karaman", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.18, longitude: 33.21)))))
        model.request(PlanResultModel.Input(draft: other, preferences: .default), currentLocation: EditPlans.origin)
        #expect(model.constraints == .none && model.change == nil)
    }
}

/// Düzenleme testlerinin planları ve alternatifleri.
private enum EditPlans {
    static let origin = GeoCoordinate(latitude: 36.9, longitude: 30.7)
    static let gaziantep = RoutePoint(
        kind: .place(name: "Gaziantep", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.07, longitude: 37.38)))
    static let draft = RouteDraft(fromCurrentLocationTo: gaziantep)
    static let original = station("original", network: "ZES")
    static let other = station("other", network: "Eşarj")

    static let alternatives = [
        alternative("fast_food", kw: 180, amenities: [.food], side: .oppositeSide, delta: -6),
        alternative("slow_food", kw: 60, amenities: [.food, .parking], side: .sameSide, delta: 4),
        alternative("cafe_wc", kw: 120, amenities: [.cafe, .restroom], side: .sameSide, delta: 2),
        alternative("bare", kw: 150, amenities: [], side: .unknown, delta: 9),
    ]

    static func input() throws -> PlanResultModel.Input {
        PlanResultModel.Input(draft: try #require(draft), preferences: .default)
    }

    /// Plan süresi istasyona göre değişir: alternatifin süre farkı kadar.
    static func delta(for stationID: Station.ID) -> Int {
        alternatives.first { $0.id == stationID }?.tripDeltaMinutes ?? 0
    }

    static func plan(chargingAt stationID: Station.ID) -> RoutePlan {
        let chargeStation = ([original, other] + alternatives.map(\.station)).first { $0.id == stationID } ?? original
        let arrival = stationID == original.id ? 19 : 22
        let stops = [
            RoutePlanStop(
                id: RoutePlanStop.ID("o"), kind: .origin, coordinate: origin, arrivalTime: nil, departureTime: nil,
                arrivalBatteryPercent: nil, departureBatteryPercent: 64, charging: nil, legToNext: nil),
            RoutePlanStop(
                id: RoutePlanStop.ID("c"), kind: .charge(chargeStation), coordinate: chargeStation.coordinate,
                arrivalTime: nil, departureTime: nil, arrivalBatteryPercent: arrival, departureBatteryPercent: 80,
                charging: RoutePlanCharging(
                    chargeMinutes: 20, chargerPowerKw: 180, availableCount: 2, totalCount: 4, amenities: [],
                    rating: nil),
                legToNext: nil),
            RoutePlanStop(
                id: RoutePlanStop.ID("d"), kind: .destination(gaziantep),
                coordinate: GeoCoordinate(latitude: 37.07, longitude: 37.38), arrivalTime: nil, departureTime: nil,
                arrivalBatteryPercent: 12, departureBatteryPercent: nil, charging: nil, legToNext: nil),
        ]
        return RoutePlan(
            id: RoutePlan.ID("p_\(stationID.rawValue)"), label: .recommended,
            totalDurationMinutes: 600 + delta(for: stationID), drivingMinutes: 500, chargingMinutes: 100,
            distanceKm: 900, energyKwh: 150, geometry: [origin, chargeStation.coordinate], deltaMinutes: nil,
            advantage: nil, stops: stops)
    }

    private static func station(_ id: String, network: String) -> Station {
        Station(
            id: Station.ID(id), name: "\(network) \(id)",
            network: ChargingNetwork(id: ChargingNetwork.ID(network), name: network),
            coordinate: GeoCoordinate(latitude: 37, longitude: 32), availability: .available)
    }

    private static func alternative(
        _ id: String, kw: Double, amenities: [Amenity], side: StopAlternative.RoadSide, delta: Int
    ) -> StopAlternative {
        StopAlternative(
            station: station(id, network: "Trugo"), maxPowerKw: kw, availableCount: 2, totalCount: 4,
            amenities: amenities, rating: nil, tripDeltaMinutes: delta, detourMinutes: 2, roadSide: side,
            positionHint: .later, arrivalPercent: 22)
    }
}
