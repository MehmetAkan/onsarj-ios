import Foundation
import NavigationEngine
import OnsarjDomain

/// Alt şeridin değerleri: varış saati, kalan süre, kalan mesafe, rotadaki konum ve sıradaki durak. Kalan süreye ve
/// varış saatine kalan şarj durakların planlanan şarj süreleri eklenir (SDK yalnızca sürüşü bilir; sürüş süresi
/// trafiği hesaba katar). Sunucunun etkin plana ait tahmini varsa varış saati ve sıradaki durağın bataryası ondan
/// gelir (durak `i`, planın `i + 1`. noktasıdır; başlangıç 0); tahminde o durak yoksa planın değeri kalır.
struct NavigationSummary: Equatable {
    let arrival: Date?
    /// Hedefe kalan süre: sürüş ve kalan şarj süreleri.
    let remainingTime: TimeInterval?
    /// Rotada gidilen oran (0 başlangıç, 1 hedef).
    let routePosition: Double?
    let remainingMeters: Double?
    let nextStopName: String?
    let nextStopIsCharge: Bool
    /// Plana göre sıradaki durağa varıştaki batarya.
    let nextStopBatteryPercent: Int?

    init(status: NavigationStatus, stops: [RoutePlanStop], forecast: JourneyForecast? = nil, now: Date) {
        let index = status.nextStopIndex
        if let forecast {
            arrival = forecast.destination.arrival
            remainingTime = max(0, forecast.destination.arrival.timeIntervalSince(now))
        } else {
            let charging = stops.dropFirst(index).compactMap { $0.charging?.chargeMinutes }.reduce(0, +)
            remainingTime = status.drivingTimeRemaining.map { $0 + Double(charging * 60) }
            arrival = remainingTime.map { now.addingTimeInterval($0) }
        }
        routePosition = status.routePosition
        remainingMeters = status.distanceRemainingMeters
        let next = stops.indices.contains(index) ? stops[index] : nil
        nextStopName = next.flatMap(Self.name(of:))
        nextStopIsCharge = next?.isCharge ?? false
        nextStopBatteryPercent =
            forecast?.point(at: index + 1)?.arrivalBattery.percent ?? next?.arrivalBatteryPercent
    }

    static func name(of stop: RoutePlanStop) -> String? {
        switch stop.kind {
        case .origin: nil
        case .waypoint(let point), .destination(let point): point.displayName
        case .charge(let station): station.name
        }
    }
}
