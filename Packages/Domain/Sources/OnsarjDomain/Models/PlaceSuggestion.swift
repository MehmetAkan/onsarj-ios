/// Yer aramasında bir öneri: yalnızca gösterilecek metin ve kimlik, **koordinat yok**. Konum seçilince
/// `PlaceSearching.resolve(_:)` ile ayrıca alınır (K-29).
public struct PlaceSuggestion: Sendable, Hashable, Identifiable {
    /// Sağlayıcının yer kimliği (Mapbox Search Box'ta `mapbox_id`).
    public struct ID: Sendable, Hashable {
        public let rawValue: String

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }
    }

    public let id: ID
    /// Yerin adı ("Migros", "Gaziantep").
    public let title: String
    /// Adın altındaki adres veya bölge ("Konyaaltı, Antalya, Türkiye"); yoksa `nil`.
    public let subtitle: String?
    /// İşletme türü, sağlayıcının metniyle ("market"); işletme değilse `nil`.
    public let category: String?
    /// Arama merkezine uzaklık (km); merkez verilmediyse veya bilinmiyorsa `nil`.
    public let distanceKm: Double?

    public init(id: ID, title: String, subtitle: String?, category: String?, distanceKm: Double?) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.category = category
        self.distanceKm = distanceKm
    }
}
