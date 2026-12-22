import Foundation
import NavigationEngine
import OnsarjDomain

/// Alt şeridin değerleri: varış saati, kalan süre, kalan mesafe, rotadaki konum ve sıradaki durak. Kalan süreye ve
/// varış saatine kalan şarj durakların planlanan şarj süreleri eklenir (SDK yalnızca sürüşü bilir; sürüş süresi
/// trafiği hesaba katar).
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

    init(status: NavigationStatus, stops: [RoutePlanStop], now: Date) {
        let index = status.nextStopIndex
        let charging = stops.dropFirst(index).compactMap { $0.charging?.chargeMinutes }.reduce(0, +)
        remainingTime = status.drivingTimeRemaining.map { $0 + Double(charging * 60) }
        arrival = remainingTime.map { now.addingTimeInterval($0) }
        routePosition = status.routePosition
        remainingMeters = status.distanceRemainingMeters
        let next = stops.indices.contains(index) ? stops[index] : nil
        nextStopName = next.flatMap(Self.name(of:))
        nextStopIsCharge = next?.isCharge ?? false
        nextStopBatteryPercent = next?.arrivalBatteryPercent
    }

    static func name(of stop: RoutePlanStop) -> String? {
        switch stop.kind {
        case .origin: nil
        case .waypoint(let point), .destination(let point): point.displayName
        case .charge(let station): station.name
        }
    }
}
