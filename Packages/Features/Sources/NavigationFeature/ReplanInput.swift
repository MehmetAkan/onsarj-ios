import Foundation
import OnsarjDomain

/// Yeniden planın girdileri plandan ve navigasyonun durumundan hesaplanır.
///
/// **Batarya:** araçtan canlı veri alınmadığı için planın tahmini kullanılır. Bulunulan bacakta (önceki duraktan
/// sıradakine) batarya, gidilen yolla doğru orantılı olarak önceki durağın çıkış bataryasından sıradaki durağın varış
/// bataryasına iner. Şarj durağında sürücünün onayladığı değer kullanılır.
enum ReplanInput {
    /// Bulunulan bacaktaki tahmini batarya.
    /// - Parameters:
    ///   - stops: Planın durakları (başlangıç dahil).
    ///   - nextStopIndex: Sıradaki durak, başlangıç hariç sırayla (`NavigationStatus.nextStopIndex`).
    ///   - distanceToNextStopMeters: Sıradaki durağa kalan yol; bilinmiyorsa bacağın başı sayılır.
    static func estimatedBattery(
        stops: [RoutePlanStop], nextStopIndex: Int, distanceToNextStopMeters: Double?
    ) -> BatteryLevel? {
        let previousIndex = nextStopIndex
        guard stops.indices.contains(previousIndex + 1),
            let departure = stops[previousIndex].departureBatteryPercent,
            let arrival = stops[previousIndex + 1].arrivalBatteryPercent
        else { return nil }
        let legMeters = (stops[previousIndex].legToNext?.distanceKm ?? 0) * 1000
        let travelled: Double
        if let remaining = distanceToNextStopMeters, legMeters > 0 {
            travelled = min(1, max(0, 1 - remaining / legMeters))
        } else {
            travelled = 0
        }
        let percent = Double(departure) + Double(arrival - departure) * travelled
        return BatteryLevel(percent: Int(percent.rounded()))
    }

    /// Henüz geçilmemiş kullanıcı ara noktaları (şarj durakları değil), sırayla.
    /// - Parameters:
    ///   - fromStop: Sıradaki durak, başlangıç hariç sırayla; o durak ve sonrası geçilmemiştir.
    ///   - excluded: Listeye alınmayan durak, başlangıç hariç sırayla ("Rotadan çıkar").
    static func remainingWaypoints(
        stops: [RoutePlanStop], fromStop: Int, excluding excluded: Int? = nil
    ) -> [JourneyReplanRequest.Waypoint] {
        var waypoints: [JourneyReplanRequest.Waypoint] = []
        for (index, stop) in stops.dropFirst().enumerated() where index >= fromStop && index != excluded {
            guard case .waypoint(let point) = stop.kind else { continue }
            waypoints.append(JourneyReplanRequest.Waypoint(coordinate: stop.coordinate, name: point.displayName))
        }
        return waypoints
    }
}
