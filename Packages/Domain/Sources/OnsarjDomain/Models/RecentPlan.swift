import Foundation

/// Kullanıcının başlattığı son plan (`RecentPlan`). Liste backend'de tutulur, en çok 20 satırdır; aynı noktalarla
/// yapılan plan tek satırdır ve en son haliyle başa çıkar. Kimlik satırın son hesabının plan kimliğidir; plan 24 saat
/// sonra silinse de satır kalır. Açılınca plan aynı noktalarla, güncel araç ve tercihlerle yeniden hesaplanır.
public struct RecentPlan: Sendable, Hashable, Identifiable {
    /// Satırın bir noktası; kayıtlı planla aynı biçimdedir (ad yoksa `nil`).
    public typealias Point = SavedPlan.Point

    /// Satırın son hesabı.
    public let id: RoutePlan.ID
    public let origin: Point
    /// Sırası korunan ara noktalar.
    public let via: [Point]
    public let destination: Point
    /// Hesaptaki garaj aracı; katalog aracıysa `nil`.
    public let vehicleID: Vehicle.ID?
    public let startBattery: BatteryLevel
    /// Son hesabın özeti; hesap sürüyorsa ya da uygun plan yoksa `nil`.
    public let distanceKm: Double?
    public let totalDurationMinutes: Int?
    public let chargeStopCount: Int?
    public let createdAt: Date

    public init(
        id: RoutePlan.ID,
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
}
