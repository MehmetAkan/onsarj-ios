import OnsarjDomain
import StationDTO

/// `GET /routes/plans/{planId}/stops/{stopIndex}/alternatives` yanıtı. Biçim `Docs/Backend/routes.md`'dedir.
struct StopAlternativesResponseDTO: Codable {
    let alternatives: [StopAlternativeDTO]
}

/// Bir alternatif istasyon. Şarj alanları plan durağındaki `charge` ile aynıdır; `tripDeltaMinutes`,
/// `detourMinutes`, `roadSide` ve `position` backend'in hesabıdır.
struct StopAlternativeDTO: Codable {
    static let sameSide = "same_side"
    static let oppositeSide = "opposite_side"
    static let earlier = "earlier"
    static let later = "later"
    static let same = "same"

    let station: StationDTO?
    let chargerPowerKw: Double?
    let availableCount: Int?
    let totalCount: Int?
    let amenities: [String]?
    let rating: PlanChargeDTO.Rating?
    let tripDeltaMinutes: Int?
    let detourMinutes: Int?
    /// `same_side` | `opposite_side` | `unknown`; tanınmayan değer `unknown`.
    let roadSide: String?
    /// `earlier` | `same` | `later`; tanınmayan değer `same`.
    let position: String?
    let arrivalBatteryPercent: Int?
}

/// Alternatifler yanıtını Domain modeline çevirir. Bir alternatif geçersizse (istasyon eşlenemiyor, zorunlu alan
/// yok, yüzde aralık dışı) yanıtın tamamı kullanılmaz: `RoutePlanError.unavailable`.
enum StopAlternativeMapper {
    static func alternatives(from dto: StopAlternativesResponseDTO) throws -> [StopAlternative] {
        try dto.alternatives.map(alternative(from:))
    }

    static func alternative(from dto: StopAlternativeDTO) throws -> StopAlternative {
        guard let stationDTO = dto.station, let delta = dto.tripDeltaMinutes,
            let detour = dto.detourMinutes, detour >= 0,
            let arrival = dto.arrivalBatteryPercent, (0...100).contains(arrival)
        else { throw RoutePlanError.unavailable }
        let charging = try RoutePlanMapper.charging(
            from: PlanChargeDTO(
                chargeMinutes: 0, chargerPowerKw: dto.chargerPowerKw, availableCount: dto.availableCount,
                totalCount: dto.totalCount, amenities: dto.amenities, rating: dto.rating))
        return StopAlternative(
            station: try RoutePlanMapper.station(from: stationDTO), maxPowerKw: charging.chargerPowerKw,
            availableCount: charging.availableCount, totalCount: charging.totalCount, amenities: charging.amenities,
            rating: charging.rating, tripDeltaMinutes: delta, detourMinutes: detour,
            roadSide: roadSide(from: dto.roadSide), positionHint: position(from: dto.position),
            arrivalPercent: arrival)
    }

    private static func roadSide(from value: String?) -> StopAlternative.RoadSide {
        switch value {
        case StopAlternativeDTO.sameSide: .sameSide
        case StopAlternativeDTO.oppositeSide: .oppositeSide
        default: .unknown
        }
    }

    private static func position(from value: String?) -> StopAlternative.PositionHint {
        switch value {
        case StopAlternativeDTO.earlier: .earlier
        case StopAlternativeDTO.later: .later
        default: .same
        }
    }
}
