#if DEBUG
import Foundation
import OnsarjDomain

/// Önizleme için plan kaynağı: verilen sonucu döner (CLAUDE.md 2.3).
struct PreviewRoutePlanner: RoutePlanning {
    enum Content: Sendable {
        case plans
        /// Saatleri, bacakları ve gece yarısını geçen günüyle tek plan (`PreviewTimelinePlan`).
        case timeline
        case unreachable
        case failure
        /// Hiç yanıt vermez; sayfa yükleniyor halinde kalır.
        case pending
    }

    let content: Content

    func plan(
        _ request: RoutePlanRequest, onStage: @escaping @Sendable (RoutePlanStage) async -> Void
    ) async throws -> [RoutePlan] {
        switch content {
        case .plans:
            return Self.samplePlans
        case .timeline:
            return [PreviewTimelinePlan.plan]
        case .unreachable:
            throw RoutePlanError.unreachable
        case .failure:
            throw RoutePlanError.unavailable
        case .pending:
            try await Task.sleep(for: .seconds(TimeInterval(Int32.max)))
            return []
        }
    }

    func alternatives(
        for stopIndex: Int, in plan: RoutePlan, request: RoutePlanRequest
    ) async throws -> [StopAlternative] {
        switch content {
        case .plans, .timeline: return PreviewStopAlternatives.all
        case .unreachable, .failure: throw RoutePlanError.unavailable
        case .pending:
            try await Task.sleep(for: .seconds(TimeInterval(Int32.max)))
            return []
        }
    }

    static let samplePlans = [
        sample("p1", .recommended, minutes: (861, 126), stops: 4, comparison: nil),
        sample("p2", .fastest, minutes: (847, 112), stops: 5, comparison: (-14, .energySaving)),
        sample("p3", .fewestStops, minutes: (899, 164), stops: 3, comparison: (38, .fewerStops)),
    ]

    /// - Parameters:
    ///   - minutes: Toplam ve şarj süresi.
    ///   - comparison: Önerilen plana göre fark ve avantaj; önerilen planda `nil`.
    private static func sample(
        _ id: String,
        _ label: RoutePlanLabel,
        minutes: (total: Int, charging: Int),
        stops: Int,
        comparison: (delta: Int, advantage: PlanAdvantage)?
    ) -> RoutePlan {
        let destination = RoutePlanStop(
            id: RoutePlanStop.ID("\(id)_d"),
            kind: .destination(
                RoutePoint(
                    kind: .place(
                        name: "Gaziantep", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.07, longitude: 37.38)))
            ),
            coordinate: GeoCoordinate(latitude: 37.07, longitude: 37.38), arrivalTime: nil, departureTime: nil,
            arrivalBatteryPercent: 12, departureBatteryPercent: nil, charging: nil, legToNext: nil)
        let charges = (0..<stops).map { chargeStop(planID: id, index: $0) }
        return RoutePlan(
            id: RoutePlan.ID(id), label: label, totalDurationMinutes: minutes.total,
            drivingMinutes: minutes.total - minutes.charging,
            chargingMinutes: minutes.charging, distanceKm: 968.2, energyKwh: 171.3, geometry: [],
            deltaMinutes: comparison?.delta,
            advantage: comparison?.advantage, stops: charges + [destination])
    }

    private static func chargeStop(planID id: String, index: Int) -> RoutePlanStop {
        RoutePlanStop(
            id: RoutePlanStop.ID("\(id)_c\(index)"),
            kind: .charge(
                Station(
                    id: Station.ID("\(id)_st\(index)"), name: "İstasyon \(index)",
                    network: ChargingNetwork(id: ChargingNetwork.ID("zes"), name: "ZES"),
                    coordinate: GeoCoordinate(latitude: 37, longitude: 31 + Double(index)),
                    availability: .available)),
            coordinate: GeoCoordinate(latitude: 37, longitude: 31 + Double(index)), arrivalTime: nil,
            departureTime: nil, arrivalBatteryPercent: 15, departureBatteryPercent: 80,
            charging: RoutePlanCharging(
                chargeMinutes: 30, chargerPowerKw: 180, availableCount: 2, totalCount: 4, amenities: [],
                rating: nil),
            legToNext: nil)
    }
}

/// Durak listesinin önizlemesi için plan (`Docs/Design/rota-duraklar-referans-1.jpg`): Benim konumum → iki şarj →
/// Karaman → iki şarj (gece yarısından sonra, "Gün 2") → Gaziantep. Kalkış 16:09, İstanbul saati. Değerler örnektir.
enum PreviewTimelinePlan {
    static let timeZone = TimeZone(identifier: "Europe/Istanbul") ?? .gmt

    /// Bir şarj durağının örnek değerleri.
    private struct Charge {
        let id: String
        let network: String
        let name: String
        /// Kalkıştan varışa dakika.
        let minute: Int
        let battery: (arrival: Int, departure: Int)
        let charging: (minutes: Int, kw: Double)
        let availability: (available: Int?, total: Int)
        var rating: RatingSummary?
        let leg: (minutes: Int, km: Double)
    }

    static let plan: RoutePlan = {
        let first = [
            Charge(
                id: "c1", network: "SHARZ", name: "Büyükalan Köyü Yolu, Akseki", minute: 111, battery: (17, 63),
                charging: (21, 120), availability: (1, 3), leg: (161, 183)),
            Charge(
                id: "c2", network: "Trugo", name: "Aktekke Millet Bahçesi", minute: 318, battery: (10, 95),
                charging: (49, 180), availability: (2, 2), leg: (1, 0.7)),
        ]
        let second = [
            Charge(
                id: "c3", network: "Varr", name: "Çetin ve Akifoğulları Tarım", minute: 490, battery: (35, 75),
                charging: (20, 80), availability: (nil, 2), leg: (148, 212)),
            Charge(
                id: "c4", network: "En Yakıt", name: "Pınarbaşı BK Tesisleri 2", minute: 658, battery: (10, 81),
                charging: (35, 180), availability: (2, 2), rating: RatingSummary(average: 4.8, count: 112),
                leg: (158, 238)),
        ]
        let origin = stop("o", .origin, minute: 0, battery: (nil, 61), leg: (111, 132))
        let karaman = stop(
            "w", .waypoint(place("Karaman", 37.18, 33.22)), minute: 353, battery: (95, nil), leg: (137, 202))
        let destination = stop(
            "d", .destination(place("Gaziantep", 37.07, 37.38)), minute: 851, battery: (10, nil), leg: nil)
        return RoutePlan(
            id: RoutePlan.ID("timeline"), label: .recommended, totalDurationMinutes: 861, drivingMinutes: 716,
            chargingMinutes: 125, distanceKm: 968, energyKwh: 171, geometry: [], deltaMinutes: nil, advantage: nil,
            stops: [origin] + first.map(charge) + [karaman] + second.map(charge) + [destination])
    }()

    private static let departure: Date = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 16, minute: 9)) ?? .now
    }()

    private static let originCoordinate = GeoCoordinate(latitude: 36.88, longitude: 30.70)

    private static func place(_ name: String, _ latitude: Double, _ longitude: Double) -> RoutePoint {
        RoutePoint(
            kind: .place(name: name, subtitle: nil, coordinate: GeoCoordinate(latitude: latitude, longitude: longitude))
        )
    }

    private static func time(_ minute: Int) -> Date {
        departure.addingTimeInterval(TimeInterval(minute * 60))
    }

    private static func stop(
        _ id: String,
        _ kind: RoutePlanStop.Kind,
        minute: Int,
        battery: (arrival: Int?, departure: Int?),
        leg: (minutes: Int, km: Double)?
    ) -> RoutePlanStop {
        let coordinate: GeoCoordinate =
            switch kind {
            case .waypoint(let point), .destination(let point):
                point.coordinate(currentLocation: nil) ?? originCoordinate
            default: originCoordinate
            }
        return RoutePlanStop(
            id: RoutePlanStop.ID(id), kind: kind, coordinate: coordinate,
            arrivalTime: kind == .origin ? nil : time(minute), departureTime: kind == .origin ? time(minute) : nil,
            arrivalBatteryPercent: battery.arrival, departureBatteryPercent: battery.departure, charging: nil,
            legToNext: leg.map { RouteLeg(durationMinutes: $0.minutes, distanceKm: $0.km) })
    }

    private static func charge(_ sample: Charge) -> RoutePlanStop {
        let coordinate = GeoCoordinate(latitude: 37, longitude: 31 + Double(sample.minute) / 100)
        let station = Station(
            id: Station.ID("preview_\(sample.id)"), name: sample.name,
            network: ChargingNetwork(id: ChargingNetwork.ID("preview_\(sample.network)"), name: sample.network),
            coordinate: coordinate, availability: .available)
        return RoutePlanStop(
            id: RoutePlanStop.ID(sample.id), kind: .charge(station), coordinate: coordinate,
            arrivalTime: time(sample.minute), departureTime: time(sample.minute + sample.charging.minutes),
            arrivalBatteryPercent: sample.battery.arrival, departureBatteryPercent: sample.battery.departure,
            charging: RoutePlanCharging(
                chargeMinutes: sample.charging.minutes, chargerPowerKw: sample.charging.kw,
                availableCount: sample.availability.available, totalCount: sample.availability.total,
                amenities: [.food], rating: sample.rating),
            legToNext: RouteLeg(durationMinutes: sample.leg.minutes, distanceKm: sample.leg.km))
    }
}

/// Önizleme için araç deposu: tek araç veya hiç araç. Yazma işlemleri çağrılmaz.
struct PreviewPlanVehicles: VehicleRepository {
    let hasVehicle: Bool

    func vehicles() async throws -> [Vehicle] {
        guard hasVehicle else { return [] }
        let profile = DrivingProfile(
            id: DrivingProfile.ID("preview_standard"), name: "Standart", consumptionKwhPer100Km: 17.8, maxSpeedKmh: 120,
            isStandard: true)
        return [
            Vehicle(
                id: Vehicle.ID("preview"), make: "BYD", model: "Dolphin", variant: "Standart", modelYear: 2023,
                nickname: nil, batteryCapacityKwh: 60.5, connectors: [.ccs2], maxAcPowerKw: 11, maxDcPowerKw: 88,
                // `colorHex` aracın boya verisidir, arayüz rengi değildir.
                colorHex: "#F2F2F2",  // swiftlint:disable:this no_hardcoded_hex_color
                bodyType: .hatchback, imageURL: nil, batteryHealthPercent: 95, isDefault: true,
                drivingProfiles: [profile], activeProfileID: profile.id)
        ]
    }

    func updateVehicle(_ id: Vehicle.ID, _ update: VehicleUpdate) async throws -> Vehicle {
        throw VehicleRepositoryError.vehicleNotFound
    }

    func deleteVehicle(_ id: Vehicle.ID) async throws {
        throw VehicleRepositoryError.vehicleNotFound
    }

    func saveProfile(_ draft: DrivingProfileDraft, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        throw VehicleRepositoryError.vehicleNotFound
    }

    func deleteProfile(_ id: DrivingProfile.ID, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        throw VehicleRepositoryError.vehicleNotFound
    }

    func setActiveProfile(_ id: DrivingProfile.ID, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        throw VehicleRepositoryError.vehicleNotFound
    }

    func addVehicle(variantID: VehicleVariant.ID) async throws -> Vehicle {
        throw VehicleRepositoryError.variantNotFound
    }

    func setDefaultVehicle(_ id: Vehicle.ID) async throws -> Vehicle {
        throw VehicleRepositoryError.vehicleNotFound
    }
}

/// Önizleme için batarya deposu: kayıt yok, kartın varsayılanı kullanılır.
struct PreviewPlanBattery: BatteryLevelStoring {
    func storedLevel(for vehicleID: Vehicle.ID) async -> StoredBatteryLevel? { nil }
    func save(_ level: BatteryLevel, for vehicleID: Vehicle.ID, at date: Date) async {}
}

/// "Durağı düzenle" önizlemesinin alternatifleri. Değerler örnektir.
enum PreviewStopAlternatives {
    static let all = [
        alternative(station("a1", "Trugo", "Trugo Hadim Kavşağı"), kw: 160, delta: -6, side: .sameSide, .later),
        alternative(station("a2", "ZES", "ZES Akseki Yol Üstü"), kw: 120, delta: 0, side: .unknown, .earlier),
        alternative(station("a3", "Eşarj", "Eşarj Bozkır Çıkışı"), kw: 120, delta: 4, side: .oppositeSide, .earlier),
        alternative(
            station("a4", "Shell Recharge", "Shell Recharge Taşkent Yolu"), kw: 150, delta: 9, side: .sameSide, .later),
    ]

    private static func station(_ id: String, _ network: String, _ name: String) -> Station {
        Station(
            id: Station.ID(id), name: name, network: ChargingNetwork(id: ChargingNetwork.ID(network), name: network),
            coordinate: GeoCoordinate(latitude: 37, longitude: 32), availability: .available)
    }

    /// Sapma süre farkından türetilir; olanaklar kısalan alternatifte zengindir.
    private static func alternative(
        _ station: Station,
        kw: Double,
        delta: Int,
        side: StopAlternative.RoadSide,
        _ position: StopAlternative.PositionHint
    ) -> StopAlternative {
        StopAlternative(
            station: station, maxPowerKw: kw, availableCount: 2, totalCount: 4,
            amenities: delta < 0 ? [.food, .cafe, .restroom] : [.cafe], rating: nil, tripDeltaMinutes: delta,
            detourMinutes: 2 + abs(delta) % 4, roadSide: side, positionHint: position, arrivalPercent: 22)
    }
}
#endif
