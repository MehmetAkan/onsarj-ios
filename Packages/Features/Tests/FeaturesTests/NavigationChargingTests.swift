import Foundation
import OnsarjDomain
import Testing

@testable import NavigationFeature

/// Navigasyonun "Şarj" şeridi: kalan şarj durakları, adları, kaydırılmış varış saatleri, kartın ayrıntısı ve şeridin
/// seçimi ve kendiliğinden kapanması.
@Suite("Navigasyon: kalan şarj durakları")
@MainActor
struct NavigationChargingTests {
    private static let konya = GeoCoordinate(latitude: 37.87, longitude: 32.48)
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("Geçilen duraklar ve şarj dışı duraklar listelenmez; kartta istasyon adı")
    func remainingStops() {
        let items = NavigationScreenModel.chargeStopItems(stops: Self.stops, from: 1, arrivalShift: 0)
        #expect(items.map(\.id.rawValue) == ["c2", "c3"])
        #expect(items.map(\.name) == ["Ereğli", "Ulukışla"])
    }

    @Test("Varış saatleri sıradaki durağa canlı kalan süreye göre kaydırılır")
    func shiftedArrivals() {
        let now = Self.start.addingTimeInterval(1_800)
        let shift = NavigationScreenModel.arrivalShift(
            plannedArrival: Self.start.addingTimeInterval(3_600), timeToNextStop: 2_400, now: now)
        #expect(shift == 600)
        let items = NavigationScreenModel.chargeStopItems(stops: Self.stops, from: 1, arrivalShift: shift)
        #expect(items.first?.arrival == Self.start.addingTimeInterval(7_200 + 600))
    }

    @Test("Canlı süre yoksa planın saatleri kalır")
    func noLiveTime() {
        let shift = NavigationScreenModel.arrivalShift(plannedArrival: Self.start, timeToNextStop: nil, now: .now)
        #expect(shift == 0)
    }

    @Test("Kartın ayrıntısı yalnızca varış ve batarya; bilinmeyenler atlanır")
    func details() {
        let items = NavigationScreenModel.chargeStopItems(stops: Self.stops, from: 0, arrivalShift: 0)
        let details = ChargeStopsStrip.details(of: items[1], locale: Locale(identifier: "tr_TR"))
        #expect(details?.components(separatedBy: " · ").count == 2)
        #expect(details?.contains("150") == false)
        let empty = ChargeStopItem(
            id: RoutePlanStop.ID("x"), name: "X", coordinate: Self.konya, arrival: nil, arrivalBatteryPercent: nil)
        #expect(ChargeStopsStrip.details(of: empty, locale: Locale(identifier: "tr_TR")) == nil)
    }

    @Test("Şerit açılınca ilk durak seçili; seçim değişince durak döner, aynı seçim dönmez")
    func browserSelection() {
        let browser = ChargeStopsBrowser(sleep: { _ in try await Task.sleep(for: .seconds(3_600)) })
        let items = NavigationScreenModel.chargeStopItems(stops: Self.stops, from: 0, arrivalShift: 0)
        browser.open(items) {}
        #expect(browser.isOpen && browser.selectedID?.rawValue == "c1")
        #expect(browser.select(RoutePlanStop.ID("c3"))?.name == "Ulukışla")
        #expect(browser.select(RoutePlanStop.ID("c3")) == nil)
        browser.close()
        #expect(!browser.isOpen && browser.items.isEmpty && browser.select(RoutePlanStop.ID("c1")) == nil)
    }

    @Test("Dokunulmadan süre dolunca kapanma çağrılır; kapatılan şeritte çağrılmaz")
    func browserIdle() async {
        let browser = ChargeStopsBrowser(sleep: { _ in })
        let items = NavigationScreenModel.chargeStopItems(stops: Self.stops, from: 0, arrivalShift: 0)
        var idled = 0
        browser.open(items) { idled += 1 }
        await browser.waitForIdle()
        #expect(idled == 1)
        let waiting = ChargeStopsBrowser(sleep: { _ in try await Task.sleep(for: .seconds(3_600)) })
        waiting.open(items) { idled += 1 }
        waiting.close()
        await waiting.waitForIdle()
        #expect(idled == 1)
    }

    // MARK: - Yardımcılar

    /// Başlangıç → şarj (c1) → ara nokta → şarj (c2) → şarj (c3) → hedef. `nextStopIndex` başlangıçsız sıradır.
    private static let stops: [RoutePlanStop] = [
        stop("c1", .charge(station("Eşarj", network: nil)), hours: 1),
        stop("w", .waypoint(place("Karaman")), hours: 1.5),
        stop("c2", .charge(station("Ereğli", network: nil)), hours: 2),
        stop("c3", .charge(station("Ulukışla", network: "ZES")), hours: 3),
        stop("d", .destination(place("Adana")), hours: 4),
    ]

    private static func place(_ name: String) -> RoutePoint {
        RoutePoint(kind: .place(name: name, subtitle: nil, coordinate: konya))
    }

    private static func station(_ name: String, network: String?) -> Station {
        Station(
            id: Station.ID(name), name: name,
            network: network.map { ChargingNetwork(id: ChargingNetwork.ID($0), name: $0) }, coordinate: konya,
            availability: .available)
    }

    private static func stop(_ id: String, _ kind: RoutePlanStop.Kind, hours: Double) -> RoutePlanStop {
        let isCharge = if case .charge = kind { true } else { false }
        return RoutePlanStop(
            id: RoutePlanStop.ID(id), kind: kind, coordinate: konya,
            arrivalTime: start.addingTimeInterval(hours * 3_600),
            departureTime: nil, arrivalBatteryPercent: 20, departureBatteryPercent: nil,
            charging: isCharge
                ? RoutePlanCharging(
                    chargeMinutes: 25, chargerPowerKw: 150, availableCount: nil, totalCount: 4, amenities: [],
                    rating: nil)
                : nil,
            legToNext: nil)
    }
}
