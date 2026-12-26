import DesignSystem
import OnsarjDomain

/// Haritada pinle gösterilen yer (yer türü aramasının sonucu); ana sayfa ve navigasyon haritası aynı tipi kullanır.
/// Dışarıya Mapbox tipi açılmaz (CLAUDE.md 5.3 kural 3); pin ve ad etiketi `MapPlaceLayer` tarafından stil
/// katmanıyla çizilir (5.4).
public struct MapPlace: Sendable, Hashable, Identifiable {
    public let id: String
    /// Pinin yanındaki etikette görünen ad.
    public let name: String
    public let coordinate: GeoCoordinate
    /// Pinin içindeki simge (yer türü).
    public let icon: AppIcon
    /// Öne çıkan yer (navigasyonda rotanın üzerinde); değilse pin ve etiket soluk çizilir ve etiket çakışmada geri
    /// planda kalır.
    public let isEmphasized: Bool

    public init(id: String, name: String, coordinate: GeoCoordinate, icon: AppIcon, isEmphasized: Bool = true) {
        self.id = id
        self.name = name
        self.coordinate = coordinate
        self.icon = icon
        self.isEmphasized = isEmphasized
    }
}
