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
        RouteDraft.fromStored(origin: origin, via: via, destination: destination)
    }
}

extension RecentPlan {
    /// Satırın noktalarıyla rota taslağı; kayıtlı plandaki kurallarla (`SavedPlan.routeDraft`). Plan açılınca
    /// `POST /plans` ile güncel araç ve tercihlerle yeniden hesaplanır.
    public var routeDraft: RouteDraft? {
        RouteDraft.fromStored(origin: origin, via: via, destination: destination)
    }
}

extension RouteDraft {
    /// Saklanan noktalardan taslak: adsız başlangıç "Benim konumum", adsız diğer noktalar "Kayıtlı konum".
    static func fromStored(
        origin: SavedPlan.Point, via: [SavedPlan.Point], destination: SavedPlan.Point
    ) -> RouteDraft? {
        let unnamed = SavedText.localized("saved.plans.unnamedPoint")
        let place = { (point: SavedPlan.Point) in
            RoutePoint(kind: .place(name: point.name ?? unnamed, subtitle: nil, coordinate: point.coordinate))
        }
        let start = origin.name == nil ? RoutePoint(kind: .currentLocation) : place(origin)
        return RouteDraft(points: [start] + (via + [destination]).map(place))
    }
}
