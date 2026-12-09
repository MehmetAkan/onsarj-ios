/// Plan yanıtı: `{"plans": [ ... ]}`, en çok üç alternatif; ilki önerilen plan. Alanlar isteğe bağlı çözülür;
/// eksik alan eşlemede (`RoutePlanMapper`) yakalanır.
struct RoutePlanResponseDTO: Codable {
    let plans: [RoutePlanDTO]?
}

/// Bir alternatif.
struct RoutePlanDTO: Codable {
    let id: String?
    /// `recommended`, `fastest`, `fewest_stops`; tanınmayan değer istemcide etiketsizdir.
    let label: String?
    let totalDurationMinutes: Int?
    let drivingMinutes: Int?
    let chargingMinutes: Int?
    let distanceKm: Double?
    let energyKwh: Double?
    /// Önerilen plana göre süre farkı, dakika; önerilen planda `null`.
    let deltaMinutes: Int?
    /// `energy_saving`, `fewer_stops`, `faster`; yoksa veya tanınmıyorsa istemcide `nil`.
    let advantage: String?
    let geometry: LineStringDTO?
    let stops: [RoutePlanStopDTO]?
}

/// Bir durak. `type`: `origin`, `waypoint`, `charge`, `destination`.
struct RoutePlanStopDTO: Codable {
    static let originType = "origin"
    static let waypointType = "waypoint"
    static let chargeType = "charge"
    static let destinationType = "destination"

    let id: String?
    let type: String?
    /// `waypoint` ve `destination` duraklarında istekteki noktanın sırası (`points` dizisinde).
    let pointIndex: Int?
    /// `charge` durağında istasyonun özeti (`GET /stations` kaydıyla aynı biçim).
    let station: PlanStationDTO?
    let coordinate: RouteCoordinateDTO?
    let arrivalTime: String?
    let departureTime: String?
    let arrivalBatteryPercent: Int?
    let departureBatteryPercent: Int?
    /// `charge` durağında şarj bilgisi; diğerlerinde `null`.
    let charge: PlanChargeDTO?
    /// Sonraki durağa kadar olan yol; hedefte `null`.
    let legToNext: RouteLegDTO?
}

/// Şarj durağının istasyonu: `stations.md`'deki istasyon kaydıyla aynı alanlar.
struct PlanStationDTO: Codable {
    struct Network: Codable {
        let id: String?
        let name: String?
        let logoUrl: String?
    }

    let id: String?
    let name: String?
    let network: Network?
    let coordinate: RouteCoordinateDTO?
    /// `available | partial | unavailable | unknown`; tanınmayan değer `unknown` sayılır.
    let availability: String?
}

struct PlanChargeDTO: Codable {
    struct Rating: Codable {
        let average: Double?
        let count: Int?
    }

    let chargeMinutes: Int?
    let chargerPowerKw: Double?
    let availableCount: Int?
    let totalCount: Int?
    /// `stations.md`'deki olanak değerleri; tanınmayan değer atlanır.
    let amenities: [String]?
    let rating: Rating?
}

struct RouteLegDTO: Codable {
    let durationMinutes: Int?
    let distanceKm: Double?
}
