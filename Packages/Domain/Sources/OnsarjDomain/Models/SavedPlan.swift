import Foundation

/// Kullanıcının adlandırıp kaydettiği plan. Sonuç değil girdi saklanır: noktalar, araç ve başlangıç yüzdesi.
/// Açıldığında plan güncel tercihlerle yeniden hesaplanır; özet alanları kayıt anındaki sonucundur.
public struct SavedPlan: Sendable, Hashable, Identifiable {
    /// Kaydın tip güvenli kimliği.
    public struct ID: Sendable, Hashable {
        public let rawValue: String

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }
    }

    /// Kayıtlı bir nokta: koordinat ve gösterim adı (kayıtta ad yoksa `nil`).
    public struct Point: Sendable, Hashable {
        public let name: String?
        public let coordinate: GeoCoordinate

        public init(name: String?, coordinate: GeoCoordinate) {
            self.name = name
            self.coordinate = coordinate
        }
    }

    /// Kayıt adının en çok uzunluğu (karakter).
    public static let maximumNameLength = 80

    public let id: ID
    public let name: String
    public let origin: Point
    /// Sırası korunan ara noktalar.
    public let via: [Point]
    public let destination: Point
    /// Kayıt anındaki garaj aracı; araç garajdan silinmiş olabilir.
    public let vehicleID: Vehicle.ID?
    /// Kayıt anındaki başlangıç yüzdesi.
    public let startBattery: BatteryLevel
    /// Kayıt anındaki sonucun özeti; uygun plan yoksa `nil`.
    public let distanceKm: Double?
    public let totalDurationMinutes: Int?
    public let chargeStopCount: Int?
    public let createdAt: Date

    public init(
        id: ID,
        name: String,
        origin: Point,
        via: [Point],
        destination: Point,
        vehicleID: Vehicle.ID?,
        startBattery: BatteryLevel,
        distanceKm: Double?,
        totalDurationMinutes: Int?,
        chargeStopCount: Int?,
        createdAt: Date
    ) {
        self.id = id
        self.name = name
        self.origin = origin
        self.via = via
        self.destination = destination
        self.vehicleID = vehicleID
        self.startBattery = startBattery
        self.distanceKm = distanceKm
        self.totalDurationMinutes = totalDurationMinutes
        self.chargeStopCount = chargeStopCount
        self.createdAt = createdAt
    }

    /// Noktalar sırayla: başlangıç, ara noktalar, hedef.
    public var points: [Point] {
        [origin] + via + [destination]
    }

    /// Kaydedilebilir ad: baştaki ve sondaki boşluklar atılır; boşsa ya da `maximumNameLength`'i aşıyorsa `nil`.
    public static func validName(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= maximumNameLength else { return nil }
        return trimmed
    }
}
