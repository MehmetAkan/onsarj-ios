import Foundation
import OnsarjDomain
import StationDTO

/// Planın noktalarını (`waypoints`), bacaklarını (`legs`) ve şarj duraklarını (`charge_stops`) sıralı duraklara
/// çevirir; duraklar noktalarla birebirdir (durak sırası = `waypoint_index`).
///
/// - Başlangıç ilk, hedef son noktadır; ara noktalar sırayla istekteki ara noktalara bağlanır. Sayılar tutmazsa
///   plan geçersizdir.
/// - Varış yüzdesi önceki bacağın bitişinden, ayrılış yüzdesi sonraki bacağın başından; şarj durağında durağın
///   kendi değerlerinden gelir.
/// - Şarj durağının istasyonu `station` özetinden; özet yoksa (istasyon yayından kalktı) durağın alanlarından kurulur
///   ve ünite sayısı bilinmez (0).
enum RoutePlanStopMapper {
    private struct Context {
        let planID: String
        let points: [RoutePoint]
        let waypoints: [RoutePointDTO]
        let legs: [PlanLegDTO]
        let charges: [Int: ChargeStopDTO]
    }

    static func stops(from dto: PlanResultDTO, planID: String, points: [RoutePoint]) throws -> [RoutePlanStop] {
        guard let waypoints = dto.waypoints, waypoints.count >= 2, points.count >= 2,
            let legs = dto.legs, legs.count == waypoints.count - 1,
            legs.enumerated().allSatisfy({ index, leg in leg.fromIndex == index && leg.toIndex == index + 1 })
        else { throw RoutePlanError.unavailable }
        let charges = Dictionary(
            (dto.chargeStops ?? []).compactMap { stop in stop.waypointIndex.map { ($0, stop) } },
            uniquingKeysWith: { first, _ in first })
        let context = Context(planID: planID, points: points, waypoints: waypoints, legs: legs, charges: charges)
        var nextVia = 1
        let stops = try waypoints.indices.map { index in
            try stop(at: index, in: context, nextVia: &nextVia)
        }
        guard nextVia == points.count - 1, charges.count == stops.filter(\.isCharge).count else {
            throw RoutePlanError.unavailable
        }
        return stops
    }

    private static func stop(at index: Int, in context: Context, nextVia: inout Int) throws -> RoutePlanStop {
        let point = context.waypoints[index]
        guard let latitude = point.latitude, let longitude = point.longitude else { throw RoutePlanError.unavailable }
        let coordinate = GeoCoordinate(latitude: latitude, longitude: longitude)
        guard coordinate.isValid else { throw RoutePlanError.unavailable }
        let isLast = index == context.waypoints.count - 1
        let charge = context.charges[index]
        let kind = try kind(of: point, at: index, charge: charge, in: context, nextVia: &nextVia)
        let leg = isLast ? nil : context.legs[index]
        let arrival = index == 0 ? nil : charge?.arriveSocFraction ?? context.legs[index - 1].endSocFraction
        let departure = isLast ? nil : charge?.departSocFraction ?? leg?.startSocFraction
        return RoutePlanStop(
            id: RoutePlanStop.ID("\(context.planID)_\(index)"), kind: kind, coordinate: coordinate,
            arrivalTime: try time(point.eta), departureTime: try time(point.etd),
            arrivalBatteryPercent: try percent(arrival, required: index > 0),
            departureBatteryPercent: try percent(departure, required: !isLast),
            charging: try charge.map { try charging(from: $0, at: index) }, legToNext: try leg.map(self.leg))
    }

    private static func kind(
        of point: RoutePointDTO,
        at index: Int,
        charge: ChargeStopDTO?,
        in context: Context,
        nextVia: inout Int
    ) throws -> RoutePlanStop.Kind {
        let isLast = index == context.waypoints.count - 1
        switch point.kind {
        case RoutePointDTO.origin where index == 0 && charge == nil:
            return .origin
        case RoutePointDTO.destination where isLast && charge == nil:
            return .destination(context.points[context.points.count - 1])
        case RoutePointDTO.via where !isLast && charge == nil && nextVia < context.points.count - 1:
            defer { nextVia += 1 }
            return .waypoint(context.points[nextVia])
        case RoutePointDTO.chargeStop where index > 0 && !isLast:
            guard let charge else { throw RoutePlanError.unavailable }
            return .charge(try station(of: charge, at: index))
        default:
            throw RoutePlanError.unavailable
        }
    }

    private static func station(of charge: ChargeStopDTO, at index: Int) throws -> Station {
        try RoutePlanMapper.station(from: charge.station ?? summary(of: charge), at: index)
    }

    /// Özeti olmayan durağın kendi alanlarından kurulan özet.
    private static func summary(of charge: ChargeStopDTO) -> StationSummaryDTO {
        var summary = StationSummaryDTO()
        summary.id = charge.stationID
        summary.name = charge.stationName
        summary.networkID = charge.networkID
        summary.networkName = charge.networkName
        summary.longitude = charge.longitude
        summary.latitude = charge.latitude
        summary.evseCount = 0
        return summary
    }

    private static func charging(from charge: ChargeStopDTO, at index: Int) throws -> RoutePlanCharging {
        guard let duration = charge.chargeDurationS, duration >= 0,
            let power = StationSummaryMapper.power(charge.powerKw)
        else { throw RoutePlanError.unavailable }
        let summary = charge.station ?? summary(of: charge)
        let units = try RoutePlanMapper.units(of: summary, at: index)
        return RoutePlanCharging(
            chargeMinutes: RoutePlanMapper.minutes(duration), chargerPowerKw: power,
            availableCount: units.available, totalCount: units.total,
            amenities: StationSummaryMapper.amenities(from: summary.amenities),
            rating: StationSummaryMapper.rating(from: summary.rating))
    }

    private static func leg(_ dto: PlanLegDTO) throws -> RouteLeg {
        guard let duration = dto.durationS, duration >= 0, let distance = dto.distanceM, distance >= 0 else {
            throw RoutePlanError.unavailable
        }
        return RouteLeg(durationMinutes: RoutePlanMapper.minutes(duration), distanceKm: distance / 1000)
    }

    /// Zorunluysa olmalı; varsa 0…1 olmalı.
    private static func percent(_ fraction: Double?, required: Bool) throws -> Int? {
        guard let fraction else {
            if required { throw RoutePlanError.unavailable }
            return nil
        }
        guard let percent = RoutePlanMapper.percent(fraction) else { throw RoutePlanError.unavailable }
        return percent
    }

    /// Yoksa `nil`; varsa çözülmeli.
    private static func time(_ value: String?) throws -> Date? {
        guard let value else { return nil }
        guard let date = PlanTime.date(from: value) else { throw RoutePlanError.unavailable }
        return date
    }
}
