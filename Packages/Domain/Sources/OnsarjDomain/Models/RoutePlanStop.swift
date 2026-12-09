import Foundation

/// Planın bir durağı: başlangıç, ara durak, şarj durağı veya hedef. Zaman çizelgesi (R3) ve navigasyon da bu
/// modeli kullanır.
public struct RoutePlanStop: Sendable, Hashable, Identifiable {
    /// Durağın plan içindeki kimliği.
    public struct ID: Sendable, Hashable {
        public let rawValue: String

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }
    }

    public enum Kind: Sendable, Hashable {
        /// Başlangıç noktası.
        case origin
        /// Kullanıcının eklediği ara durak.
        case waypoint(RoutePoint)
        /// Planın eklediği şarj durağı.
        case charge(Station)
        /// Hedef.
        case destination(RoutePoint)
    }

    public let id: ID
    public let kind: Kind
    public let coordinate: GeoCoordinate
    /// Durağa varış; başlangıçta `nil`.
    public let arrivalTime: Date?
    /// Duraktan ayrılış; hedefte `nil`.
    public let departureTime: Date?
    /// Varıştaki batarya yüzdesi; başlangıçta `nil`.
    public let arrivalBatteryPercent: Int?
    /// Ayrılıştaki batarya yüzdesi; hedefte `nil`.
    public let departureBatteryPercent: Int?
    /// Şarj durağının şarj bilgisi; yalnızca şarj durağında vardır (eşleme bunu denetler).
    public let charging: RoutePlanCharging?
    /// Sonraki durağa kadar olan yol; hedefte `nil`.
    public let legToNext: RouteLeg?

    public init(
        id: ID,
        kind: Kind,
        coordinate: GeoCoordinate,
        arrivalTime: Date?,
        departureTime: Date?,
        arrivalBatteryPercent: Int?,
        departureBatteryPercent: Int?,
        charging: RoutePlanCharging?,
        legToNext: RouteLeg?
    ) {
        self.id = id
        self.kind = kind
        self.coordinate = coordinate
        self.arrivalTime = arrivalTime
        self.departureTime = departureTime
        self.arrivalBatteryPercent = arrivalBatteryPercent
        self.departureBatteryPercent = departureBatteryPercent
        self.charging = charging
        self.legToNext = legToNext
    }

    /// Şarj durağı mı.
    public var isCharge: Bool {
        if case .charge = kind { true } else { false }
    }

    /// Şarj durağının istasyonu; diğer duraklarda `nil`.
    public var station: Station? {
        if case .charge(let station) = kind { station } else { nil }
    }
}

/// Şarj durağında şarjın kendisi: süre, güç ve istasyonun o andaki durumu. Tipler istasyon detayıyla aynıdır.
public struct RoutePlanCharging: Sendable, Hashable {
    /// Durakta şarj süresi, dakika.
    public let chargeMinutes: Int
    /// Planın kullandığı şarj cihazının gücü, kW.
    public let chargerPowerKw: Double
    /// Boş soket sayısı; canlı veri yoksa `nil`.
    public let availableCount: Int?
    public let totalCount: Int
    public let amenities: [Amenity]
    /// Kullanıcı puanı; değerlendirme yoksa `nil`.
    public let rating: RatingSummary?

    public init(
        chargeMinutes: Int,
        chargerPowerKw: Double,
        availableCount: Int?,
        totalCount: Int,
        amenities: [Amenity],
        rating: RatingSummary?
    ) {
        self.chargeMinutes = chargeMinutes
        self.chargerPowerKw = chargerPowerKw
        self.availableCount = availableCount
        self.totalCount = totalCount
        self.amenities = amenities
        self.rating = rating
    }

    /// Şarj cihazının gücüne göre hız sınıfı (1–3 şimşek).
    public var speed: ChargingSpeed {
        ChargingSpeed(powerKw: chargerPowerKw)
    }

    /// Soketlere göre müsaitlik; pinlerdeki ve detaydaki kuralla aynı.
    public var availability: StationAvailability {
        StationAvailability(available: availableCount, total: totalCount)
    }
}

/// İki durak arasındaki yol.
public struct RouteLeg: Sendable, Hashable {
    public let durationMinutes: Int
    public let distanceKm: Double

    public init(durationMinutes: Int, distanceKm: Double) {
        self.durationMinutes = durationMinutes
        self.distanceKm = distanceKm
    }
}
