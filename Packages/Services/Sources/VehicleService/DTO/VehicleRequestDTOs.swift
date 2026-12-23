// Şemalar: `UserVehicleCreate`, `UserVehicleUpdate`, `DrivingProfileInput` (`Docs/Backend/onsarj-api.json`).

import OnsarjDomain

/// `POST /me/vehicles` gövdesi (`UserVehicleCreate`).
///
/// Boya her zaman bizim beyazımızdır (`VehiclePaint.white`): backend'in varsayılan saf beyazı boya listemizde yok,
/// gönderilmezse araç ayarlarında hiçbir boya seçili görünmezdi. `is_default` her eklemede `true`'dur: yeni eklenen
/// araç etkin olur (ilk araçta backend zaten varsayılan yapar).
struct UserVehicleCreateDTO: Codable, Equatable {
    let variantID: String
    let colorHex: String
    let isDefault: Bool

    init(variantID: VehicleVariant.ID) {
        self.variantID = variantID.rawValue
        colorHex = VehiclePaint.white.hex
        isDefault = true
    }

    enum CodingKeys: String, CodingKey {
        case variantID = "variant_id"
        case colorHex = "color_hex"
        case isDefault = "is_default"
    }
}

/// `PATCH /me/vehicles/{id}` gövdesi (`UserVehicleUpdate`). Yalnızca dolu alanlar JSON'a yazılır ve yalnızca onlar
/// değişir. `nickname` boş dizgeyse takma ad kaldırılır. `is_default` yalnızca `true` gönderilir: araç varsayılan
/// olur, diğerleri varsayılan olmaktan çıkar. `consumption_multiplier` arayüzde kullanılmadığı için gönderilmez.
struct UserVehicleUpdateDTO: Codable, Equatable {
    var nickname: String?
    var colorHex: String?
    var batteryHealthPercent: Int?
    var isDefault: Bool?
    var activeProfileID: String?

    init(update: VehicleUpdate) {
        nickname = update.nickname
        colorHex = update.colorHex
        batteryHealthPercent = update.batteryHealthPercent
    }

    init(activeProfileID: DrivingProfile.ID) {
        self.activeProfileID = activeProfileID.rawValue
    }

    /// Aracı varsayılan yapan istek: `{"is_default": true}`.
    static let makeDefault: UserVehicleUpdateDTO = {
        var request = UserVehicleUpdateDTO(update: VehicleUpdate())
        request.isDefault = true
        return request
    }()

    enum CodingKeys: String, CodingKey {
        case nickname
        case colorHex = "color_hex"
        case batteryHealthPercent = "battery_health_percent"
        case isDefault = "is_default"
        case activeProfileID = "active_profile_id"
    }
}

/// `POST /me/vehicles/{id}/driving-profiles` ve `PUT …/driving-profiles/{profileId}` gövdesi (`DrivingProfileInput`).
/// Eklemede üç alan da zorunludur; güncellemede de üçü gönderilir (taslak profilin tamamıdır).
struct DrivingProfileInputDTO: Codable, Equatable {
    let name: String
    let consumptionKwhPer100Km: Double
    let maxSpeedKmh: Int

    init(draft: DrivingProfileDraft) {
        name = draft.name
        consumptionKwhPer100Km = draft.consumptionKwhPer100Km
        maxSpeedKmh = draft.maxSpeedKmh
    }

    enum CodingKeys: String, CodingKey {
        case name
        case consumptionKwhPer100Km = "consumption_kwh_per_100km"
        case maxSpeedKmh = "max_speed_kmh"
    }
}
