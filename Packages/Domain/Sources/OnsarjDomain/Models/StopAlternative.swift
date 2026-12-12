/// Bir şarj durağının yerine geçebilecek istasyon ("Durağı düzenle"). Değerler backend tarafından, durağın
/// değiştirildiği plan yeniden hesaplanarak bulunur; **ulaşılamayan istasyon alternatif olarak dönmez**.
public struct StopAlternative: Sendable, Hashable, Identifiable {
    /// İstasyonun yola göre yanı.
    public enum RoadSide: Sendable, Hashable {
        /// Gidiş yönünde; yoldan çıkıp girmek yeter.
        case sameSide
        /// Karşı yönde; U dönüşü gerekir.
        case oppositeSide
        case unknown
    }

    /// Mevcut durağa göre yoldaki yeri.
    public enum PositionHint: Sendable, Hashable {
        case earlier
        case same
        case later
    }

    public let station: Station
    /// Planın kullanacağı şarj cihazının gücü, kW.
    public let maxPowerKw: Double
    /// Boş soket sayısı; canlı veri yoksa `nil`.
    public let availableCount: Int?
    public let totalCount: Int
    public let amenities: [Amenity]
    public let rating: RatingSummary?
    /// Değiştirilirse toplam yolculuk süresine etkisi (dk); eksi kısalır.
    public let tripDeltaMinutes: Int
    /// Rotadan sapma (dk), gidiş ve dönüş.
    public let detourMinutes: Int
    public let roadSide: RoadSide
    public let positionHint: PositionHint
    /// Bu istasyona varıştaki batarya yüzdesi.
    public let arrivalPercent: Int

    public init(
        station: Station,
        maxPowerKw: Double,
        availableCount: Int?,
        totalCount: Int,
        amenities: [Amenity],
        rating: RatingSummary?,
        tripDeltaMinutes: Int,
        detourMinutes: Int,
        roadSide: RoadSide,
        positionHint: PositionHint,
        arrivalPercent: Int
    ) {
        self.station = station
        self.maxPowerKw = maxPowerKw
        self.availableCount = availableCount
        self.totalCount = totalCount
        self.amenities = amenities
        self.rating = rating
        self.tripDeltaMinutes = tripDeltaMinutes
        self.detourMinutes = detourMinutes
        self.roadSide = roadSide
        self.positionHint = positionHint
        self.arrivalPercent = arrivalPercent
    }

    public var id: Station.ID { station.id }
}
