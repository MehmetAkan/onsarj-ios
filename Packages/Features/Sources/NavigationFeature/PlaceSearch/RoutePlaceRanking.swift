import Foundation
import OnsarjDomain

/// Navigasyonda aranan bir yerin rotaya göre yeri.
struct RoutePlaceResult: Equatable, Identifiable {
    let place: NearbyPlace
    /// Yer kartında açılan nokta; kimliği sonuç boyunca aynı kalır (kartın ayrıntısı bu kimlikle eşleşir).
    let point: RoutePoint
    /// Araçtan yere rota boyunca mesafe (m), arama anında.
    let aheadMeters: Double
    /// Rotaya dik uzaklık (m).
    let offsetMeters: Double

    var id: String { place.id }

    /// Rotanın üzerinde mi (`RoutePlaceRanking.onRouteMeters` içinde).
    var isOnRoute: Bool { offsetMeters <= RoutePlaceRanking.onRouteMeters }
}

/// Aracın rotadaki yeri: rotanın çizgisi ve aracın baştan rota boyunca mesafesi.
struct RouteSnapshot: Equatable {
    let geometry: RouteGeometry
    let vehicleAlongMeters: Double

    /// Aracın rotadaki noktası.
    var vehicleCoordinate: GeoCoordinate? {
        geometry.coordinate(atMeters: vehicleAlongMeters)
    }
}

/// Arama sonuçlarının rotaya göre süzülmesi ve sıralanması.
///
/// - Aracın gerisinde kalan yer (`behindToleranceMeters`'tan fazla) çıkarılır; sürücü geri dönmez.
/// - Kalanlar araçtan uzaklığa göre (rota boyunca) yakından uzağa sıralanır.
/// - Rotaya `onRouteMeters` kadar yakın olan "rotanın üzerinde" sayılır ve öne çıkar; diğerleri soluk gösterilir.
///   Böylece rotanın üzerinde az sonuç olsa da harita boş kalmaz.
enum RoutePlaceRanking {
    /// Rotanın üzerinde sayılan en büyük dik uzaklık (m): yol kenarındaki tesis ve küçük bir sapma.
    static let onRouteMeters = 300.0
    /// İzdüşüm hatası ve aracın konum hatası için geride kalan yere tanınan pay (m).
    static let behindToleranceMeters = 50.0
    /// Arama noktası aracın bu kadar önündedir (m): sonuçlar önde kalan yola yoğunlaşır.
    static let searchLeadMeters = 2_000.0

    static func rank(_ places: [NearbyPlace], on snapshot: RouteSnapshot) -> [RoutePlaceResult] {
        places
            .compactMap { place -> RoutePlaceResult? in
                guard let location = snapshot.geometry.locate(place.coordinate) else { return nil }
                let ahead = location.alongMeters - snapshot.vehicleAlongMeters
                guard ahead >= -behindToleranceMeters else { return nil }
                return RoutePlaceResult(
                    place: place, point: place.routePoint, aheadMeters: max(ahead, 0),
                    offsetMeters: location.offsetMeters)
            }
            .sorted { $0.aheadMeters < $1.aheadMeters }
    }

    /// Sunucunun rotadaki sonuçları (`places-ahead`): sunucu geride kalanları ve rotadan uzakları zaten çıkarmıştır;
    /// mesafeler yanıttan gelir, sıra rota boyunca yakından uzağa.
    static func results(_ places: [PlaceAhead]) -> [RoutePlaceResult] {
        places
            .map {
                RoutePlaceResult(
                    place: $0.place, point: $0.place.routePoint, aheadMeters: $0.distanceAlongRouteMeters,
                    offsetMeters: $0.routeOffsetMeters)
            }
            .sorted { $0.aheadMeters < $1.aheadMeters }
    }

    /// Aramanın yapılacağı nokta: aracın `searchLeadMeters` önü (rota kısaysa hedef).
    static func searchCenter(on snapshot: RouteSnapshot) -> GeoCoordinate? {
        snapshot.geometry.coordinate(atMeters: snapshot.vehicleAlongMeters + searchLeadMeters)
    }
}
