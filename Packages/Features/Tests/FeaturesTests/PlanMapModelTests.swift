import Foundation
import MapEngine
import OnsarjDomain
import Testing

@testable import RoutePlanningFeature

@MainActor
@Suite("Haritada plan: kart seçimi ve haritanın odağı")
struct PlanMapModelTests {
    /// Başlangıç, şarj, ara durak, şarj, hedef sırasıyla örnek plan.
    private static let plan = PreviewTimelinePlan.plan

    private static var chargeIndices: [Int] {
        plan.stops.indices.filter { plan.stops[$0].isCharge }
    }

    @Test("Verilen duraktan başlar; şarj durağında haritada vurgulu işaret")
    func startsAtChargeStop() throws {
        let index = try #require(Self.chargeIndices.first)
        let model = PlanMapModel(plan: Self.plan, startingAt: index)
        let stop = Self.plan.stops[index]

        #expect(model.selectedIndex == index)
        #expect(model.selectedChargeIndex == index)
        #expect(model.mapStopFocus.selected?.stationID == stop.station?.id)
        #expect(model.mapStopFocus.selected?.coordinate == stop.coordinate)
        let focus = try #require(model.mapFocus)
        #expect(focus.coordinate == stop.coordinate)
        #expect(focus.zoom == MapRoutePreview.Focus.streetZoom)
    }

    @Test("Varsayılan ve plan dışı sıra ilk duraktan başlar; başlangıçta vurgulu işaret yok")
    func startsAtOrigin() {
        for model in [PlanMapModel(plan: Self.plan), PlanMapModel(plan: Self.plan, startingAt: 99)] {
            #expect(model.selectedIndex == 0)
            #expect(model.selectedChargeIndex == nil)
            #expect(model.mapStopFocus.selected == nil)
            #expect(model.mapFocus?.coordinate == Self.plan.stops[0].coordinate)
        }
    }

    @Test("Kaydırma kartı seçer; planda olmayan durak yok sayılır")
    func selectStop() throws {
        let model = PlanMapModel(plan: Self.plan)
        let last = try #require(Self.plan.stops.last)

        model.select(last.id)
        #expect(model.selectedStopID == last.id)
        #expect(model.selectedChargeIndex == nil)

        model.select(RoutePlanStop.ID("yok"))
        #expect(model.selectedStopID == last.id)
    }

    @Test("Haritada dokunulan şarj durağının kartı seçilir; planda olmayan istasyon yok sayılır")
    func selectStation() throws {
        let model = PlanMapModel(plan: Self.plan)
        let index = try #require(Self.chargeIndices.last)
        let station = try #require(Self.plan.stops[index].station)

        model.selectStation(station.id)
        #expect(model.selectedChargeIndex == index)

        model.selectStation(Station.ID("yok"))
        #expect(model.selectedChargeIndex == index)
    }

}
