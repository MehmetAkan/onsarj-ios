import DesignSystem
import OnsarjDomain

/// Navigasyon haritasında pinle gösterilen yer (yer araması sonucu). Dışarıya Mapbox tipi açılmaz (CLAUDE.md 5.3
/// kural 3); pin ve ad etiketi `NavigationPlaceLayer` tarafından stil katmanıyla çizilir (5.4).
public struct NavigationMapPlace: Sendable, Hashable, Identifiable {
    public let id: String
    /// Pinin yanındaki etikette görünen ad.
    public let name: String
    public let coordinate: GeoCoordinate
    /// Pinin içindeki simge (yer türü).
    public let icon: AppIcon
    /// Rotanın üzerinde mi; değilse pin ve etiket soluk çizilir ve etiket çakışmada geri planda kalır.
    public let isEmphasized: Bool

    public init(id: String, name: String, coordinate: GeoCoordinate, icon: AppIcon, isEmphasized: Bool) {
        self.id = id
        self.name = name
        self.coordinate = coordinate
        self.icon = icon
        self.isEmphasized = isEmphasized
    }
}
