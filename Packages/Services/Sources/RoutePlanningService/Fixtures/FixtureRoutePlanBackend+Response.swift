// Geçici (K-23, K-26): fixture planının yanıt gövdesi (`Plan`). Backend bağlanınca dosya silinir.
#if DEBUG
import Foundation
import OnsarjDomain
import StationDTO

/// Hesaplanmış seçenekleri sözleşmedeki `Plan` biçimine çevirir. `request`'in yalnızca iOS'un okuduğu alanları (araç,
/// tercihler, kısıtlar) yazılır; okunmayan zorunlu alanlar (`request`'in kalanı, `journey_id`, `soc_profile`, zaman
/// damgaları, durakta konnektör türü) yazılmaz.
extension FixtureRoutePlanBackend {
    /// Bitmiş plan: önerilen sonucun kimliği işin kimliğidir (`id`), alternatifler `planID(job:index:)`.
    /// `body` isteğin gövdesidir; yanıtın `request`'i onun aracı, tercihleri ve kısıtlarıdır (backend çözümlenmiş
    /// girdiyi döner).
    static func planDTO(id: String, recommended: PlanResultDTO, alternatives: [PlanResultDTO], body: Data) -> PlanDTO {
        let requested = try? JSONDecoder().decode(PlanCreateDTO.self, from: body)
        return PlanDTO(
            id: id, status: PlanDTO.succeeded, feasibility: PlanDTO.feasible, failure: nil,
            result: recommended, alternatives: alternatives, parentPlanID: nil,
            request: requested.map {
                PlanRequestDTO(
                    userVehicleID: $0.userVehicleID, preferences: $0.preferences, constraints: $0.constraints)
            })
    }

    /// Plan çıkmayan bitmiş iş: `no_feasible_plan_found` ve sebebi anlatan uyarı; `no_road_route`'ta neden ve
    /// sorunlu nokta `detail`'den gelir.
    static func infeasiblePlanDTO(id: String, warning: RoutePlanWarning, detail: NoRoadRoute? = nil) -> PlanDTO {
        let warningDTO = PlanWarningDTO(
            code: warning.rawValue, reason: detail?.reason?.rawValue, waypointIndex: detail?.pointIndex)
        let result = PlanResultDTO(
            planID: nil, label: "recommended", comparison: nil, summary: nil, waypoints: nil, legs: nil,
            chargeStops: nil, geometry: nil, warnings: [warningDTO])
        return PlanDTO(
            id: id, status: PlanDTO.succeeded, feasibility: "no_feasible_plan_found", failure: nil,
            result: result, alternatives: [], parentPlanID: nil)
    }

    /// Bir işin planlarının kimlikleri: önerilen (sıra 0) işin kendisi, alternatifler `{iş}_2`, `{iş}_3`.
    static func planID(job: String, index: Int) -> String {
        index == 0 ? job : "\(job)_\(index + 1)"
    }

    /// Hesaplanmış seçeneğin sonucu; alternatifte `plan_id`, `label` ve önerilene göre `comparison` doludur.
    /// `warnings` sonucun uyarılarıdır (`warnings` senaryosu).
    static func resultDTO(
        _ candidate: Candidate,
        planID: String?,
        label: String?,
        comparedTo recommended: Candidate?,
        request: ValidRequest,
        warnings: [RoutePlanWarning] = []
    ) -> PlanResultDTO {
        let route = candidate.stops
        let fixtureLine = { (try? Self.line(for: candidate.routeID, coordinates: request.coordinates)) ?? [] }
        let line = candidate.geometry ?? fixtureLine()
        let summary = PlanSummaryDTO(
            distanceM: ((route.last?.km ?? 0) * 1000).rounded(),
            driveDurationS: Double(candidate.drivingMinutes * 60),
            chargeDurationS: Double(candidate.chargingMinutes * 60),
            totalDurationS: Double(candidate.totalMinutes * 60),
            driveEnergyWh: (candidate.energyKwh * 1000).rounded())
        let comparison = recommended.map {
            PlanComparisonDTO(
                deltaDurationS: Double((candidate.totalMinutes - $0.totalMinutes) * 60),
                advantage: advantage(of: candidate, over: $0))
        }
        return PlanResultDTO(
            planID: planID, label: label, comparison: comparison, summary: summary,
            waypoints: route.map { waypointDTO($0, request: request) },
            legs: zip(route.indices, zip(route, route.dropFirst()))
                .map { index, pair in legDTO(from: pair.0, to: pair.1, index: index) },
            chargeStops: route.enumerated().compactMap { chargeStopDTO($1, index: $0) },
            geometry: LineStringDTO(type: LineStringDTO.type, coordinates: line.map { [$0.longitude, $0.latitude] }),
            warnings: warnings.map { PlanWarningDTO(code: $0.rawValue) })
    }

    private static func waypointDTO(_ stop: FixtureRoutePlanCalculator.Stop, request: ValidRequest) -> RoutePointDTO {
        let time = { (minute: Double?) in
            minute.map { PlanTime.string(from: request.departure.addingTimeInterval(($0 * 60).rounded())) }
        }
        let kind: String
        let name: String?
        let stationID: String?
        switch stop.kind {
        case .origin:
            (kind, name, stationID) = (RoutePointDTO.origin, request.names.first.flatMap { $0 }, nil)
        case .required(let index, let isDestination):
            kind = isDestination ? RoutePointDTO.destination : RoutePointDTO.via
            (name, stationID) = (request.names[index], nil)
        case .charge(let record, _):
            (kind, name, stationID) = (RoutePointDTO.chargeStop, record.station.name, record.station.id)
        }
        return RoutePointDTO(
            kind: kind, longitude: stop.coordinate.longitude, latitude: stop.coordinate.latitude, name: name,
            stationID: stationID, eta: time(stop.arrivalMinute), etd: time(stop.departureMinute))
    }

    private static func legDTO(
        from start: FixtureRoutePlanCalculator.Stop, to end: FixtureRoutePlanCalculator.Stop, index: Int
    ) -> PlanLegDTO {
        let distanceKm = end.km - start.km
        return PlanLegDTO(
            fromIndex: index, toIndex: index + 1, distanceM: (distanceKm * 1000).rounded(),
            durationS: Double(legMinutes(from: start, to: end) * 60),
            startSocFraction: start.departurePercent.map { Double($0) / 100 },
            endSocFraction: end.arrivalPercent.map { Double($0) / 100 })
    }

    private static func chargeStopDTO(_ stop: FixtureRoutePlanCalculator.Stop, index: Int) -> ChargeStopDTO? {
        guard case .charge(let record, let minutes) = stop.kind else { return nil }
        return ChargeStopDTO(
            waypointIndex: index, stationID: record.station.id, stationName: record.station.name,
            networkID: record.station.network?.id, networkName: record.station.network?.name,
            longitude: stop.coordinate.longitude, latitude: stop.coordinate.latitude, powerKw: record.chargerPowerKw,
            arriveSocFraction: stop.arrivalPercent.map { Double($0) / 100 },
            departSocFraction: stop.departurePercent.map { Double($0) / 100 }, chargeDurationS: Double(minutes * 60),
            station: record.summary)
    }
}

/// Şarj adayı: fixture'ın istasyon kaydı ve şarj bilgisi (`FixtureRoutePlanChargersJSON`). Kayıt backend'in kendi
/// verisidir, sözleşme yanıtı değildir; yanıtta `StationSummary`'ye (`summary`) çevrilir.
struct FixtureChargerRecord: Codable {
    /// İstasyon kaydı. `availability`: `available | partial | unavailable | unknown`.
    struct StationRecord: Codable {
        let id: String?
        let name: String?
        let availability: String?
        let network: ChargingNetworkDTO?
        let coordinate: RouteCoordinateDTO?
    }

    let station: StationRecord
    let chargerPowerKw: Double
    let availableCount: Int?
    let totalCount: Int
    let amenities: [String]
    let rating: RatingBriefDTO?

    var coordinate: GeoCoordinate {
        GeoCoordinate(latitude: station.coordinate?.latitude ?? 0, longitude: station.coordinate?.longitude ?? 0)
    }

    /// Sözleşmedeki özet. `partial` canlı durumda `available` olur (boş ünite sayısı ayrıca gelir).
    var summary: StationSummaryDTO {
        var summary = StationSummaryDTO()
        summary.id = station.id
        summary.name = station.name
        summary.longitude = station.coordinate?.longitude
        summary.latitude = station.coordinate?.latitude
        summary.networkID = station.network?.id
        summary.networkName = station.network?.name
        summary.networkLogoURL = station.network?.logoURL
        summary.maxPowerKw = chargerPowerKw
        summary.connectorTypes = ["ccs2"]
        summary.evseCount = totalCount
        summary.availableEvseCount = availableCount
        summary.amenities = amenities
        summary.rating = rating
        summary.status =
            switch station.availability {
            case "available", "partial": "available"
            case "unavailable": "occupied"
            default: "unknown"
            }
        return summary
    }
}
#endif
