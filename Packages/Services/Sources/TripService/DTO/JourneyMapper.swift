import Foundation
import OnsarjDomain

/// `JourneyDTO` ↔ Domain. Kimliği, bilinen durumu, etkin planı, sürümü ya da tarihleri olmayan kayıt geçersizdir:
/// listede atlanır, tek kayıt yanıtında `JourneyError.unavailable` olur.
enum JourneyMapper {
    static func journey(from dto: JourneyDTO) -> Journey? {
        guard let id = nonEmpty(dto.id), let state = dto.state.flatMap(state(from:)),
            let activePlanID = nonEmpty(dto.activePlanID), let version = dto.version,
            let createdAt = dto.createdAt, let updatedAt = dto.updatedAt
        else { return nil }
        return Journey(
            id: Journey.ID(id), state: state, activePlanID: RoutePlan.ID(activePlanID),
            pendingPlanID: nonEmpty(dto.pendingPlanID).map(RoutePlan.ID.init), version: version,
            lastCheckpoint: dto.lastCheckpoint.flatMap(checkpoint(from:)), createdAt: createdAt,
            updatedAt: updatedAt, endedAt: dto.endedAt)
    }

    static func summaries(from dto: JourneyListDTO) -> [JourneySummary] {
        (dto.journeys ?? []).compactMap(summary(from:))
    }

    static func summary(from item: JourneyDTO) -> JourneySummary? {
        guard let journey = journey(from: item) else { return nil }
        return JourneySummary(
            journey: journey, originName: nonEmpty(item.originName), destinationName: nonEmpty(item.destinationName),
            distanceKm: item.distanceM.map { $0 / 1000 },
            totalDurationMinutes: item.totalDurationS.map { Int(($0 / 60).rounded()) },
            chargeStopCount: item.chargeStopCount)
    }

    static func checkpoint(from dto: CheckpointDTO) -> JourneyCheckpoint? {
        guard let sequence = dto.sequence, let recordedAt = dto.recordedAt, let latitude = dto.latitude,
            let longitude = dto.longitude
        else { return nil }
        let coordinate = GeoCoordinate(latitude: latitude, longitude: longitude)
        guard coordinate.isValid else { return nil }
        return JourneyCheckpoint(
            sequence: sequence,
            position: JourneyPosition(
                coordinate: coordinate, horizontalAccuracyMeters: dto.horizontalAccuracyM,
                battery: dto.socFraction.map { BatteryLevel(percent: Int(($0 * 100).rounded())) },
                recordedAt: recordedAt))
    }

    static func dto(from checkpoint: JourneyCheckpoint) -> CheckpointDTO {
        let position = checkpoint.position
        return CheckpointDTO(
            sequence: checkpoint.sequence, recordedAt: position.recordedAt,
            longitude: position.coordinate.longitude, latitude: position.coordinate.latitude,
            horizontalAccuracyM: position.horizontalAccuracyMeters,
            socFraction: position.battery.map { Double($0.percent) / 100 })
    }

    static func dto(
        from action: JourneyAction, expectedVersion: Int?
    ) -> JourneyActionDTO {
        JourneyActionDTO(
            action: name(of: action.kind), expectedVersion: expectedVersion, stationID: action.stationID?.rawValue)
    }

    /// Cihazda saklanan eylem; bilinmeyen adlı kayıt `nil`.
    static func action(from dto: JourneyActionDTO) -> JourneyAction? {
        guard let kind = actionKind(named: dto.action) else { return nil }
        return JourneyAction(kind: kind, stationID: nonEmpty(dto.stationID).map(Station.ID.init))
    }

    // MARK: - Durum ve eylem adları

    static let stateNames: [String: JourneyState] = [
        "created": .created, "navigating": .navigating, "at_charger": .atCharger, "charging": .charging,
        "paused": .paused, "completed": .completed, "cancelled": .cancelled,
    ]

    static func state(from name: String) -> JourneyState? {
        stateNames[name]
    }

    static func name(of state: JourneyState) -> String {
        stateNames.first { $0.value == state }?.key ?? "created"
    }

    /// Sözleşmedeki eylem adları.
    static let actionNames: [JourneyAction.Kind: String] = [
        .start: "start", .arriveAtCharger: "arrive_at_charger", .startCharging: "start_charging",
        .finishCharging: "finish_charging", .skipCharger: "skip_charger", .pause: "pause", .resume: "resume",
        .complete: "complete", .cancel: "cancel",
    ]

    static func name(of kind: JourneyAction.Kind) -> String {
        actionNames[kind] ?? "cancel"
    }

    static func actionKind(named name: String) -> JourneyAction.Kind? {
        actionNames.first { $0.value == name }?.key
    }

    static func nonEmpty(_ value: String?) -> String? {
        guard let value, !value.isEmpty else { return nil }
        return value
    }
}
