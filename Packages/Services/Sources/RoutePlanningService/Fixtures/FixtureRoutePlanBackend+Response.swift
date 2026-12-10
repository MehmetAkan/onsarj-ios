// Geçici (K-23, K-26): fixture planının yanıt gövdesi. Backend bağlanınca dosya silinir.
#if DEBUG
import Foundation
import OnsarjDomain
import StationDTO

extension FixtureRoutePlanBackend {
    /// Hesaplanmış seçeneğin yanıttaki biçimi.
    static func planDTO(
        _ candidate: Candidate, index: Int, label: String?, comparedTo recommended: Candidate?, request: ValidRequest
    ) -> RoutePlanDTO {
        let planID = "plan_\(index + 1)"
        let route = candidate.stops
        let stops = route.enumerated()
            .map { offset, stop in
                stopDTO(
                    stop, id: "\(planID)_s\(offset)",
                    next: route.indices.contains(offset + 1) ? route[offset + 1] : nil,
                    departure: request.departure)
            }
        let fixtureLine = { (try? Self.line(for: candidate.routeID, coordinates: request.coordinates)) ?? [] }
        let line = candidate.geometry ?? fixtureLine()
        return RoutePlanDTO(
            id: planID, label: label, totalDurationMinutes: candidate.totalMinutes,
            drivingMinutes: candidate.drivingMinutes, chargingMinutes: candidate.chargingMinutes,
            distanceKm: rounded(route.last?.km ?? 0), energyKwh: rounded(candidate.energyKwh),
            deltaMinutes: recommended.map { candidate.totalMinutes - $0.totalMinutes },
            advantage: recommended.flatMap { advantage(of: candidate, over: $0) },
            geometry: LineStringDTO(type: LineStringDTO.type, coordinates: line.map { [$0.longitude, $0.latitude] }),
            stops: stops)
    }

    private static func stopDTO(
        _ stop: FixtureRoutePlanCalculator.Stop, id: String, next: FixtureRoutePlanCalculator.Stop?, departure: Date
    ) -> RoutePlanStopDTO {
        let time = { (minute: Double?) in
            minute.map {
                RoutePlanTime.string(from: departure.addingTimeInterval(($0 * 60).rounded()), timeZone: timeZone)
            }
        }
        let (type, pointIndex): (String, Int?) =
            switch stop.kind {
            case .origin: (RoutePlanStopDTO.originType, 0)
            case .required(let index, let isDestination):
                (isDestination ? RoutePlanStopDTO.destinationType : RoutePlanStopDTO.waypointType, index)
            case .charge: (RoutePlanStopDTO.chargeType, nil)
            }
        let charge: (record: FixtureChargerRecord, minutes: Int)? =
            if case .charge(let record, let minutes) = stop.kind { (record, minutes) } else { nil }
        return RoutePlanStopDTO(
            id: id, type: type, pointIndex: pointIndex, station: charge?.record.station,
            coordinate: RouteCoordinateDTO(latitude: stop.coordinate.latitude, longitude: stop.coordinate.longitude),
            arrivalTime: time(stop.arrivalMinute), departureTime: time(stop.departureMinute),
            arrivalBatteryPercent: stop.arrivalPercent, departureBatteryPercent: stop.departurePercent,
            charge: charge.map { $0.record.charge(minutes: $0.minutes) },
            legToNext: next.map {
                RouteLegDTO(durationMinutes: legMinutes(from: stop, to: $0), distanceKm: rounded($0.km - stop.km))
            })
    }

    /// Bir ondalık.
    private static func rounded(_ value: Double) -> Double {
        (value * 10).rounded() / 10
    }
}

/// Şarj adayı: istasyonun özeti ve şarj bilgisi (`FixtureRoutePlanChargersJSON`).
struct FixtureChargerRecord: Codable {
    let station: StationDTO
    let chargerPowerKw: Double
    let availableCount: Int?
    let totalCount: Int
    let amenities: [String]
    let rating: PlanChargeDTO.Rating?

    var coordinate: GeoCoordinate {
        GeoCoordinate(latitude: station.coordinate?.latitude ?? 0, longitude: station.coordinate?.longitude ?? 0)
    }

    func charge(minutes: Int) -> PlanChargeDTO {
        PlanChargeDTO(
            chargeMinutes: minutes, chargerPowerKw: chargerPowerKw, availableCount: availableCount,
            totalCount: totalCount, amenities: amenities, rating: rating)
    }
}
#endif
