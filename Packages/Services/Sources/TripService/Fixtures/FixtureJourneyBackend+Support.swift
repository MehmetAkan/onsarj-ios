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

    /// Haber alınmayan yolculuğun kapanma süresi (sözleşme 1.5.0, `POST /journeys`): `created` ve `navigating`
    /// durumunda 12 saat, `at_charger`, `charging` ve `paused` durumunda 36 saat konum ya da eylem gelmezse.
    static func abandonmentInterval(of state: JourneyState) -> TimeInterval {
        let hours: Double = state == .created || state == .navigating ? 12 : 36
        return hours * 3600
    }

    /// Süresi dolmuşsa sunucunun kapattığı hali (`state: cancelled`, `end_reason: abandoned`), dolmamışsa `nil`.
    static func abandoned(_ journey: JourneyDTO, at date: Date) -> JourneyDTO? {
        guard let state = journey.state.flatMap(JourneyMapper.state(from:)), !state.isFinished,
            let updatedAt = journey.updatedAt,
            date.timeIntervalSince(updatedAt) > abandonmentInterval(of: state)
        else { return nil }
        return changed(journey, at: date, state: "cancelled", endReason: "abandoned")
    }

    /// Yolculuğun değişmiş hali; sürüm bir artar. Bitişe geçişte `ended_at` ve `end_reason` yazılır (verilmezse
    /// durumun adı: `completed` ya da `cancelled`).
    static func changed(
        _ old: JourneyDTO,
        at date: Date,
        state: String? = nil,
        endReason: String? = nil,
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
            endedAt: old.endedAt ?? (finished ? date : nil),
            endReason: old.endReason ?? (finished ? endReason ?? newState : nil), originName: old.originName,
            destinationName: old.destinationName, distanceM: old.distanceM, totalDurationS: old.totalDurationS,
            chargeStopCount: old.chargeStopCount)
    }

    static func decoded<T: Decodable>(_ type: T.Type, _ request: URLRequest) -> T? {
        request.httpBody.flatMap { try? APIJSON.decoder().decode(type, from: $0) }
    }

    static func encoded(_ status: Int, _ value: some Encodable) -> FixtureTransport.Response {
        FixtureTransport.Response(status: status, body: (try? APIJSON.encoder().encode(value)) ?? Data())
    }

    /// Olay verisi (`data:`) olarak JSON metni.
    static func json(_ value: some Encodable) -> String {
        (try? APIJSON.encoder().encode(value)).flatMap { String(data: $0, encoding: .utf8) } ?? "null"
    }
}
#endif
