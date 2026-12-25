import Foundation

/// Arama geçmişinde ("Son arananlar") bir kayıt: tür, kimlik, ad, alt başlık ve satırda gösterilen özet (konum,
/// adres, ağ logosu, güç). İstasyona dokununca kimliğinden yeniden çözülür; yere dokununca kayıttaki konum kullanılır.
///
/// K-29 ek notu (proje sahibinin kararı, 2026-12-25): seçilen yerler de geçmişte tutulur. Kayıt yalnızca cihazda,
/// sayıca sınırlı, tek tek silinebilir ve çıkış ya da hesap silmede temizlenir.
public struct SearchHistoryEntry: Sendable, Hashable, Identifiable {
    /// Kaydın neyi gösterdiği.
    public enum Target: Sendable, Hashable {
        /// Bir şarj istasyonu; seçilince `StationRepository` ile yeniden çözülür.
        case station(Station.ID)
        /// Aramada seçilen bir yer; seçilince kayıttaki ad ve konumla rota noktası olur.
        case place(PlaceSuggestion.ID)
    }

    public let target: Target
    /// Gösterilen ad (istasyon ya da yer adı).
    public let title: String
    /// Adın yanındaki ikincil metin (istasyonun ağı, yerin adresi).
    public let subtitle: String?
    /// Konum; satırda kuş uçuşu uzaklık için, yerde rota noktası için. Eski istasyon kayıtlarında yok.
    public let coordinate: GeoCoordinate?
    /// Adres ("Sakarya Bulvarı, Kepez").
    public let address: String?
    /// İstasyonun ağının logosu.
    public let logoURL: URL?
    /// İstasyonun en yüksek gücü (kW); satırda hız şimşekleri.
    public let maxPowerKw: Double?

    public init(
        target: Target,
        title: String,
        subtitle: String?,
        coordinate: GeoCoordinate? = nil,
        address: String? = nil,
        logoURL: URL? = nil,
        maxPowerKw: Double? = nil
    ) {
        self.target = target
        self.title = title
        self.subtitle = subtitle
        self.coordinate = coordinate
        self.address = address
        self.logoURL = logoURL
        self.maxPowerKw = maxPowerKw
    }

    /// Aynı hedef geçmişte bir kez bulunur.
    public var id: Target { target }
}
