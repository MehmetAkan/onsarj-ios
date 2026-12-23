import Foundation
import OnsarjDomain

/// `JourneyForecastDTO` → Domain. Zorunlu alanı eksik ya da aralık dışı tahmin yok sayılır (`nil`): ekran planın
/// değerleriyle sürer.
enum JourneyForecastMapper {
    static func forecast(from dto: JourneyForecastDTO) -> JourneyForecast? {
        guard let planID = JourneyMapper.nonEmpty(dto.planID), let sequence = dto.sequence,
            let onRoute = dto.onRoute, let soc = dto.currentSocFraction.flatMap(battery(from:)),
            let distance = dto.remainingDistanceM, distance >= 0, let duration = dto.remainingDurationS,
            duration >= 0, let destination = dto.destination.flatMap(point(from:))
        else { return nil }
        let stops = (dto.chargeStops ?? []).map(point(from:))
        guard !stops.contains(nil) else { return nil }
        return JourneyForecast(
            planID: RoutePlan.ID(planID), sequence: sequence, isOnRoute: onRoute,
            isBatteryMeasured: dto.socSource == JourneyForecastDTO.measured, currentBattery: soc,
            remainingDistanceKm: distance / 1000, remainingDuration: duration, chargeStops: stops.compactMap { $0 },
            destination: destination)
    }

    private static func point(from dto: ForecastPointDTO) -> JourneyForecast.Point? {
        guard let index = dto.waypointIndex, index >= 0, let arrival = dto.eta,
            let battery = dto.arrivalSocFraction.flatMap(battery(from:))
        else { return nil }
        return JourneyForecast.Point(
            stationID: JourneyMapper.nonEmpty(dto.stationID).map(Station.ID.init), waypointIndex: index,
            arrivalBattery: battery, arrival: arrival, isBelowReserve: dto.belowReserve ?? false)
    }

    /// 0…1 dışı değer geçersizdir (sunucu hatası); yüzdeye yuvarlanır.
    private static func battery(from fraction: Double) -> BatteryLevel? {
        guard (0...1).contains(fraction) else { return nil }
        return BatteryLevel(percent: Int((fraction * 100).rounded()))
    }
}
