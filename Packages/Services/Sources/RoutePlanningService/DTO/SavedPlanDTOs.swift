// Şemalar: `SavedPlan`, `/me/saved-plans` gövdeleri (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import Foundation

/// `SavedPlan`: kayıtlı planın girdisi ve kayıt anındaki özeti. Alanlar isteğe bağlı çözülür; eksik zorunlu alan
/// eşlemede kaydı geçersiz kılar.
struct SavedPlanDTO: Codable, Equatable {
    let id: String?
    let name: String?
    let origin: WaypointDTO?
    let destination: WaypointDTO?
    let via: [WaypointDTO]?
    let userVehicleID: String?
    let startSocFraction: Double?
    let distanceM: Double?
    let totalDurationS: Double?
    let chargeStopCount: Int?
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
        case id, name, origin, destination, via
        case userVehicleID = "user_vehicle_id"
        case startSocFraction = "start_soc_fraction"
        case distanceM = "distance_m"
        case totalDurationS = "total_duration_s"
        case chargeStopCount = "charge_stop_count"
        case createdAt = "created_at"
    }
}

/// `GET /me/saved-plans` yanıtı.
struct SavedPlanListDTO: Codable, Equatable {
    let plans: [SavedPlanDTO]?
}

/// `POST /me/saved-plans` gövdesi.
struct SavedPlanCreateDTO: Codable, Equatable {
    let name: String
    let planID: String

    enum CodingKeys: String, CodingKey {
        case name
        case planID = "plan_id"
    }
}

/// `PATCH /me/saved-plans/{id}` gövdesi.
struct SavedPlanRenameDTO: Codable, Equatable {
    let name: String
}

/// `POST /me/saved-plans/{id}/plans` gövdesi: güncel araç ve başlangıç bataryası. Kayıtlı araç garajdan silinmişse
/// araç verilmeden `422` döner; istemci her zaman etkin aracı gönderir.
struct SavedPlanRunDTO: Codable, Equatable {
    let userVehicleID: String
    let startSocFraction: Double

    enum CodingKeys: String, CodingKey {
        case userVehicleID = "user_vehicle_id"
        case startSocFraction = "start_soc_fraction"
    }
}
