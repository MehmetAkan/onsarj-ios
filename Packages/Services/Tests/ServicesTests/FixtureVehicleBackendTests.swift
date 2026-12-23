#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import VehicleService

/// Fixture backend sözleşmedeki kurallarla davranır; gerçek depo ve eşleme koduyla sınanır.
@Suite("Fixture araç backend'i")
struct FixtureVehicleBackendTests {
    private static let imageFile = URL(fileURLWithPath: "/tmp/onsarj-fixture/vehicle-empty-state.png")

    private static func dolphin(_ catalog: RemoteVehicleCatalog) async throws -> VehicleVariant {
        let model = VehicleModel(
            id: VehicleModel.ID("dolphin"), brandID: VehicleBrand.ID("byd"), name: "Dolphin", bodyType: .hatchback)
        return try #require(try await catalog.variants(of: model).first)
    }

    @Test("Başlangıç aracı: kapasite sağlık uygulanmış (60,5 × %95), menzil %30'da 97 km")
    func initialVehicle() async throws {
        let vehicle = try #require(try await FixtureVehicleHarness().repository.vehicles().first)
        #expect(vehicle.displayName == "BYD Dolphin")
        #expect(vehicle.batteryCapacityKwh == 57.5)
        #expect(vehicle.batteryHealthPercent == 95)
        #expect(vehicle.isDefault)
        #expect(vehicle.drivingProfiles.map(\.name) == ["Standart", "Otoyol"])
        #expect(vehicle.estimatedRangeKm(at: BatteryLevel(percent: 30)) == 97)
    }

    @Test("Sağlık değişince kapasite yeniden hesaplanır")
    func healthChangesCapacity() async throws {
        let repository = FixtureVehicleHarness().repository
        let id = try #require(try await repository.vehicles().first?.id)
        let updated = try await repository.updateVehicle(id, VehicleUpdate(batteryHealthPercent: 80))
        #expect(updated.batteryCapacityKwh == 48.4)
    }

    @Test("Senaryolar: noVehicles boş, failure hata, noImage görselsiz, default yerel görselli")
    func scenarios() async throws {
        #expect(try await FixtureVehicleHarness(scenario: .noVehicles).repository.vehicles().isEmpty)
        await #expect(throws: APIError.self) {
            try await FixtureVehicleHarness(scenario: .failure).repository.vehicles()
        }
        let noImage = FixtureVehicleHarness(scenario: .noImage, imageURL: Self.imageFile)
        #expect(try await noImage.repository.vehicles().first?.imageURL == nil)
        let withImage = FixtureVehicleHarness(imageURL: Self.imageFile)
        #expect(try await withImage.repository.vehicles().first?.imageURL == Self.imageFile)
    }

    @Test("İlk araç ve sonrakiler varsayılan olur; yeni araç bizim beyazımızla ve tek standart profille gelir")
    func addedVehicleBecomesDefault() async throws {
        let harness = FixtureVehicleHarness(scenario: .noVehicles)
        let variant = try await Self.dolphin(harness.catalog)

        let first = try await harness.repository.addVehicle(variantID: variant.id)
        let second = try await harness.repository.addVehicle(variantID: variant.id)
        let vehicles = try await harness.repository.vehicles()

        #expect(first.isDefault)
        #expect(vehicles.map(\.isDefault) == [false, true])
        #expect(second.colorHex == VehiclePaint.white.hex)
        #expect(second.drivingProfiles.count == 1)
        #expect(second.standardProfile.consumptionKwhPer100Km == variant.referenceConsumptionKwhPer100Km)
    }

    @Test("Varsayılan silinirse en eski kalan araç varsayılan olur")
    func deletingDefaultPromotesOldest() async throws {
        let harness = FixtureVehicleHarness()
        let variant = try await Self.dolphin(harness.catalog)
        let oldest = try #require(try await harness.repository.vehicles().first)
        _ = try await harness.repository.addVehicle(variantID: variant.id)
        let newest = try await harness.repository.addVehicle(variantID: variant.id)

        try await harness.repository.deleteVehicle(newest.id)

        let vehicles = try await harness.repository.vehicles()
        #expect(vehicles.first { $0.isDefault }?.id == oldest.id)
    }

    @Test("Garaj en çok 10 araç alır: 11.'si garageFull")
    func garageLimit() async throws {
        let harness = FixtureVehicleHarness(scenario: .noVehicles)
        let variant = try await Self.dolphin(harness.catalog)
        for _ in 0..<FixtureVehicleBackend.maxVehicles {
            _ = try await harness.repository.addVehicle(variantID: variant.id)
        }
        await #expect(throws: VehicleRepositoryError.garageFull) {
            _ = try await harness.repository.addVehicle(variantID: variant.id)
        }
    }

    @Test("Profil kuralları: aynı ad, standart profil silme, aralık dışı değer, profil sınırı")
    func profileRules() async throws {
        let repository = FixtureVehicleHarness().repository
        let vehicle = try #require(try await repository.vehicles().first)
        let draft = { (name: String) in
            DrivingProfileDraft(id: nil, name: name, consumptionKwhPer100Km: 20, maxSpeedKmh: 110)
        }

        await #expect(throws: VehicleRepositoryError.duplicateProfileName) {
            _ = try await repository.saveProfile(draft("OTOYOL"), for: vehicle.id)
        }
        await #expect(throws: VehicleRepositoryError.cannotDeleteStandardProfile) {
            _ = try await repository.deleteProfile(vehicle.standardProfile.id, for: vehicle.id)
        }
        let tooFast = DrivingProfileDraft(id: nil, name: "Pist", consumptionKwhPer100Km: 20, maxSpeedKmh: 300)
        await #expect(throws: VehicleRepositoryError.invalidValue(.maxSpeed)) {
            _ = try await repository.saveProfile(tooFast, for: vehicle.id)
        }
        for index in vehicle.drivingProfiles.count..<FixtureVehicleBackend.maxProfiles {
            _ = try await repository.saveProfile(draft("Profil \(index)"), for: vehicle.id)
        }
        await #expect(throws: VehicleRepositoryError.profilesFull) {
            _ = try await repository.saveProfile(draft("Fazla"), for: vehicle.id)
        }
    }

    @Test("Etkin profil silinince standart profil etkin olur")
    func deletingActiveProfile() async throws {
        let repository = FixtureVehicleHarness().repository
        let vehicle = try #require(try await repository.vehicles().first)
        let highway = try #require(vehicle.drivingProfiles.first { !$0.isStandard })
        _ = try await repository.setActiveProfile(highway.id, for: vehicle.id)

        let updated = try await repository.deleteProfile(highway.id, for: vehicle.id)

        #expect(updated.activeProfileID == vehicle.standardProfile.id)
        #expect(updated.drivingProfiles.count == 1)
    }
}
#endif
