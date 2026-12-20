import Foundation
import Localization
import OnsarjDomain

extension SavedPlan {
    /// Başlangıç kayıtta adsız mı: plan "Benim konumum"dan kaydedilmiş demektir.
    public var startsAtCurrentLocation: Bool {
        origin.name == nil
    }

    /// Kaydın noktalarıyla rota taslağı (Hedefler bununla açılır). Adsız başlangıç "Benim konumum" olur: plan
    /// kullanıcının o anki konumundan hesaplanır. Diğer noktalar kayıttaki koordinatıyla birer yerdir; adsız olan
    /// "Kayıtlı konum" adını alır.
    public var routeDraft: RouteDraft? {
        let unnamed = SavedText.localized("saved.plans.unnamedPoint")
        let place = { (point: Point) in
            RoutePoint(kind: .place(name: point.name ?? unnamed, subtitle: nil, coordinate: point.coordinate))
        }
        let start = startsAtCurrentLocation ? RoutePoint(kind: .currentLocation) : place(origin)
        return RouteDraft(points: [start] + (via + [destination]).map(place))
    }
}
