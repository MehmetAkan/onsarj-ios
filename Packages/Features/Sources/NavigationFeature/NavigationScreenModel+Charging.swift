import Foundation
import OnsarjDomain

/// Navigasyonun "Şarj" sayfasındaki bir durak: planın henüz varılmamış bir şarj durağı.
struct ChargeStopItem: Identifiable, Equatable {
    let id: RoutePlanStop.ID
    /// Ağın adı; ağ bilinmiyorsa istasyonun adı.
    let title: String
    /// Ağ adı başlıktaysa istasyonun adı.
    let subtitle: String?
    let coordinate: GeoCoordinate
    /// Tahmini varış: planın saati, sıradaki durağa canlı kalan süreye göre kaydırılmış.
    let arrival: Date?
    let arrivalBatteryPercent: Int?
    let chargeMinutes: Int?
    let chargerPowerKw: Double?
    /// Kalan şarj duraklarının ilki mi.
    let isNext: Bool
}

/// **Şarj** (alt menü): kalan şarj durakları ve haritada durağa odak. Varış saatleri planın saatleridir, sıradaki
/// durağa SDK'nın kalan süresine (trafik dahil) göre kaydırılır; böylece yoldaki gecikme sonraki duraklara da yansır.
extension NavigationScreenModel {
    /// Henüz varılmamış şarj durakları, rotadaki sırayla.
    func remainingChargeStops(now: Date = .now) -> [ChargeStopItem] {
        let status = session.status
        let next = status.nextStopIndex
        let shift = Self.arrivalShift(
            plannedArrival: stops[safe: next]?.arrivalTime, timeToNextStop: status.timeToNextStop, now: now)
        return Self.chargeStopItems(stops: stops, from: next, arrivalShift: shift)
    }

    /// `from` sırasından (dahil) sonraki şarj durakları; varış saatleri `arrivalShift` kadar kaydırılır.
    static func chargeStopItems(stops: [RoutePlanStop], from next: Int, arrivalShift: TimeInterval) -> [ChargeStopItem]
    {
        let remaining = stops.indices.filter { $0 >= next && stops[$0].isCharge }
        return remaining.compactMap { index in
            let stop = stops[index]
            guard let station = stop.station else { return nil }
            let network = station.network?.name
            return ChargeStopItem(
                id: stop.id,
                title: network ?? station.name,
                subtitle: network == nil ? nil : station.name,
                coordinate: stop.coordinate,
                arrival: stop.arrivalTime.map { $0.addingTimeInterval(arrivalShift) },
                arrivalBatteryPercent: stop.arrivalBatteryPercent,
                chargeMinutes: stop.charging?.chargeMinutes,
                chargerPowerKw: stop.charging?.chargerPowerKw,
                isNext: index == remaining.first
            )
        }
    }

    /// Durak seçildi: harita durağa odaklanır; konuma dönüş düğmesi takibe döndürür.
    func focusChargeStop(_ item: ChargeStopItem) {
        camera.focus(on: item.coordinate)
    }

    /// Planın saatleriyle canlı varış arasındaki fark; canlı süre ya da planın saati yoksa sıfır.
    static func arrivalShift(plannedArrival: Date?, timeToNextStop: TimeInterval?, now: Date) -> TimeInterval {
        guard let plannedArrival, let timeToNextStop else { return 0 }
        return now.addingTimeInterval(timeToNextStop).timeIntervalSince(plannedArrival)
    }
}
