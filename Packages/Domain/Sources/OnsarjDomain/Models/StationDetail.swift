import Foundation

/// Bir istasyonun detayı (`GET /stations/{id}`): haritadaki özetin (`Station`) üstüne adres, erişim, üniteler,
/// puan ve kaynak bilgisi.
///
/// Backend'in henüz vermediği bölümler (çalışma saatleri, tarifeler, olanaklar, son şarj, son bildirimler) isteğe
/// bağlıdır; `nil` olan bölüm ekranda çizilmez.
public struct StationDetail: Sendable, Hashable {
    public let station: Station
    /// Sokak adresi; bilinmiyorsa `nil`.
    public let address: String?
    public let city: String?
    public let access: StationAccess
    /// İstasyonu işleten şirket; ağdan (`Station.network`) farklı olabilir.
    public let operatorName: String?
    /// Yenilenebilir enerji kullanılıyor mu; bilinmiyorsa `nil`.
    public let greenEnergy: Bool?
    /// İstasyondaki en yüksek güç (kW); bilinmiyorsa `nil`.
    public let maxPowerKw: Double?
    public let units: [StationUnit]
    /// Kullanıcı puanı; henüz değerlendirme yoksa `nil`.
    public let rating: RatingSummary?
    /// Kullanıcının kendi puanı (1–5); vermediyse `nil`.
    public let myRating: Int?
    public let isFavorite: Bool
    /// Verinin kaynağının gösterilmesi gereken atıf metni.
    public let attribution: String?
    /// Kaydın kaynakta son doğrulandığı an.
    public let lastVerifiedAt: Date?
    public let openingHours: OpeningHours?
    /// Sürücünün sorunsuz bildirdiği son şarjın saati (saat başına yuvarlı); bilinmiyorsa `nil`.
    public let lastSuccessfulChargeAt: Date?
    /// Bu uygulamayla son tamamlanan şarjın saati (saat başına yuvarlı; şarjın başarılı olduğunu söylemez).
    public let lastChargedAt: Date?
    /// Son 7 gündeki sorun bildirimlerinin özeti; yoksa `nil`.
    public let recentReports: RecentStationReports?
    public let tariffs: [Tariff]?
    public let amenities: [Amenity]?

    public init(
        station: Station,
        address: String?,
        city: String?,
        access: StationAccess,
        operatorName: String?,
        greenEnergy: Bool?,
        maxPowerKw: Double?,
        units: [StationUnit],
        rating: RatingSummary?,
        myRating: Int?,
        isFavorite: Bool,
        attribution: String?,
        lastVerifiedAt: Date?,
        openingHours: OpeningHours? = nil,
        lastSuccessfulChargeAt: Date? = nil,
        lastChargedAt: Date? = nil,
        recentReports: RecentStationReports? = nil,
        tariffs: [Tariff]? = nil,
        amenities: [Amenity]? = nil
    ) {
        self.station = station
        self.address = address
        self.city = city
        self.access = access
        self.operatorName = operatorName
        self.greenEnergy = greenEnergy
        self.maxPowerKw = maxPowerKw
        self.units = units
        self.rating = rating
        self.myRating = myRating
        self.isFavorite = isFavorite
        self.attribution = attribution
        self.lastVerifiedAt = lastVerifiedAt
        self.openingHours = openingHours
        self.lastSuccessfulChargeAt = lastSuccessfulChargeAt
        self.lastChargedAt = lastChargedAt
        self.recentReports = recentReports
        self.tariffs = tariffs
        self.amenities = amenities
    }

    /// Konnektörler tür ve güce göre gruplu (`[StationUnit].connectorGroups`).
    public var connectorGroups: [ConnectorGroup] { units.connectorGroups }

    /// En yüksek güce göre hız sınıfı.
    public var speed: ChargingSpeed? { maxPowerKw.map(ChargingSpeed.init(powerKw:)) }

    /// Ünite sayısı.
    public var unitCount: Int { units.count }

    /// Boş ünite sayısı; hiçbir ünitenin durumu bilinmiyorsa `nil`.
    public var availableUnitCount: Int? { units.availableCount }

    /// Ünitelere göre müsaitlik: en az biri boş → müsait, hiçbiri → müsait değil, bilinmiyor → gri.
    public var availability: StationAvailability {
        StationAvailability(availableUnits: availableUnitCount)
    }

    /// "Adres, Şehir"; ikisi de yoksa `nil`. Şehir adreste zaten geçiyorsa tekrarlanmaz.
    public var fullAddress: String? {
        switch (address, city) {
        case (let address?, let city?):
            address.localizedCaseInsensitiveContains(city) ? address : "\(address), \(city)"
        case (let address?, nil): address
        case (nil, let city?): city
        case (nil, nil): nil
        }
    }
}

/// İstasyonu kimlerin kullanabildiği.
public enum StationAccess: Sendable, Hashable {
    /// Tüm elektrikli araçlara açık.
    case `public`
    /// Kısıtlı (ör. yalnızca müşterilere); ayrıntı backend'de yok.
    case restricted
    /// Bilinmiyor; ekranda satır çizilmez.
    case unknown
}

/// Kullanıcı puanlarının özeti.
public struct RatingSummary: Sendable, Hashable {
    /// 1–5 arası ortalama.
    public let average: Double
    public let count: Int

    public init(average: Double, count: Int) {
        self.average = average
        self.count = count
    }
}
