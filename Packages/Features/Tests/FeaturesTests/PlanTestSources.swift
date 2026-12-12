import Foundation
import OnsarjDomain

/// Plan testlerinin araç deposu: verilen araçları döner, yazma işlemleri kullanılmaz.
struct PlanTestVehicles: VehicleRepository {
    struct Unused: Error {}

    let vehicles: [Vehicle]
    func vehicles() async throws -> [Vehicle] { vehicles }
    func updateVehicle(_ id: Vehicle.ID, _ update: VehicleUpdate) async throws -> Vehicle { throw Unused() }
    func deleteVehicle(_ id: Vehicle.ID) async throws { throw Unused() }
    func saveProfile(_ draft: DrivingProfileDraft, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        throw Unused()
    }
    func deleteProfile(_ id: DrivingProfile.ID, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        throw Unused()
    }
    func setActiveProfile(_ id: DrivingProfile.ID, for vehicleID: Vehicle.ID) async throws -> Vehicle {
        throw Unused()
    }
    func addVehicle(variantID: VehicleVariant.ID) async throws -> Vehicle { throw Unused() }
    func setDefaultVehicle(_ id: Vehicle.ID) async throws -> Vehicle { throw Unused() }
}

/// Plan testlerinin batarya deposu: verilen yüzdeyi döner.
struct PlanTestBattery: BatteryLevelStoring {
    let percent: Int?
    func storedLevel(for vehicleID: Vehicle.ID) async -> StoredBatteryLevel? {
        percent.map { StoredBatteryLevel(level: BatteryLevel(percent: $0), recordedAt: .now) }
    }
    func save(_ level: BatteryLevel, for vehicleID: Vehicle.ID, at date: Date) async {}
}

/// Plan testlerinin istasyon deposu: yalnızca verilen istasyonların detayını bilir.
struct PlanTestStations: StationRepository {
    var stations: [Station] = []

    func stations(in box: GeoBoundingBox) async throws -> [Station] { stations }

    func stationDetail(_ id: Station.ID) async throws -> StationDetail {
        guard let station = stations.first(where: { $0.id == id }) else {
            throw StationRepositoryError.stationNotFound
        }
        return StationDetail(
            station: station, address: "Adres", openingHours: OpeningHours(schedule: .alwaysOpen, timeZone: .gmt),
            access: .public, lastSuccessfulChargeAt: nil, connectorGroups: [], tariffs: [], amenities: [], rating: nil)
    }

    func nearbyStations(_ query: StationQuery) async throws -> [StationListItem] { [] }
    func searchStations(matching query: String, limit: Int) async throws -> [Station] { [] }
}
