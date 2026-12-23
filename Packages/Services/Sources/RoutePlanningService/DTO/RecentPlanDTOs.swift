// Şemalar: `RecentPlan`, `GET /me/recent-plans` yanıtı (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import Foundation

/// `RecentPlan`: son planın girdisi ve son hesabının özeti. Alanlar isteğe bağlı çözülür; eksik zorunlu alan eşlemede
/// satırı geçersiz kılar.
struct RecentPlanDTO: Codable, Equatable {
    let planID: String?
    let origin: WaypointDTO?
    let destination: WaypointDTO?
    let via: [WaypointDTO]?
    let userVehicleID: String?
    let drivingProfileID: String?
    let startSocFraction: Double?
    let distanceM: Double?
    let totalDurationS: Double?
    let chargeStopCount: Int?
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
        case origin, destination, via
        case planID = "plan_id"
        case userVehicleID = "user_vehicle_id"
        case drivingProfileID = "driving_profile_id"
        case startSocFraction = "start_soc_fraction"
        case distanceM = "distance_m"
        case totalDurationS = "total_duration_s"
        case chargeStopCount = "charge_stop_count"
        case createdAt = "created_at"
    }
}

/// `GET /me/recent-plans` yanıtı.
struct RecentPlanListDTO: Codable, Equatable {
    let plans: [RecentPlanDTO]?
}
