import Foundation
import OnsarjDomain

/// Navigasyonun "Şarj" şeridindeki bir durak: planın henüz varılmamış bir şarj durağı.
struct ChargeStopItem: Identifiable, Equatable {
    let id: RoutePlanStop.ID
    /// İstasyonun adı.
    let name: String
    let coordinate: GeoCoordinate
    /// Tahmini varış: planın saati, sıradaki durağa canlı kalan süreye göre kaydırılmış.
    let arrival: Date?
    let arrivalBatteryPercent: Int?
}

/// **Şarj** (alt menü): kalan şarj durakları alt şeritte yana kaydırılan kartlardır (`ChargeStopsStrip`); seçili
/// durağa harita odaklanır. Şerit planı değiştirmez. Kapanınca (X, dokunulmadan geçen süre, karar bekleyen bir kart)
/// kamera sürücüyü izlemeye döner. Varış saatleri planın saatleridir, sıradaki durağa SDK'nın kalan süresine (trafik
/// dahil) göre kaydırılır; böylece yoldaki gecikme sonraki duraklara da yansır.
extension NavigationScreenModel {
    /// Şeridi açar; sıradaki şarj durağı seçili gelir ve harita ona odaklanır.
    func showChargeStops(now: Date = .now) {
        chargeStops.open(remainingChargeStops(now: now)) { [weak self] in self?.closeChargeStops() }
        if let item = chargeStops.selected { camera.focus(on: item.coordinate) }
    }

    /// Kaydırılan kart: harita o durağa odaklanır.
    func selectChargeStop(_ id: RoutePlanStop.ID) {
        if let item = chargeStops.select(id) { camera.focus(on: item.coordinate) }
    }

    /// Şerit kapanır, kamera takibe döner.
    func closeChargeStops() {
        guard chargeStops.isOpen else { return }
        chargeStops.close()
        camera.recenter()
    }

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
        stops.indices.filter { $0 >= next && stops[$0].isCharge }
            .compactMap { index in
                let stop = stops[index]
                guard let station = stop.station else { return nil }
                return ChargeStopItem(
                    id: stop.id, name: station.name, coordinate: stop.coordinate,
                    arrival: stop.arrivalTime.map { $0.addingTimeInterval(arrivalShift) },
                    arrivalBatteryPercent: stop.arrivalBatteryPercent)
            }
    }

    /// Planın saatleriyle canlı varış arasındaki fark; canlı süre ya da planın saati yoksa sıfır.
    static func arrivalShift(plannedArrival: Date?, timeToNextStop: TimeInterval?, now: Date) -> TimeInterval {
        guard let plannedArrival, let timeToNextStop else { return 0 }
        return now.addingTimeInterval(timeToNextStop).timeIntervalSince(plannedArrival)
    }
}
