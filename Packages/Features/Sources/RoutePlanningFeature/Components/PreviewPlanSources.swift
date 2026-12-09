#if DEBUG
import Foundation
import OnsarjDomain

/// Önizleme için plan kaynağı: verilen sonucu döner (CLAUDE.md 2.3).
struct PreviewRoutePlanner: RoutePlanning {
    enum Content: Sendable {
        case plans
        case unreachable
        case failure
        /// Hiç yanıt vermez; sayfa yükleniyor halinde kalır.
        case pending
    }

    let content: Content

    func plan(_ request: RoutePlanRequest) async throws -> [RoutePlan] {
        switch content {
        case .plans:
            return Self.samplePlans
        case .unreachable:
            throw RoutePlanError.unreachable
        case .failure:
            throw RoutePlanError.unavailable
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
#endif
