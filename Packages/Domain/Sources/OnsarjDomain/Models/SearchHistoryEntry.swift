/// Arama geçmişinde bir kayıt: yalnızca ad, alt başlık, tür ve kimlik; **koordinat saklanmaz**. Kayda
/// dokununca hedef kimliğinden yeniden çözülür.
///
/// K-29: Mapbox Search Box sonuçları saklanamaz; geçmişte yalnızca kendi backend'imizin istasyonları tutulur.
public struct SearchHistoryEntry: Sendable, Hashable, Identifiable {
    /// Kaydın neyi gösterdiği.
    public enum Target: Sendable, Hashable {
        /// Bir şarj istasyonu; seçilince `StationRepository` ile yeniden çözülür.
        case station(Station.ID)
    }

    public let target: Target
    /// Gösterilen ad (istasyon adı).
    public let title: String
    /// Adın yanındaki ikincil metin (istasyonun ağı).
    public let subtitle: String?

    public init(target: Target, title: String, subtitle: String?) {
        self.target = target
        self.title = title
        self.subtitle = subtitle
    }

    /// Aynı hedef geçmişte bir kez bulunur.
    public var id: Target { target }
}
