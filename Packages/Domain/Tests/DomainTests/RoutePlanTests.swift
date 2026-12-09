import Foundation
import OnsarjDomain
import Testing

@Suite("RoutePlan")
struct RoutePlanTests {
    private static let istanbul = TimeZone(identifier: "Europe/Istanbul") ?? .gmt

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = istanbul
        return calendar
    }

    /// İstanbul saatiyle verilen an.
    private static func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        DateComponents(
            calendar: calendar, timeZone: istanbul, year: 2026, month: 12, day: day, hour: hour, minute: minute
        )
        .date ?? .distantPast
    }

    private static func stop(
        _ id: String, arrival: Date?, departure: Date?, kind: RoutePlanStop.Kind = .origin
    )
        -> RoutePlanStop
    {
        RoutePlanStop(
            id: RoutePlanStop.ID(id), kind: kind, coordinate: GeoCoordinate(latitude: 37, longitude: 35),
            arrivalTime: arrival, departureTime: departure, arrivalBatteryPercent: nil, departureBatteryPercent: nil,
            charging: nil, legToNext: nil)
    }

    private static func plan(_ stops: [RoutePlanStop]) -> RoutePlan {
        RoutePlan(
            id: RoutePlan.ID("p"), label: .recommended, totalDurationMinutes: 0, drivingMinutes: 0,
            chargingMinutes: 0, distanceKm: 0, energyKwh: 0, geometry: [], deltaMinutes: nil, advantage: nil,
            stops: stops)
    }

    private static let station = Station(
        id: Station.ID("st_1"), name: "İstasyon", network: ChargingNetwork(id: .init("n"), name: "Ağ", logoURL: nil),
        coordinate: GeoCoordinate(latitude: 37, longitude: 35), availability: .available)

    @Test("Gün sırası kalkış gününe göredir; gece yarısını geçen durak 1. gündür")
    func dayIndexCrossesMidnight() {
        let origin = Self.stop("o", arrival: nil, departure: Self.date(9, 15))
        let evening = Self.stop("c1", arrival: Self.date(9, 23, 40), departure: Self.date(10, 0, 5))
        let night = Self.stop("c2", arrival: Self.date(10, 2), departure: Self.date(10, 2, 30))
        let plan = Self.plan([origin, evening, night])
        #expect(plan.dayIndex(of: origin, calendar: Self.calendar) == 0)
        #expect(plan.dayIndex(of: evening, calendar: Self.calendar) == 0)
        #expect(plan.dayIndex(of: night, calendar: Self.calendar) == 1)
    }

    @Test("Gün sınırı takvimin saat diliminden gelir")
    func dayIndexUsesCalendarTimeZone() {
        let origin = Self.stop("o", arrival: nil, departure: Self.date(9, 22))
        // İstanbul'da 10 Aralık 01:00, UTC'de hâlâ 9 Aralık 22:00.
        let late = Self.stop("d", arrival: Self.date(10, 1), departure: nil)
        let plan = Self.plan([origin, late])
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        #expect(plan.dayIndex(of: late, calendar: Self.calendar) == 1)
        #expect(plan.dayIndex(of: late, calendar: utc) == 0)
    }

    @Test("Zamanı bilinmeyen durağın günü yoktur")
    func dayIndexWithoutTimes() {
        let plan = Self.plan([Self.stop("o", arrival: nil, departure: nil)])
        #expect(plan.dayIndex(of: plan.stops[0], calendar: Self.calendar) == nil)
    }

    @Test("Şarj durağı sayısı ve istasyonu hesaplanır")
    func chargeStops() {
        let plan = Self.plan([
            Self.stop("o", arrival: nil, departure: Self.date(9, 9)),
            Self.stop("c", arrival: Self.date(9, 10), departure: Self.date(9, 11), kind: .charge(Self.station)),
            Self.stop(
                "d", arrival: Self.date(9, 12), departure: nil, kind: .destination(RoutePoint(kind: .currentLocation))),
        ])
        #expect(plan.chargeStopCount == 1)
        #expect(plan.stops[1].station?.id == Self.station.id)
        #expect(plan.stops[0].station == nil)
        #expect(plan.destination?.id == RoutePlanStop.ID("d"))
    }

    @Test("Şarj bilgisinin hız sınıfı ve müsaitliği istasyon kurallarıyla aynıdır")
    func chargingPresentation() {
        let charging = RoutePlanCharging(
            chargeMinutes: 21, chargerPowerKw: 180, availableCount: 0, totalCount: 4, amenities: [], rating: nil)
        #expect(charging.speed == .ultraFast)
        #expect(charging.availability == .unavailable)
    }

    @Test("İstekte 'Benim konumum' verilen konumla çözülür")
    func requestResolvesCurrentLocation() throws {
        let target = RoutePoint(
            kind: .place(name: "G", subtitle: nil, coordinate: GeoCoordinate(latitude: 37, longitude: 37)))
        let draft = try #require(RouteDraft(fromCurrentLocationTo: target))
        let request = { (location: GeoCoordinate?) in
            RoutePlanRequest(
                draft: draft, currentLocation: location, vehicleID: Vehicle.ID("v"),
                drivingProfileID: DrivingProfile.ID("p"), startBattery: BatteryLevel(percent: 140),
                preferences: .default, departureTime: .distantPast)
        }
        #expect(request(nil).resolvedCoordinates == nil)
        let here = GeoCoordinate(latitude: 36.9, longitude: 30.7)
        #expect(request(here).resolvedCoordinates == [here, GeoCoordinate(latitude: 37, longitude: 37)])
        #expect(request(here).startBatteryPercent == 100)
    }
}
