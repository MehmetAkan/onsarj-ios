// Şemalar: `PlanConstraints`, `StationReplacement` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import OnsarjDomain

/// Plan isteğindeki `constraints`: kullanıcının bu yolculuktaki durak kısıtları ("Durağı düzenle"); hepsi sert
/// kısıttır. Kümeler kararlı olsun diye kimliğe göre sıralı yazılır. Kısıt yoksa da gönderilir (boş listeler,
/// `same_side_only: false`).
struct PlanConstraintsDTO: Codable, Equatable {
    struct Replacement: Codable, Equatable {
        let originalStationID: String
        let replacementStationID: String

        enum CodingKeys: String, CodingKey {
            case originalStationID = "original_station_id"
            case replacementStationID = "replacement_station_id"
        }
    }

    let replaceStations: [Replacement]
    let avoidStationIDs: [String]
    let pinnedStationIDs: [String]
    /// İstasyon kimliği → durakta en az kalınacak süre (saniye, kurulum dahil).
    let minStopDurationS: [String: Int]
    /// İstasyon kimliği → duraktan ayrılış seviyesi (0…1).
    let departSocFraction: [String: Double]
    let sameSideOnly: Bool

    enum CodingKeys: String, CodingKey {
        case replaceStations = "replace_stations"
        case avoidStationIDs = "avoid_station_ids"
        case pinnedStationIDs = "pinned_station_ids"
        case minStopDurationS = "min_stop_duration_s"
        case departSocFraction = "depart_soc_fraction"
        case sameSideOnly = "same_side_only"
    }

    init(
        replaceStations: [Replacement],
        avoidStationIDs: [String],
        pinnedStationIDs: [String],
        minStopDurationS: [String: Int],
        departSocFraction: [String: Double],
        sameSideOnly: Bool
    ) {
        self.replaceStations = replaceStations
        self.avoidStationIDs = avoidStationIDs
        self.pinnedStationIDs = pinnedStationIDs
        self.minStopDurationS = minStopDurationS
        self.departSocFraction = departSocFraction
        self.sameSideOnly = sameSideOnly
    }

    /// Dakikalar saniyeye, yüzdeler 0…1 kesrine çevrilir.
    init(_ constraints: RoutePlanConstraints) {
        self.init(
            replaceStations: constraints.replacedStops.map {
                Replacement(
                    originalStationID: $0.originalStationID.rawValue,
                    replacementStationID: $0.replacementStationID.rawValue)
            },
            avoidStationIDs: constraints.avoidedStationIDs.map(\.rawValue).sorted(),
            pinnedStationIDs: constraints.pinnedStationIDs.map(\.rawValue).sorted(),
            minStopDurationS: Dictionary(
                uniqueKeysWithValues: constraints.minimumStopMinutes.map { ($0.key.rawValue, $0.value * 60) }),
            departSocFraction: Dictionary(
                uniqueKeysWithValues: constraints.departureTargetPercent.map {
                    ($0.key.rawValue, Double($0.value) / 100)
                }),
            sameSideOnly: constraints.sameSideOnly
        )
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        replaceStations = try container.decodeIfPresent([Replacement].self, forKey: .replaceStations) ?? []
        avoidStationIDs = try container.decodeIfPresent([String].self, forKey: .avoidStationIDs) ?? []
        pinnedStationIDs = try container.decodeIfPresent([String].self, forKey: .pinnedStationIDs) ?? []
        minStopDurationS = try container.decodeIfPresent([String: Int].self, forKey: .minStopDurationS) ?? [:]
        departSocFraction = try container.decodeIfPresent([String: Double].self, forKey: .departSocFraction) ?? [:]
        sameSideOnly = try container.decodeIfPresent(Bool.self, forKey: .sameSideOnly) ?? false
    }
}
