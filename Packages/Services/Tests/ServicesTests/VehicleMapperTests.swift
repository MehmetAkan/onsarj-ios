import Foundation
import OnsarjDomain
import Testing

@testable import VehicleService

@Suite("VehicleMapper")
struct VehicleMapperTests {
    /// Geçerli bir araç kaydının JSON'u; `overrides` alanları değiştirir, `removing` alanları siler.
    private static func json(_ overrides: [String: Any] = [:], removing removed: [String] = []) throws -> Data {
        // `color_hex` aracın boya verisidir, arayüz rengi değildir.
        // swiftlint:disable no_hardcoded_hex_color
        var vehicle: [String: Any] = [
            "id": "veh_1", "variant_id": "var_1", "make": "BYD", "model": "Dolphin", "variant": "Standart",
            "model_year": 2023, "battery_capacity_kwh": 60.5,
            "connectors": ["type2", "ccs2"], "max_ac_power_kw": 11,
            "max_dc_power_kw": 88, "color_hex": "#F2F2F2", "body_type": "hatchback",
            "image_url": "https://example.com/dolphin.png", "battery_health_percent": 95, "is_default": true,
            "range_km": 323, "consumption_wh_per_km": 178, "consumption_multiplier": 1,
            "created_at": "2026-12-12T10:30:00Z",
            "driving_profiles": [profile("std", standard: true), profile("hwy", standard: false)],
            "active_profile_id": "hwy",
        ]
        // swiftlint:enable no_hardcoded_hex_color
        vehicle.merge(overrides) { _, new in new }
        removed.forEach { vehicle.removeValue(forKey: $0) }
        return try JSONSerialization.data(withJSONObject: ["vehicles": [vehicle]])
    }

    private static func profile(_ id: String, standard: Bool) -> [String: Any] {
        ["id": id, "name": id, "consumption_kwh_per_100km": 17.8, "max_speed_kmh": 120, "is_standard": standard]
    }

    /// Yanıtı gerçek yoldaki gibi çözer (`UserVehicleListDTO`) ve eşler.
    private static func map(_ data: Data, acceptsFileImageURLs: Bool = false) throws -> [Vehicle] {
        let list = try JSONDecoder().decode(UserVehicleListDTO.self, from: data)
        return try VehicleMapper.vehicles(from: list, acceptsFileImageURLs: acceptsFileImageURLs)
    }

    @Test("Sürüş profilleri ve etkin profil eşlenir")
    func profilesMapped() throws {
        let vehicle = try #require(try Self.map(try Self.json()).first)
        #expect(vehicle.drivingProfiles.map(\.id.rawValue) == ["std", "hwy"])
        #expect(vehicle.standardProfile.id == DrivingProfile.ID("std"))
        #expect(vehicle.activeProfileID == DrivingProfile.ID("hwy"))
    }

    @Test("Etkin profil yoksa veya bilinmiyorsa standart profil etkindir", arguments: ["", "yok"])
    func unknownActiveProfileIsStandard(active: String) throws {
        let data =
            active.isEmpty
            ? try Self.json(removing: ["active_profile_id"]) : try Self.json(["active_profile_id": active])
        #expect(try Self.map(data).first?.activeProfileID == DrivingProfile.ID("std"))
    }

    @Test("Standart profil yoksa, birden fazlaysa veya liste boşsa eşleme hatası verir")
    func invalidProfiles() {
        let expected = VehicleMappingError(vehicleID: "veh_1", field: .drivingProfiles, reason: .invalid)
        let cases: [[[String: Any]]] = [
            [Self.profile("a", standard: false)],
            [Self.profile("a", standard: true), Self.profile("b", standard: true)],
            [],
        ]
        for profiles in cases {
            #expect(throws: expected) {
                try Self.map(try Self.json(["driving_profiles": profiles]))
            }
        }
    }

    @Test("Profil listesi yoksa eksik alan hatası")
    func missingProfiles() {
        #expect(throws: VehicleMappingError(vehicleID: "veh_1", field: .drivingProfiles, reason: .missing)) {
            try Self.map(try Self.json(removing: ["driving_profiles"]))
        }
    }

    @Test("Geçerli görsel adresi korunur")
    func validImageURL() throws {
        let vehicle = try #require(try Self.map(try Self.json()).first)
        #expect(vehicle.imageURL == URL(string: "https://example.com/dolphin.png"))
    }

    @Test("Tanınmayan konektör atlanır")
    func unknownConnectorSkipped() throws {
        let data = try Self.json(["connectors": ["type2", "megawatt", "ccs2"]])
        #expect(try Self.map(data).first?.connectors == [.type2, .ccs2])
    }

    @Test("Tanınmayan kasa tipi other olur")
    func unknownBodyTypeIsOther() throws {
        let data = try Self.json(["body_type": "roadster"])
        #expect(try Self.map(data).first?.bodyType == .other)
    }

    @Test("Boş ve geçersiz görsel adresi nil olur", arguments: ["", "görsel yok", "ftp://example.com/a.png"])
    func invalidImageURLIsNil(imageURL: String) throws {
        let data = try Self.json(["image_url": imageURL])
        #expect(try Self.map(data).first?.imageURL == nil)
    }

    @Test("Kapasite backend'in sağlık uygulanmış değeri olarak olduğu gibi taşınır; menzil sağlığı yeniden çarpmaz")
    func capacityIsHealthApplied() throws {
        let vehicle = try #require(try Self.map(try Self.json(["battery_capacity_kwh": 57.5])).first)
        #expect(vehicle.batteryCapacityKwh == 57.5)
        #expect(vehicle.batteryHealthPercent == 95)
        // Etkin profil `hwy`, 17,8 kWh/100 km: 57,5 × 0,30 ÷ 0,178 = 96,9
        #expect(vehicle.estimatedRangeKm(at: BatteryLevel(percent: 30)) == 97)
    }

    @Test("file:// adresi varsayılan olarak reddedilir (backend yolu)")
    func fileURLRejectedByDefault() throws {
        let data = try Self.json(["image_url": "file:///tmp/dolphin.png"])
        #expect(try Self.map(data).first?.imageURL == nil)
    }

    @Test("file:// adresi yalnızca fixture izniyle kabul edilir")
    func fileURLAcceptedWhenAllowed() throws {
        let data = try Self.json(["image_url": "file:///tmp/dolphin.png"])
        let vehicle = try Self.map(data, acceptsFileImageURLs: true).first
        #expect(vehicle?.imageURL == URL(fileURLWithPath: "/tmp/dolphin.png"))
    }

    @Test(
        "file izni varken de boş, geçersiz ve başka şemalar nil olur",
        arguments: ["", "görsel yok", "ftp://example.com/a.png", "file://"]
    )
    func otherSchemesStillRejected(imageURL: String) throws {
        let data = try Self.json(["image_url": imageURL])
        #expect(try Self.map(data, acceptsFileImageURLs: true).first?.imageURL == nil)
    }

    @Test("Hatalı renk eşleme hatası verir", arguments: ["F2F2F2", "#F2F2F", "#GGGGGG", "#F2F2F2FF"])
    func invalidColorThrows(colorHex: String) {
        #expect(throws: VehicleMappingError(vehicleID: "veh_1", field: .colorHex, reason: .invalid)) {
            try Self.map(try Self.json(["color_hex": colorHex]))
        }
    }

    @Test("Aralık dışı batarya sağlığı eşleme hatası verir", arguments: [-1, 101])
    func invalidHealthThrows(health: Int) {
        let expected = VehicleMappingError(vehicleID: "veh_1", field: .batteryHealthPercent, reason: .invalid)
        #expect(throws: expected) {
            try Self.map(try Self.json(["battery_health_percent": health]))
        }
    }

    @Test("Eksik zorunlu alan eşleme hatası verir")
    func missingFieldThrows() {
        #expect(throws: VehicleMappingError(vehicleID: "veh_1", field: .batteryCapacityKwh, reason: .missing)) {
            try Self.map(try Self.json(removing: ["battery_capacity_kwh"]))
        }
    }

    @Test("Kimlik eksikse hata kimliksiz bildirilir")
    func missingIDThrows() {
        #expect(throws: VehicleMappingError(vehicleID: nil, field: .id, reason: .missing)) {
            try Self.map(try Self.json(removing: ["id"]))
        }
    }
}
