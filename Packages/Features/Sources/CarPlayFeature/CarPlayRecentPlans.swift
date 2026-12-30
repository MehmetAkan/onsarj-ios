import Foundation
import OnsarjDomain

/// Araçtaki Son planlar listesinin tekrar ayıklaması. Backend aynı yolculuğun her hesabını ayrı kayıt olarak tutar;
/// araçta aynı satırın iki kez görünmesi sürücüyü yanıltır. Kayıtlar silinmez, yalnızca araçtaki liste ayıklanır.
///
/// Aynı yolculuk: aynı başlangıç, aynı ara noktalar (sırasıyla), aynı hedef ve aynı araç. Araç ya da duraklar farklıysa
/// ayrı satırdır. Adsız başlangıç "Benim konumum" sayılır (`routeDraft` ile aynı kural): konum her hesapta farklı olsa
/// da aynı satırdır. Koordinatlar yaklaşık 1 m'ye yuvarlanarak karşılaştırılır. Tekrarlardan en yenisi kalır; sıra
/// yeniden eskiye.
public enum CarPlayRecentPlans {
    public static func latestDistinct(_ plans: [RecentPlan]) -> [RecentPlan] {
        var seen = Set<Key>()
        return plans.sorted { $0.createdAt > $1.createdAt }.filter { seen.insert(Key($0)).inserted }
    }

    private struct Key: Hashable {
        let origin: Point?
        let via: [Point]
        let destination: Point
        let vehicleID: Vehicle.ID?

        init(_ plan: RecentPlan) {
            origin = plan.origin.name == nil ? nil : Point(plan.origin)
            via = plan.via.map(Point.init)
            destination = Point(plan.destination)
            vehicleID = plan.vehicleID
        }
    }

    private struct Point: Hashable {
        let name: String?
        let latitude: Int
        let longitude: Int

        /// 5 ondalık basamak: ~1 m.
        private static let precision = 100_000.0

        init(_ point: RecentPlan.Point) {
            name = point.name
            latitude = Int((point.coordinate.latitude * Self.precision).rounded())
            longitude = Int((point.coordinate.longitude * Self.precision).rounded())
        }
    }
}
