import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import VehicleService

@Suite("Garaj deposu: istekler ve hatalar")
struct VehicleRepositoryTests {
    private static let vehicleID = Vehicle.ID("veh-1")
    private static let profileID = DrivingProfile.ID("prof-std")

    /// `UserVehicle` yanıtı.
    private static let vehicleJSON = """
        {"id":"veh-1","variant_id":"var-1","make":"BYD","model":"Dolphin","variant":null,"model_year":2024,
         "nickname":null,"battery_capacity_kwh":57.5,"range_km":323,"consumption_wh_per_km":178,
         "connectors":["type2","ccs2"],"max_ac_power_kw":11,"max_dc_power_kw":88,
         "color_hex":"\(VehiclePaint.white.hex)","body_type":"hatchback","image_url":null,
         "battery_health_percent":95,"consumption_multiplier":1.1,
         "is_default":true,"created_at":"2026-12-12T10:30:00Z","active_profile_id":"prof-std",
         "driving_profiles":[{"id":"prof-std","name":"Standart","consumption_kwh_per_100km":17.8,
                              "max_speed_kmh":120,"is_standard":true}]}
        """

    private static func ok(_ method: String, _ path: String) -> URLProtocolStub.Reply {
        switch method {
        case "DELETE" where !path.contains("driving-profiles"): URLProtocolStub.Reply(204)
        case "POST": URLProtocolStub.Reply(201, json: vehicleJSON)
        default: URLProtocolStub.Reply(200, json: vehicleJSON)
        }
    }

    private static func repository(
        _ route: @escaping VehicleHarness.Route
    ) throws -> (
        RemoteVehicleRepository, VehicleHarness
    ) {
        let harness = try VehicleHarness(route: route)
        return (RemoteVehicleRepository(client: harness.client), harness)
    }

    @Test("Araç ekleme: variant_id, bizim beyazımız ve her eklemede is_default true")
    func addVehicleBody() async throws {
        let (repository, harness) = try Self.repository(Self.ok)
        for _ in 0..<2 {
            let vehicle = try await repository.addVehicle(variantID: VehicleVariant.ID("var-1"))
            #expect(vehicle.isDefault)
            let body = harness.lastBody()
            #expect(body["variant_id"] as? String == "var-1")
            #expect(body["color_hex"] as? String == VehiclePaint.white.hex)
            #expect(body["is_default"] as? Bool == true)
        }
        #expect(harness.sent == ["POST /me/vehicles", "POST /me/vehicles"])
    }

    @Test("Güncelleme yalnızca dolu alanları ve sözleşmedeki adları taşır")
    func updateBodies() async throws {
        let (repository, harness) = try Self.repository(Self.ok)

        _ = try await repository.updateVehicle(Self.vehicleID, VehicleUpdate(nickname: "", batteryHealthPercent: 90))
        #expect(harness.lastBody().count == 2)
        #expect((harness.lastBody()["nickname"] as? String)?.isEmpty == true)
        #expect(harness.lastBody()["battery_health_percent"] as? Int == 90)

        _ = try await repository.updateVehicle(Self.vehicleID, VehicleUpdate(colorHex: VehiclePaint.red.hex))
        #expect(harness.lastBody().keys.sorted() == ["color_hex"])

        _ = try await repository.setDefaultVehicle(Self.vehicleID)
        #expect(harness.lastBody().keys.sorted() == ["is_default"])

        _ = try await repository.setActiveProfile(Self.profileID, for: Self.vehicleID)
        #expect(harness.lastBody()["active_profile_id"] as? String == "prof-std")
        #expect(harness.sent.allSatisfy { $0 == "PATCH /me/vehicles/veh-1" })
    }

    @Test("Profil ekleme, düzenleme ve silme yolları; gövde üç alanı taşır")
    func profileRequests() async throws {
        let (repository, harness) = try Self.repository(Self.ok)
        let draft = DrivingProfileDraft(id: nil, name: " Kış ", consumptionKwhPer100Km: 21.04, maxSpeedKmh: 110)

        _ = try await repository.saveProfile(draft, for: Self.vehicleID)
        #expect(harness.lastBody()["name"] as? String == "Kış")
        #expect(harness.lastBody()["consumption_kwh_per_100km"] as? Double == 21.0)
        #expect(harness.lastBody()["max_speed_kmh"] as? Int == 110)

        let edit = DrivingProfileDraft(
            id: Self.profileID, name: "Standart", consumptionKwhPer100Km: 18, maxSpeedKmh: 120)
        _ = try await repository.saveProfile(edit, for: Self.vehicleID)
        _ = try await repository.deleteProfile(Self.profileID, for: Self.vehicleID)
        try await repository.deleteVehicle(Self.vehicleID)

        #expect(
            harness.sent == [
                "POST /me/vehicles/veh-1/driving-profiles",
                "PUT /me/vehicles/veh-1/driving-profiles/prof-std",
                "DELETE /me/vehicles/veh-1/driving-profiles/prof-std",
                "DELETE /me/vehicles/veh-1",
            ])
    }

    @Test(
        "409 kodları Domain hatasına eşlenir",
        arguments: [
            ("garage_full", VehicleRepositoryError.garageFull),
            ("profiles_full", .profilesFull),
            ("duplicate_profile_name", .duplicateProfileName),
            ("cannot_delete_standard_profile", .cannotDeleteStandardProfile),
        ])
    func conflictCodes(code: String, expected: VehicleRepositoryError) async throws {
        let (repository, _) = try Self.repository { _, _ in VehicleHarness.error(409, code) }
        await #expect(throws: expected) {
            _ = try await repository.addVehicle(variantID: VehicleVariant.ID("var-1"))
        }
    }

    @Test(
        "422 alanı ilgili Domain alanına eşlenir",
        arguments: [
            ("name", VehicleRepositoryError.invalidValue(.profileName)),
            ("consumption_kwh_per_100km", .invalidValue(.consumption)),
            ("max_speed_kmh", .invalidValue(.maxSpeed)),
            ("battery_health_percent", .invalidValue(.batteryHealth)),
            ("color_hex", .invalidValue(.colorHex)),
            ("variant_id", .variantNotFound),
        ])
    func validationFields(field: String, expected: VehicleRepositoryError) async throws {
        let (repository, _) = try Self.repository { _, _ in
            VehicleHarness.error(422, "validation_failed", fields: [field: "geçersiz"])
        }
        let draft = DrivingProfileDraft(id: nil, name: "Kış", consumptionKwhPer100Km: 21, maxSpeedKmh: 110)
        await #expect(throws: expected) { _ = try await repository.saveProfile(draft, for: Self.vehicleID) }
    }

    @Test("404 uç noktaya göre araç ya da profil bulunamadı olur")
    func notFound() async throws {
        let (repository, _) = try Self.repository { _, _ in VehicleHarness.error(404, "not_found") }
        await #expect(throws: VehicleRepositoryError.vehicleNotFound) {
            _ = try await repository.setDefaultVehicle(Self.vehicleID)
        }
        await #expect(throws: VehicleRepositoryError.profileNotFound) {
            _ = try await repository.deleteProfile(Self.profileID, for: Self.vehicleID)
        }
    }

    @Test("Tanınmayan kod ve bağlantı hatası olduğu gibi fırlatılır (ekran: Değişiklik kaydedilemedi)")
    func unknownErrorsPassThrough() async throws {
        let (repository, _) = try Self.repository { _, _ in VehicleHarness.error(409, "version_conflict") }
        await #expect {
            _ = try await repository.updateVehicle(Self.vehicleID, VehicleUpdate(nickname: "A"))
        } throws: { error in
            guard case .server(let server) = error as? APIError else { return false }
            return server.code.rawValue == "version_conflict"
        }
    }
}
