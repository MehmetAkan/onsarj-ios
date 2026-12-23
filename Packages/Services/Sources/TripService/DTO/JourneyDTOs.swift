// Şemalar: `Journey`, `JourneyListItem`, `Checkpoint`, `/journeys` gövdeleri (`Docs/Backend/onsarj-api.json`, K-10).
import Foundation

/// `Journey` ve `JourneyListItem` (liste satırı, `Journey` alanlarına plan özeti eklenmiş hali). Tarihler RFC 3339
/// (`APIJSON`). Alanlar isteğe bağlı çözülür; eksik zorunlu alan eşlemede kaydı geçersiz kılar. Cihazdaki önbellek de
/// bu biçimi saklar (`JourneyLocalStore`).
struct JourneyDTO: Codable, Equatable {
    let id: String?
    let state: String?
    let activePlanID: String?
    let pendingPlanID: String?
    let version: Int?
    let lastCheckpoint: CheckpointDTO?
    let createdAt: Date?
    let updatedAt: Date?
    let endedAt: Date?
    /// Bitiş nedeni (`completed`, `cancelled`, `replaced`, `abandoned`; bitmemişse `null`). `replaced` ve
    /// `abandoned`'da `state` `cancelled`'dır; istemci durumu `state`'ten okur. Tanınmayan değer hata sayılmaz.
    let endReason: String?
    let originName: String?
    let destinationName: String?
    let distanceM: Double?
    let totalDurationS: Double?
    let chargeStopCount: Int?

    enum CodingKeys: String, CodingKey {
        case id, state, version
        case activePlanID = "active_plan_id"
        case pendingPlanID = "pending_plan_id"
        case lastCheckpoint = "last_checkpoint"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case endedAt = "ended_at"
        case endReason = "end_reason"
        case originName = "origin_name"
        case destinationName = "destination_name"
        case distanceM = "distance_m"
        case totalDurationS = "total_duration_s"
        case chargeStopCount = "charge_stop_count"
    }
}

/// `GET /journeys` yanıtı.
struct JourneyListDTO: Codable, Equatable {
    let journeys: [JourneyDTO]?
}

/// `Checkpoint`: hem `POST /journeys/{id}/checkpoints` gövdesi hem `Journey.last_checkpoint`.
struct CheckpointDTO: Codable, Equatable {
    let sequence: Int64?
    let recordedAt: Date?
    let longitude: Double?
    let latitude: Double?
    let horizontalAccuracyM: Double?
    let socFraction: Double?

    enum CodingKeys: String, CodingKey {
        case sequence, longitude, latitude
        case recordedAt = "recorded_at"
        case horizontalAccuracyM = "horizontal_accuracy_m"
        case socFraction = "soc_fraction"
    }
}

/// `POST /journeys` ve `POST /journeys/{id}/applied-plan` gövdesi.
struct JourneyPlanBodyDTO: Codable, Equatable {
    let planID: String

    enum CodingKeys: String, CodingKey {
        case planID = "plan_id"
    }
}

/// `POST /journeys/{id}/actions` gövdesi. `station_id` yalnızca `finish_charging` ile gönderilir.
struct JourneyActionDTO: Codable, Equatable {
    let action: String
    let expectedVersion: Int?
    let stationID: String?

    enum CodingKeys: String, CodingKey {
        case action
        case expectedVersion = "expected_version"
        case stationID = "station_id"
    }
}
