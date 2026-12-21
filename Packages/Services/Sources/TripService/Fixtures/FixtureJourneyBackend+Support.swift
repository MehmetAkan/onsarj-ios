#if DEBUG
import Foundation
import Networking
import OnsarjDomain

extension FixtureJourneyBackend {
    /// `GET /journeys?status=active` mı.
    static func asksActiveOnly(_ request: URLRequest) -> Bool {
        guard let url = request.url, let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return false
        }
        return components.queryItems?.contains { $0.name == "status" && $0.value == "active" } ?? false
    }

    static func isFinished(_ journey: JourneyDTO) -> Bool {
        journey.state.flatMap(JourneyMapper.state(from:))?.isFinished ?? false
    }

    /// Yolculuğun değişmiş hali; sürüm bir artar. Bitişe geçişte `ended_at` yazılır.
    static func changed(
        _ old: JourneyDTO,
        at date: Date,
        state: String? = nil,
        activePlanID: String? = nil,
        pendingPlanID: String?? = nil,
        checkpoint: CheckpointDTO? = nil
    ) -> JourneyDTO {
        let newState = state ?? old.state
        let finished = newState.flatMap(JourneyMapper.state(from:))?.isFinished ?? false
        return JourneyDTO(
            id: old.id, state: newState, activePlanID: activePlanID ?? old.activePlanID,
            pendingPlanID: pendingPlanID ?? old.pendingPlanID, version: (old.version ?? 0) + 1,
            lastCheckpoint: checkpoint ?? old.lastCheckpoint, createdAt: old.createdAt, updatedAt: date,
            endedAt: old.endedAt ?? (finished ? date : nil), originName: old.originName,
            destinationName: old.destinationName, distanceM: old.distanceM, totalDurationS: old.totalDurationS,
            chargeStopCount: old.chargeStopCount)
    }

    static func decoded<T: Decodable>(_ type: T.Type, _ request: URLRequest) -> T? {
        request.httpBody.flatMap { try? APIJSON.decoder().decode(type, from: $0) }
    }

    static func encoded(_ status: Int, _ value: some Encodable) -> FixtureTransport.Response {
        FixtureTransport.Response(status: status, body: (try? APIJSON.encoder().encode(value)) ?? Data())
    }
}
#endif
