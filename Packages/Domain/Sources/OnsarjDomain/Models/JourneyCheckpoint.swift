import Foundation

/// Navigasyon sırasında bildirilen konum (sıra numarası olmadan). Sıra numarasını yolculuk deposu verir.
public struct JourneyPosition: Sendable, Hashable {
    public let coordinate: GeoCoordinate
    /// Konumun yatay doğruluğu, metre; bilinmiyorsa `nil`.
    public let horizontalAccuracyMeters: Double?
    /// Biliniyorsa güncel batarya seviyesi.
    public let battery: BatteryLevel?
    public let recordedAt: Date

    public init(
        coordinate: GeoCoordinate,
        horizontalAccuracyMeters: Double?,
        battery: BatteryLevel?,
        recordedAt: Date
    ) {
        self.coordinate = coordinate
        self.horizontalAccuracyMeters = horizontalAccuracyMeters
        self.battery = battery
        self.recordedAt = recordedAt
    }
}

/// Sunucuya bildirilmiş konum. `sequence` cihazda artan sayaçtır; sunucu eski sıra numaralı kaydı yok sayar.
public struct JourneyCheckpoint: Sendable, Hashable {
    public let sequence: Int64
    public let position: JourneyPosition

    public init(sequence: Int64, position: JourneyPosition) {
        self.sequence = sequence
        self.position = position
    }
}
