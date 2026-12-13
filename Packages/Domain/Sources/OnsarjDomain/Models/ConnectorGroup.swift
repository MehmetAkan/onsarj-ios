/// Bir istasyondaki aynı türden ve aynı güçteki konnektörlerin üniteleri.
public struct ConnectorGroup: Sendable, Hashable {
    public let type: ConnectorType
    /// Konnektörün en yüksek gücü (kW); backend bilmiyorsa `nil`.
    public let maxPowerKw: Double?
    /// Bu konnektörü taşıyan ünite sayısı.
    public let total: Int
    /// Bunlardan boş olanların sayısı; ünitelerin hepsinin durumu bilinmiyorsa `nil`.
    public let available: Int?

    public init(type: ConnectorType, maxPowerKw: Double?, total: Int, available: Int?) {
        self.type = type
        self.maxPowerKw = maxPowerKw
        self.total = total
        self.available = available
    }

    /// Rozetin rengi: en az bir boş ünite → müsait, hiç yok → müsait değil, durum bilinmiyor → gri.
    public var availability: StationAvailability {
        StationAvailability(availableUnits: available)
    }

    /// Güce göre hız sınıfı; güç bilinmiyorsa `nil`.
    public var speed: ChargingSpeed? { maxPowerKw.map(ChargingSpeed.init(powerKw:)) }
}
