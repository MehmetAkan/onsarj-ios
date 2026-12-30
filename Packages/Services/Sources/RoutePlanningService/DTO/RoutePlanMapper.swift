import Foundation
import OnsarjDomain
import StationDTO

/// Bitmiş planı (`PlanDTO`) Domain modeline çevirir. Yarım plan ekrana ve navigasyona taşınmaz: zorunlu alanı eksik,
/// aralık dışı veya çözülemeyen bir değer `RoutePlanError.unavailable` fırlatır. Tanınmayan etiket ve avantaj
/// `nil`, tanınmayan olanak ve uyarı atlanır (backend yeni değer ekleyebilir).
///
/// Birimler: süreler saniyeden dakikaya (yuvarlanır), mesafe metreden km'ye, enerji Wh'den kWh'ye, batarya 0…1
/// kesrinden yüzdeye (yuvarlanır) çevrilir.
enum RoutePlanMapper {
    /// Önerilenin yanında en çok bu kadar alternatif gösterilir; fazlası atlanır.
    static let maximumAlternativeCount = 2

    /// Bitmiş planın önerilen sonucu ve alternatifleri; ilki önerilen plandır, kimliği `Plan.id`'dir, alternatifler
    /// kendi `plan_id`'leriyle gelir.
    /// - Parameter points: İstekteki noktalar; ara nokta ve hedef bunlara bağlanır.
    static func plans(from dto: PlanDTO, points: [RoutePoint]) throws -> [RoutePlan] {
        guard dto.status == PlanDTO.succeeded, let id = nonEmpty(dto.id) else { throw RoutePlanError.unavailable }
        guard dto.feasibility == PlanDTO.feasible else { throw infeasibility(of: dto) }
        guard let result = dto.result else { throw RoutePlanError.unavailable }
        let basis = basis(from: dto.request)
        let recommended = try plan(from: result, id: id, points: points, basis: basis)
        let alternatives = try (dto.alternatives ?? []).prefix(maximumAlternativeCount)
            .map { alternative in
                guard let alternativeID = nonEmpty(alternative.planID) else { throw RoutePlanError.unavailable }
                return try plan(from: alternative, id: alternativeID, points: points, basis: basis)
            }
        return [recommended] + alternatives
    }

    /// Plan çıkmayan bitmiş iş: karayolu yoksa `noRoute` (neden ve sorunlu nokta biliniyorsa onlarla), menzil ya da
    /// kısıt yetmiyorsa `unreachable`; arama bütçesi
    /// yetmediyse (sözleşmeye göre yeniden denenebilir) `failed(retryable: true)`; veri ya da sağlayıcı eksikliği gibi
    /// diğer durumlar `unavailable`.
    static func infeasibility(of dto: PlanDTO) -> RoutePlanError {
        switch dto.feasibility {
        case "no_feasible_plan_found":
            return noRoadRoute(from: dto.result?.warnings).map(RoutePlanError.noRoute) ?? .unreachable
        case "search_budget_exhausted":
            return .failed(retryable: true)
        default:
            return .unavailable
        }
    }

    /// Plan çıkmayan işin günlük satırı: planın kimliği, `feasibility` ve uyarı kodları. Konum, nokta adı ve uyarı
    /// metni yazılmaz (CLAUDE.md 6.1); kimlik backend kaydında işi bulmaya yeter.
    static func infeasibilitySummary(of dto: PlanDTO) -> String {
        let codes = (dto.result?.warnings ?? []).compactMap(\.code)
        return "Plan çıkmadı: \(nonEmpty(dto.id) ?? "kimlik yok") · \(dto.feasibility ?? "feasibility yok") · "
            + "uyarılar: \(codes.isEmpty ? "yok" : codes.joined(separator: ", "))"
    }

    /// Planın aracı, tercihleri ve bu yolculukta kaçınılan istasyonları; garaj aracı (plan katalog aracıyla yapılmış)
    /// ya da tercihler yoksa `nil`.
    static func basis(from dto: PlanRequestDTO?) -> RoutePlanBasis? {
        guard let vehicleID = nonEmpty(dto?.userVehicleID), let preferences = dto?.preferences else { return nil }
        let avoided = (dto?.constraints?.avoidStationIDs ?? []).compactMap(nonEmpty).map(Station.ID.init)
        return RoutePlanBasis(
            vehicleID: Vehicle.ID(vehicleID), preferences: preferences.preferences, avoidedStationIDs: Set(avoided))
    }

    static func plan(
        from dto: PlanResultDTO, id: String, points: [RoutePoint], basis: RoutePlanBasis?
    ) throws -> RoutePlan {
        guard let summary = dto.summary,
            let total = duration(summary.totalDurationS), let driving = duration(summary.driveDurationS),
            let charging = duration(summary.chargeDurationS),
            let distance = summary.distanceM, distance >= 0,
            let energy = summary.driveEnergyWh, energy >= 0
        else { throw RoutePlanError.unavailable }
        return RoutePlan(
            id: RoutePlan.ID(id), label: label(from: dto.label), totalDurationMinutes: total,
            drivingMinutes: driving, chargingMinutes: charging, distanceKm: distance / 1000, energyKwh: energy / 1000,
            geometry: try line(from: dto.geometry),
            deltaMinutes: dto.comparison?.deltaDurationS.map(minutes),
            advantage: advantage(from: dto.comparison?.advantage),
            stops: try RoutePlanStopMapper.stops(from: dto, planID: id, points: points),
            warnings: warnings(from: dto.warnings), basis: basis)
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

    /// `no_road_route` uyarısının ayrıntısı; uyarı yoksa `nil`. Tanınmayan neden ve negatif sıra bilinmiyor sayılır.
    static func noRoadRoute(from dtos: [PlanWarningDTO]?) -> NoRoadRoute? {
        guard let warning = (dtos ?? []).first(where: { $0.code == RoutePlanWarning.noRoadRoute.rawValue }) else {
            return nil
        }
        return NoRoadRoute(
            reason: warning.reason.flatMap(NoRoadRoute.Reason.init(rawValue:)),
            pointIndex: warning.waypointIndex.flatMap { $0 >= 0 ? $0 : nil })
    }

    static func warnings(from dtos: [PlanWarningDTO]?) -> [RoutePlanWarning] {
        (dtos ?? []).compactMap { $0.code.flatMap(RoutePlanWarning.init(rawValue:)) }
    }

    // MARK: - İstasyon

    /// İstasyon özeti: istasyon ekranlarıyla aynı eşleme (`StationSummaryMapper`); eşlenemezse plan geçersizdir.
    static func station(from dto: StationSummaryDTO, at index: Int) throws -> Station {
        do {
            return try StationSummaryMapper.station(from: dto, at: index, acceptsFileLogoURLs: false)
        } catch {
            throw RoutePlanError.unavailable
        }
    }

    /// Ünite sayıları; eksik ya da aralık dışıysa plan geçersizdir.
    static func units(of dto: StationSummaryDTO, at index: Int) throws -> (total: Int, available: Int?) {
        do {
            return try StationSummaryMapper.units(from: dto, at: index)
        } catch {
            throw RoutePlanError.unavailable
        }
    }

    // MARK: - Değerler

    /// Saniye → dakika, yuvarlanmış.
    static func minutes(_ seconds: Double) -> Int {
        Int((seconds / 60).rounded())
    }

    /// Eksi olmayan süre, dakika; yoksa ya da eksiyse `nil`.
    private static func duration(_ seconds: Double?) -> Int? {
        guard let seconds, seconds >= 0, seconds.isFinite else { return nil }
        return minutes(seconds)
    }

    /// 0…1 kesri → yüzde; yoksa ya da aralık dışıysa `nil`.
    static func percent(_ fraction: Double?) -> Int? {
        guard let fraction, (0...1).contains(fraction) else { return nil }
        return Int((fraction * 100).rounded())
    }

    /// GeoJSON çizgisi; ön rotanın eşlemesiyle aynı kurallar. `?geometry=none` ile gelen `null` boş çizgidir.
    private static func line(from dto: LineStringDTO?) throws -> [GeoCoordinate] {
        guard let dto else { return [] }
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

    static func nonEmpty(_ value: String?) -> String? {
        StationSummaryMapper.nonEmpty(value)
    }
}
