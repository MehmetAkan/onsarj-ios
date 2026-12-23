// Şema: `ChargeStopAlternative` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import OnsarjDomain
import StationDTO

/// `GET /plans/{id}/charge-stops/{waypoint_index}/alternatives` yanıtı.
struct ChargeStopAlternativesDTO: Codable {
    static let path = "/plans/{id}/charge-stops/{waypoint_index}/alternatives"

    let alternatives: [ChargeStopAlternativeDTO]?
}

/// Bir alternatif istasyon: süre etkisi, sapma, yol yönü ve konum backend'in hesabıdır. Süreler saniye.
struct ChargeStopAlternativeDTO: Codable {
    static let sameSide = "same_side"
    static let oppositeSide = "opposite_side"
    static let unknownSide = "unknown"
    static let earlier = "earlier"
    static let later = "later"
    static let same = "same"

    let station: StationSummaryDTO?
    /// Toplam yolculuk süresindeki fark (+ uzar, − kısalır).
    let tripDeltaS: Double?
    let detourS: Double?
    /// `same_side | opposite_side | unknown`; tanınmayan değer `unknown`.
    let roadSide: String?
    /// `earlier | same | later`; tanınmayan değer `same`.
    let position: String?
    let arriveSocFraction: Double?
    let powerKw: Double?

    enum CodingKeys: String, CodingKey {
        case station, position
        case tripDeltaS = "trip_delta_s"
        case detourS = "detour_s"
        case roadSide = "road_side"
        case arriveSocFraction = "arrive_soc_fraction"
        case powerKw = "power_kw"
    }
}

/// Alternatifler yanıtını Domain modeline çevirir. Bir alternatif geçersizse (istasyon eşlenemiyor, zorunlu alan
/// yok, değer aralık dışı) yanıtın tamamı kullanılmaz: `RoutePlanError.unavailable`.
enum StopAlternativeMapper {
    static func alternatives(from dto: ChargeStopAlternativesDTO) throws -> [StopAlternative] {
        guard let alternatives = dto.alternatives else { throw RoutePlanError.unavailable }
        return try alternatives.enumerated().map { try alternative(from: $1, at: $0) }
    }

    static func alternative(from dto: ChargeStopAlternativeDTO, at index: Int) throws -> StopAlternative {
        guard let summary = dto.station, let delta = dto.tripDeltaS,
            let detour = dto.detourS, detour >= 0,
            let arrival = RoutePlanMapper.percent(dto.arriveSocFraction),
            let power = StationSummaryMapper.power(dto.powerKw)
        else { throw RoutePlanError.unavailable }
        let station = try RoutePlanMapper.station(from: summary, at: index)
        let units = try RoutePlanMapper.units(of: summary, at: index)
        return StopAlternative(
            station: station, maxPowerKw: power, availableCount: units.available, totalCount: units.total,
            amenities: StationSummaryMapper.amenities(from: summary.amenities),
            rating: StationSummaryMapper.rating(from: summary.rating),
            tripDeltaMinutes: RoutePlanMapper.minutes(delta), detourMinutes: RoutePlanMapper.minutes(detour),
            roadSide: roadSide(from: dto.roadSide), positionHint: position(from: dto.position),
            arrivalPercent: arrival)
    }

    private static func roadSide(from value: String?) -> StopAlternative.RoadSide {
        switch value {
        case ChargeStopAlternativeDTO.sameSide: .sameSide
        case ChargeStopAlternativeDTO.oppositeSide: .oppositeSide
        default: .unknown
        }
    }

    private static func position(from value: String?) -> StopAlternative.PositionHint {
        switch value {
        case ChargeStopAlternativeDTO.earlier: .earlier
        case ChargeStopAlternativeDTO.later: .later
        default: .same
        }
    }
}
