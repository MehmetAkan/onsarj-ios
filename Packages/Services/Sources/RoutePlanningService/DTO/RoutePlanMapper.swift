import Foundation
import OnsarjCore
import OnsarjDomain

/// Plan yanıtını Domain modeline çevirir. Yarım plan ekrana ve navigasyona taşınmaz: zorunlu alanı eksik,
/// aralık dışı veya çözülemeyen bir değer `RoutePlanError.unavailable` fırlatır. Tanınmayan etiket ve avantaj
/// `nil`, tanınmayan olanak atlanır, tanınmayan müsaitlik `unknown` olur (backend yeni değer ekleyebilir).
enum RoutePlanMapper {
    /// En çok bu kadar alternatif gösterilir; fazlası atlanır.
    static let maximumPlanCount = 3

    /// - Parameter points: İstekteki noktalar; ara durak ve hedef `pointIndex` ile bunlara bağlanır.
    static func plans(from dto: RoutePlanResponseDTO, points: [RoutePoint]) throws -> [RoutePlan] {
        guard let plans = dto.plans, !plans.isEmpty else { throw RoutePlanError.unavailable }
        return try plans.prefix(maximumPlanCount).map { try plan(from: $0, points: points) }
    }

    static func plan(from dto: RoutePlanDTO, points: [RoutePoint]) throws -> RoutePlan {
        guard let id = nonEmpty(dto.id),
            let total = dto.totalDurationMinutes, total >= 0,
            let driving = dto.drivingMinutes, driving >= 0,
            let charging = dto.chargingMinutes, charging >= 0,
            let distanceKm = dto.distanceKm, distanceKm >= 0,
            let energyKwh = dto.energyKwh, energyKwh >= 0,
            let stopDTOs = dto.stops, stopDTOs.count >= 2
        else { throw RoutePlanError.unavailable }
        let geometry = try line(from: dto.geometry)
        let stops = try stopDTOs.map { try stop(from: $0, points: points) }
        guard case .origin = stops[0].kind, case .destination = stops[stops.count - 1].kind else {
            throw RoutePlanError.unavailable
        }
        return RoutePlan(
            id: RoutePlan.ID(id), label: label(from: dto.label), totalDurationMinutes: total,
            drivingMinutes: driving, chargingMinutes: charging, distanceKm: distanceKm, energyKwh: energyKwh,
            geometry: geometry, deltaMinutes: dto.deltaMinutes, advantage: advantage(from: dto.advantage),
            stops: stops)
    }

    static func label(from value: String?) -> RoutePlanLabel? {
        switch value {
        case "recommended": .recommended
        case "fastest": .fastest
        case "fewest_stops": .fewestStops
        default: nil
        }
    }

    static func advantage(from value: String?) -> PlanAdvantage? {
        switch value {
        case "energy_saving": .energySaving
        case "fewer_stops": .fewerStops
        case "faster": .faster
        default: nil
        }
    }

    // MARK: - Durak

    static func stop(from dto: RoutePlanStopDTO, points: [RoutePoint]) throws -> RoutePlanStop {
        guard let id = nonEmpty(dto.id), let coordinate = coordinate(from: dto.coordinate) else {
            throw RoutePlanError.unavailable
        }
        let kind = try kind(from: dto, points: points)
        let charging = try dto.charge.map(charging(from:))
        guard (charging != nil) == (dto.type == RoutePlanStopDTO.chargeType) else { throw RoutePlanError.unavailable }
        return RoutePlanStop(
            id: RoutePlanStop.ID(id), kind: kind, coordinate: coordinate,
            arrivalTime: try time(from: dto.arrivalTime), departureTime: try time(from: dto.departureTime),
            arrivalBatteryPercent: try percent(dto.arrivalBatteryPercent),
            departureBatteryPercent: try percent(dto.departureBatteryPercent),
            charging: charging, legToNext: try dto.legToNext.map(leg(from:)))
    }

    private static func kind(from dto: RoutePlanStopDTO, points: [RoutePoint]) throws -> RoutePlanStop.Kind {
        switch dto.type {
        case RoutePlanStopDTO.originType:
            return .origin
        case RoutePlanStopDTO.waypointType:
            return .waypoint(try point(at: dto.pointIndex, in: points))
        case RoutePlanStopDTO.destinationType:
            return .destination(try point(at: dto.pointIndex, in: points))
        case RoutePlanStopDTO.chargeType:
            guard let station = dto.station else { throw RoutePlanError.unavailable }
            return .charge(try self.station(from: station))
        default:
            throw RoutePlanError.unavailable
        }
    }

    private static func point(at index: Int?, in points: [RoutePoint]) throws -> RoutePoint {
        guard let index, points.indices.contains(index) else { throw RoutePlanError.unavailable }
        return points[index]
    }

    /// İstasyon özeti; `stations.md`'deki kayıtla aynı kurallar (ad, ağ ve konum zorunlu).
    static func station(from dto: PlanStationDTO) throws -> Station {
        guard let id = nonEmpty(dto.id), let name = nonEmpty(dto.name),
            let networkID = nonEmpty(dto.network?.id), let networkName = nonEmpty(dto.network?.name),
            let coordinate = coordinate(from: dto.coordinate)
        else { throw RoutePlanError.unavailable }
        let network = ChargingNetwork(
            id: ChargingNetwork.ID(networkID), name: networkName,
            logoURL: MediaURL.parse(dto.network?.logoUrl, acceptsFile: false))
        return Station(
            id: Station.ID(id), name: name, network: network, coordinate: coordinate,
            availability: dto.availability.flatMap(StationAvailability.init(rawValue:)) ?? .unknown)
    }

    private static func charging(from dto: PlanChargeDTO) throws -> RoutePlanCharging {
        guard let minutes = dto.chargeMinutes, minutes >= 0,
            let power = dto.chargerPowerKw, power > 0,
            let total = dto.totalCount, total >= 0
        else { throw RoutePlanError.unavailable }
        if let available = dto.availableCount, !(0...total).contains(available) { throw RoutePlanError.unavailable }
        let rating = dto.rating.flatMap { rating in
            rating.average.flatMap { average in rating.count.map { RatingSummary(average: average, count: $0) } }
        }
        return RoutePlanCharging(
            chargeMinutes: minutes, chargerPowerKw: power, availableCount: dto.availableCount, totalCount: total,
            amenities: (dto.amenities ?? []).compactMap(Amenity.init(rawValue:)), rating: rating)
    }

    private static func leg(from dto: RouteLegDTO) throws -> RouteLeg {
        guard let minutes = dto.durationMinutes, minutes >= 0, let distance = dto.distanceKm, distance >= 0 else {
            throw RoutePlanError.unavailable
        }
        return RouteLeg(durationMinutes: minutes, distanceKm: distance)
    }

    // MARK: - Değerler

    /// GeoJSON çizgisi; ön rotanın eşlemesiyle aynı kurallar.
    private static func line(from dto: LineStringDTO?) throws -> [GeoCoordinate] {
        do {
            return
                try RouteEstimateMapper.estimate(
                    from: RouteEstimateDTO(geometry: dto, distanceKm: 0, durationMinutes: 0)
                )
                .geometry
        } catch {
            throw RoutePlanError.unavailable
        }
    }

    private static func coordinate(from dto: RouteCoordinateDTO?) -> GeoCoordinate? {
        guard let latitude = dto?.latitude, let longitude = dto?.longitude else { return nil }
        let coordinate = GeoCoordinate(latitude: latitude, longitude: longitude)
        return coordinate.isValid ? coordinate : nil
    }

    /// Yoksa `nil`; varsa çözülmeli.
    private static func time(from value: String?) throws -> Date? {
        guard let value else { return nil }
        guard let date = RoutePlanTime.date(from: value) else { throw RoutePlanError.unavailable }
        return date
    }

    /// Yoksa `nil`; varsa 0…100 olmalı.
    private static func percent(_ value: Int?) throws -> Int? {
        guard let value else { return nil }
        guard (0...100).contains(value) else { throw RoutePlanError.unavailable }
        return value
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}
