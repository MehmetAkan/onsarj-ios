import Foundation
import NavigationEngine
import OnsarjDomain

/// Alt şeridin değerleri: varış saati, kalan mesafe ve sıradaki durak. Varış saatine kalan şarj durakların planlanan
/// şarj süreleri eklenir (SDK yalnızca sürüşü bilir).
struct NavigationSummary: Equatable {
    let arrival: Date?
    let remainingMeters: Double?
    let nextStopName: String?
    let nextStopIsCharge: Bool
    /// Plana göre sıradaki durağa varıştaki batarya.
    let nextStopBatteryPercent: Int?

    init(status: NavigationStatus, stops: [RoutePlanStop], now: Date) {
        let index = status.nextStopIndex
        let charging = stops.dropFirst(index).compactMap { $0.charging?.chargeMinutes }.reduce(0, +)
        arrival = status.drivingTimeRemaining.map { now.addingTimeInterval($0 + Double(charging * 60)) }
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
