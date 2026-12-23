import CoreLocation
import MapboxMaps
import OnsarjDomain

/// Mapbox Standard stilindeki yer simgelerine (hastane, müze, AVM…) dokunma.
///
/// Dokunulan yer, aramadan seçilen bir yer gibi `RoutePoint` olarak bildirilir: ad ve simgenin koordinatı.
/// Adı olmayan simge yok sayılır; dokunuş haritaya geçer.
///
/// **Öncelik:** Mapbox etkileşimleri çizim sırasına göre işler. İstasyon pinleri ve kümeleri yer simgelerinin
/// üstünde çizildiği için onlara dokunuş önce istasyona gider ve burada işlenmez. Yere dokunuş işlenince
/// haritanın genel dokunuşu (`onMapTapped`) çağrılmaz.
@MainActor
final class PlaceTapLayer {
    /// Dokunulan yer; işlendiyse `true` döner. `nil` ya da `false` ise dokunuş haritaya geçer.
    var onPlaceTapped: ((RoutePoint) -> Bool)?
    private var cancelable: AnyCancelable?

    init(map: MapboxMap) {
        cancelable = AnyCancelable(
            map.addInteraction(
                TapInteraction(.standardPoi) { [weak self] poi, _ in
                    guard let point = Self.routePoint(name: poi.name, coordinate: poi.coordinate) else { return false }
                    return self?.onPlaceTapped?(point) ?? false
                }
            ))
    }

    /// Simgenin adı ve konumundan yer noktası; ad boşsa `nil`.
    static func routePoint(name: String?, coordinate: CLLocationCoordinate2D) -> RoutePoint? {
        guard let name = name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { return nil }
        let location = GeoCoordinate(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return RoutePoint(kind: .place(name: name, subtitle: nil, coordinate: location))
    }
}
