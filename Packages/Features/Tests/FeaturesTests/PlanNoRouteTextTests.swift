import Foundation
import OnsarjDomain
import Testing

@testable import RoutePlanningFeature

/// "Plan bulunamadı" mesajı: neden ve sorunlu nokta biliniyorsa söylenir, bilinmiyorsa genel mesaj kalır.
/// Metinler dile göre değiştiği için karşılaştırmalar aynı yardımcıların çıktısıyla yapılır.
@Suite("Plan: karayolu yok mesajı")
struct PlanNoRouteTextTests {
    private let locale = Locale(identifier: "tr_TR")

    @Test("Nokta adları: 0 başlangıç, son hedef, aradakiler sırasıyla; taslak dışı ya da bilinmeyen sıra ayrı")
    func pointNames() {
        let origin = PlanNoRouteText.pointName(0, pointCount: 4, locale: locale)
        let destination = PlanNoRouteText.pointName(3, pointCount: 4, locale: locale)
        let second = PlanNoRouteText.pointName(2, pointCount: 4, locale: locale)
        let unknown = PlanNoRouteText.pointName(nil, pointCount: 4, locale: locale)
        #expect(Set([origin, destination, second, unknown]).count == 4)
        #expect(second.contains("2"))
        #expect(PlanNoRouteText.pointName(7, pointCount: 4, locale: locale) == unknown)
    }

    @Test("Neden yoksa genel mesaj; nedeni olan mesaj noktanın adını içerir")
    func reasonAndPoint() {
        let generic = PlanNoRouteText.message(for: NoRoadRoute(pointIndex: 1), pointCount: 2, locale: locale)
        let farDestination = PlanNoRouteText.message(
            for: NoRoadRoute(reason: .tooFarFromRoad, pointIndex: 1), pointCount: 2, locale: locale)
        let outsideOrigin = PlanNoRouteText.message(
            for: NoRoadRoute(reason: .outsideServiceArea, pointIndex: 0), pointCount: 2, locale: locale)
        #expect(generic != farDestination)
        #expect(farDestination.contains(PlanNoRouteText.pointName(1, pointCount: 2, locale: locale)))
        #expect(outsideOrigin.contains(PlanNoRouteText.pointName(0, pointCount: 2, locale: locale)))
        #expect(farDestination != outsideOrigin)
    }

    @Test("Karayolu bağlantısı: ilk noktanın adı; hedef ya da bilinmeyen sıra çifti belirtmeyen mesaja düşer")
    func noRoadConnection() {
        let between = PlanNoRouteText.message(
            for: NoRoadRoute(reason: .noRoadConnection, pointIndex: 1), pointCount: 3, locale: locale)
        let atDestination = PlanNoRouteText.message(
            for: NoRoadRoute(reason: .noRoadConnection, pointIndex: 2), pointCount: 3, locale: locale)
        let unknown = PlanNoRouteText.message(
            for: NoRoadRoute(reason: .noRoadConnection), pointCount: 3, locale: locale)
        #expect(between.contains(PlanNoRouteText.pointName(1, pointCount: 3, locale: locale)))
        #expect(atDestination == unknown)
        #expect(between != unknown)
    }
}
