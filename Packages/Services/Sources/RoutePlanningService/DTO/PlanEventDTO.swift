// Şema yok: olayların `data` biçimi `GET /plans/{id}/events` açıklamasındaki tablodadır
// (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import Foundation
import Networking
import OnsarjDomain

/// Plan ilerleme olayının `data` gövdesi. Alanlar isteğe bağlı çözülür.
struct PlanEventDTO: Codable {
    /// `PlanStatus`.
    let jobStatus: String?
    /// Yalnızca `stage` olayında: `routing | optimizing | verifying`.
    let stage: String?
    /// Yalnızca `failed` olayında: `timeout | internal_error | provider_unavailable`.
    let failureReason: String?

    enum CodingKeys: String, CodingKey {
        case stage
        case jobStatus = "job_status"
        case failureReason = "failure_reason"
    }
}

/// Plan ilerleme olayının anlamı.
enum PlanEvent: Equatable {
    case stage(RoutePlanStage)
    case completed
    case failed
    case cancelled

    static let terminalNames: Set<String> = ["completed", "failed", "cancelled"]

    /// Akışın izlenme kuralı: uç olaydan sonra kapanır; yeniden bağlanma `EventStreamPolicy` varsayılanlarıyla.
    static let policy = EventStreamPolicy { terminalNames.contains($0.event) }

    /// Olayın anlamı; tanınmayan olay ya da aşama `nil` (yok sayılır, backend yeni değer ekleyebilir).
    init?(_ event: ServerSentEvent) {
        switch event.event {
        case "queued":
            self = .stage(.queued)
        case "stage":
            let dto = try? JSONDecoder().decode(PlanEventDTO.self, from: Data(event.data.utf8))
            guard let stage = dto?.stage.flatMap(Self.stage(from:)) else { return nil }
            self = .stage(stage)
        case "completed": self = .completed
        case "failed": self = .failed
        case "cancelled": self = .cancelled
        default: return nil
        }
    }

    static func stage(from value: String) -> RoutePlanStage? {
        switch value {
        case "routing": .routing
        case "optimizing": .optimizing
        case "verifying": .verifying
        default: nil
        }
    }
}
