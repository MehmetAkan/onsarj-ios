import Foundation
import OnsarjDomain
import Testing

@testable import CarPlayFeature

/// Araçtaki önizleme kartının metinleri: ek bilgide hedefteki batarya.
@Suite("CarPlay: önizleme kartı metinleri")
struct CarPlayPreviewTextTests {
    private static let target = GeoCoordinate(latitude: 37.87, longitude: 32.48)

    @Test("Hedefteki batarya biliniyorsa ek bilgiye eklenir, bilinmiyorsa süre ve mesafe kalır")
    func detailsIncludeArrivalBattery() {
        let locale = Locale(identifier: "tr_TR")
        let withBattery = CarPlayLaunchText.details(Self.plan(arrivalBattery: 23), locale: locale)
        let without = CarPlayLaunchText.details(Self.plan(arrivalBattery: nil), locale: locale)
        #expect(withBattery.hasPrefix(without))
        #expect(withBattery.contains("23"))
        #expect(!without.contains("23"))
    }

    private static func plan(arrivalBattery: Int?) -> RoutePlan {
        let place = RoutePoint(kind: .place(name: "Konya", subtitle: nil, coordinate: target))
        let destination = RoutePlanStop(
            id: RoutePlanStop.ID("d"), kind: .destination(place), coordinate: target, arrivalTime: nil,
            departureTime: nil, arrivalBatteryPercent: arrivalBattery, departureBatteryPercent: nil, charging: nil,
            legToNext: nil)
        return RoutePlan(
            id: RoutePlan.ID("p1"), label: .recommended, totalDurationMinutes: 180, drivingMinutes: 160,
            chargingMinutes: 20, distanceKm: 300, energyKwh: 50, geometry: [], deltaMinutes: nil, advantage: nil,
            stops: [destination])
    }
}

extension CarPlayPreviewTextTests {
    @Test("Başlangıç adı: kayıtlı yerde yerin adı, kullanıcının konumunda 'Benim konumum' metni")
    func originName() throws {
        let konya = RoutePoint(kind: .place(name: "Konya", subtitle: nil, coordinate: Self.target))
        let antalya = RoutePoint(
            kind: .place(name: "Antalya", subtitle: nil, coordinate: GeoCoordinate(latitude: 36.88, longitude: 30.70)))
        let fromHere = try #require(RouteDraft(fromCurrentLocationTo: konya))
        let fromPlace = try #require(RouteDraft(points: [antalya, konya]))
        let hereName = CarPlayLaunchText.originName(Self.entry(fromHere))
        #expect(hereName == CarPlayPromptContent.text("routePlanning.currentLocation"))
        #expect(hereName != "Konya")
        #expect(CarPlayLaunchText.originName(Self.entry(fromPlace)) == "Antalya")
    }

    private static func entry(_ draft: RouteDraft) -> CarPlayPlanEntry {
        CarPlayPlanEntry(id: "e", title: "Konya", detail: nil, draft: draft, savedPlanID: nil)
    }
}
