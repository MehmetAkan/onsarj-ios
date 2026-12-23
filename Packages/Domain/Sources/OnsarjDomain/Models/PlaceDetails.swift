import Foundation

/// Haritada dokunulan yerin ayrıntısı (`GET /places/details`): fotoğraf, puan, çalışma saati, telefon ve web sitesi.
///
/// Geçici içeriktir: cihazda saklanmaz, önbelleğe alınmaz; yer her açıldığında yeniden istenir. `attributions` ve her
/// fotoğrafın `attribution` metni içerikle birlikte gösterilmek zorundadır (sağlayıcı lisansı).
public struct PlaceDetails: Sendable, Hashable {
    public let name: String
    public let address: String?
    /// Aranabilir biçimde, boşluksuz numara.
    public let phone: String?
    /// Yalnızca http veya https adresi.
    public let website: URL?
    public let hours: PlaceHours?
    /// Ortalama puan (0–5). Oy sayısı kaynaklardan gelmediği için tutulmaz.
    public let rating: Double?
    public let photos: [PlacePhoto]
    public let attributions: [PlaceAttribution]

    public init(
        name: String,
        address: String?,
        phone: String?,
        website: URL?,
        hours: PlaceHours?,
        rating: Double?,
        photos: [PlacePhoto],
        attributions: [PlaceAttribution]
    ) {
        self.name = name
        self.address = address
        self.phone = phone
        self.website = website
        self.hours = hours
        self.rating = rating
        self.photos = photos
        self.attributions = attributions
    }

    /// Gösterilecek bir bilgi var mı; yoksa kart kısa kalır.
    public var hasContent: Bool {
        address != nil || phone != nil || website != nil || hours != nil || rating != nil || !photos.isEmpty
    }
}

/// Yerin bir fotoğrafı. Yüklenemeyen fotoğraf sessizce atlanır.
public struct PlacePhoto: Sendable, Hashable {
    public let url: URL
    /// Yazar ve lisans; fotoğrafla birlikte gösterilir.
    public let attribution: String

    public init(url: URL, attribution: String) {
        self.url = url
        self.attribution = attribution
    }
}

/// İçerikle birlikte gösterilmesi zorunlu kaynak atfı.
public struct PlaceAttribution: Sendable, Hashable {
    public let text: String
    public let url: URL?

    public init(text: String, url: URL?) {
        self.text = text
        self.url = url
    }
}

/// Yerin çalışma saatleri. Saat dilimi verilmediği için yalnızca sunucunun hesapladığı "şu an açık" bilgisi ve haftalık
/// liste gösterilir; istemci açık/kapalı hesaplamaz.
public struct PlaceHours: Sendable, Hashable {
    public let isAlwaysOpen: Bool
    /// Şu an açık mı; sunucu metni çözümleyemediyse `nil`.
    public let isOpenNow: Bool?
    /// Haftanın her günü (pazartesiden pazara) ve o günün aralıkları; boş aralık listesi o gün kapalı demektir.
    /// Metin çözümlenemediyse `nil`, o zaman `text` gösterilir.
    public let weekly: [PlaceDayHours]?
    /// Kaynaktaki ham metin (OSM `opening_hours` sözdizimi).
    public let text: String
    /// Saatlerin kaynağı; gösterilir.
    public let attribution: String?

    public init(isAlwaysOpen: Bool, isOpenNow: Bool?, weekly: [PlaceDayHours]?, text: String, attribution: String?) {
        self.isAlwaysOpen = isAlwaysOpen
        self.isOpenNow = isOpenNow
        self.weekly = weekly
        self.text = text
        self.attribution = attribution
    }
}

/// Bir günün çalışma aralıkları. Kapanış açılıştan önceyse aralık ertesi güne sarkar.
public struct PlaceDayHours: Sendable, Hashable {
    public let day: Weekday
    public let intervals: [OpeningSpan]

    public init(day: Weekday, intervals: [OpeningSpan]) {
        self.day = day
        self.intervals = intervals
    }
}

/// Açılış ve kapanış saati.
public struct OpeningSpan: Sendable, Hashable {
    public let opens: TimeOfDay
    public let closes: TimeOfDay

    public init(opens: TimeOfDay, closes: TimeOfDay) {
        self.opens = opens
        self.closes = closes
    }
}
