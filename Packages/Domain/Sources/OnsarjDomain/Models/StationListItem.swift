import Foundation

/// Yakındaki istasyonlar listesinde bir satır (`GET /stations/nearby`): haritadaki özetin (`Station`) üstüne
/// güç, ünite sayısı ve sorgunun merkezine uzaklık.
///
/// Backend'in henüz vermediği olanaklar ve fotoğraf isteğe bağlıdır; `nil` ise kartta çizilmez.
public struct StationListItem: Sendable, Hashable, Identifiable {
    public let station: Station
    /// İstasyondaki en yüksek güç (kW); bilinmiyorsa `nil`.
    public let maxPowerKw: Double?
    /// Ünite sayısı.
    public let unitCount: Int
    /// Sorgunun merkezine uzaklık (m); bilinmiyorsa `nil`.
    public let distanceMeters: Double?
    public let amenities: [Amenity]?
    /// İstasyonun fotoğrafı; yoksa `nil`.
    public let photoURL: URL?

    public init(
        station: Station,
        maxPowerKw: Double?,
        unitCount: Int,
        distanceMeters: Double?,
        amenities: [Amenity]? = nil,
        photoURL: URL? = nil
    ) {
        self.station = station
        self.maxPowerKw = maxPowerKw
        self.unitCount = unitCount
        self.distanceMeters = distanceMeters
        self.amenities = amenities
        self.photoURL = photoURL
    }

    public var id: Station.ID { station.id }

    /// En yüksek güce göre hız sınıfı; güç bilinmiyorsa `nil`.
    public var speed: ChargingSpeed? { maxPowerKw.map(ChargingSpeed.init(powerKw:)) }

    /// Backend'in istasyon durumu; pinle aynı.
    public var availability: StationAvailability { station.availability }
}
