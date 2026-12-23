import Networking
import OnsarjDomain

extension RemoteRoutePlanner {
    /// Bitmiş işin sonucu: `succeeded` döner; `failed` `failure.retryable`'a göre (yoksa yeniden denenebilir);
    /// `cancelled` bu görev iptal edildiyse `CancellationError`, değilse yeniden denenebilir hata.
    static func outcome(of dto: PlanDTO) throws {
        switch dto.status {
        case PlanDTO.succeeded:
            return
        case PlanDTO.failed:
            throw RoutePlanError.failed(retryable: dto.failure?.retryable ?? true)
        case PlanDTO.cancelled:
            try Task.checkCancellation()
            throw RoutePlanError.failed(retryable: true)
        default:
            throw RoutePlanError.unavailable
        }
    }

    /// Ağ hatasının plan hatası. `404` çağrıya göre değişir: plan uç noktalarında plan artık yok (`expired`),
    /// başlatmada araç bulunamadı (`unavailable`).
    ///
    /// | Hata | Sonuç |
    /// |---|---|
    /// | Bağlantı yok, zaman aşımı, taşıma | `offline` |
    /// | `429` | `rateLimited(retryAfter:)` |
    /// | `503` (`planner_busy`) | `failed(retryable: true)` |
    /// | `410` | `expired` |
    /// | `403 registration_required` | `unavailable`; misafir modalı istemcinin genel sinyaliyle açılır (K-30) |
    /// | `422`, alan `soc_fraction` (yolda yeniden plan, batarya tahmin edilemedi) | `batteryRequired` |
    /// | Diğerleri | `unavailable` |
    static func mapped(_ error: APIError, missingPlan: RoutePlanError) -> RoutePlanError {
        switch error {
        case .offline, .timedOut, .transport:
            return .offline
        case .configurationMissing, .undecodable:
            return .unavailable
        case .server(let server):
            return mapped(server, missingPlan: missingPlan)
        }
    }

    private static func mapped(_ server: APIServerError, missingPlan: RoutePlanError) -> RoutePlanError {
        switch server.httpStatus {
        case 429: return .rateLimited(retryAfter: server.retryAfter)
        case 503: return .failed(retryable: true)
        case 410: return .expired
        case 404: return missingPlan
        case 422 where server.fields[JourneyReplanDTO.CodingKeys.socFraction.rawValue] != nil:
            return .batteryRequired
        default: return .unavailable
        }
    }
}

extension APIErrorCode {
    /// Kullanıcının aynı anda çalışan hesap sınırı (3) aşıldı.
    static let tooManyActivePlans = APIErrorCode(rawValue: "too_many_active_plans")
}
