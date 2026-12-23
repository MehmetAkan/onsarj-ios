import Foundation
import Networking
import OnsarjCore
import OnsarjDomain

/// Şarj duraklı plan, backend üzerinden (`Docs/Backend/routes.md` → Plan; API-6d).
///
/// **Akış:** `POST /plans` (kayıtlı plandan açıldıysa `POST /me/saved-plans/{id}/plans`; yeni `Idempotency-Key`) →
/// `GET /plans/{id}/events` (SSE; aşamalar `onStage`'e) → `completed` gelince `GET /plans/{id}` ve 6b eşlemesi. Akış
/// yeniden bağlanma hakkını bitirirse ya da koparsa durum `GET /plans/{id}?geometry=none` ile yoklanır. Toplam bekleme
/// `Timing.deadline`'ı aşarsa hesap iptal edilir ve `failed(retryable: true)` döner.
///
/// **İptal:** çağıran görev iptal edilince sunucudaki hesap `POST /plans/{id}/cancel` ile iptal edilir (sonucu
/// beklenmez); eşzamanlı 3 hesap sınırı böyle korunur.
///
/// **Tekrar:** `POST` bağlantı hatasında aynı anahtarla bir kez; `429 too_many_active_plans` sonrası `Retry-After`
/// kadar (en çok `Timing.busyRetryCap`) bekleyip bir kez yeniden denenir. Hata eşlemesi `mapped(_:missingPlan:)`.
public struct RemoteRoutePlanner: RoutePlanning, JourneyReplanning {
    /// Bekleme süreleri ve akış kuralı; testler kısaltır.
    struct Timing: Sendable {
        /// Akış koparsa durum yoklamasının aralığı.
        var pollInterval: Duration = .seconds(2)
        /// Planın toplam bekleme süresi.
        var deadline: Duration = .seconds(90)
        /// `429 too_many_active_plans` sonrası en uzun bekleme.
        var busyRetryCap: Duration = .seconds(5)
        /// Olay akışının izlenme kuralı.
        var streamPolicy = PlanEvent.policy
    }

    /// Bir durak için istenen en çok alternatif.
    static let alternativeLimit = 8

    private let client: APIClient
    private let timing: Timing
    private let log = Log(.routePlanning)

    public init(client: APIClient) {
        self.init(client: client, timing: Timing())
    }

    init(client: APIClient, timing: Timing) {
        self.client = client
        self.timing = timing
    }

    public func plan(
        _ request: RoutePlanRequest, onStage: @escaping @Sendable (RoutePlanStage) async -> Void
    ) async throws -> [RoutePlan] {
        let created = try await create(try Self.creation(for: request))
        guard let id = RoutePlanMapper.nonEmpty(created.id) else { throw RoutePlanError.unavailable }
        let reporter = StageReporter(onStage)
        if created.status == PlanDTO.queued { await reporter.report(.queued) }
        try await withTaskCancellationHandler {
            try await finish(id, startedAs: created, reporter: reporter)
        } onCancel: {
            cancelRemotely(id)
        }
        let final = try await send(PlanRequests.plan(id, geometry: .simplified), missingPlan: .expired)
        logIfInfeasible(final)
        return try RoutePlanMapper.plans(from: final, points: request.points)
    }

    /// Durağın sırası planın `waypoints` sırasıdır (6b); istek planın kendi kimliğiyle gider, `request` kullanılmaz.
    public func alternatives(
        for stopIndex: Int, in plan: RoutePlan, request: RoutePlanRequest
    ) async throws -> [StopAlternative] {
        guard plan.stops.indices.contains(stopIndex), plan.stops[stopIndex].isCharge else {
            throw RoutePlanError.unavailable
        }
        let dto = try await send(
            PlanRequests.alternatives(
                planID: plan.id.rawValue, waypointIndex: stopIndex, limit: Self.alternativeLimit),
            missingPlan: .expired)
        return try StopAlternativeMapper.alternatives(from: dto)
    }

    // MARK: - Yolda yeniden plan

    /// `POST /journeys/{id}/replans` ile başlar, plan hesabıyla aynı yoldan biter (akış, yoklama, süre sınırı).
    /// Noktalar yanıttaki planın kendisinden kurulur (`RoutePlanMapper.storedPlan`).
    public func replan(_ request: JourneyReplanRequest) async throws -> RoutePlan {
        let created = try await create(
            try PlanRequests.replan(JourneyReplanDTO(request), journeyID: request.journeyID.rawValue))
        guard let id = RoutePlanMapper.nonEmpty(created.id) else { throw RoutePlanError.unavailable }
        try await withTaskCancellationHandler {
            try await finish(id, startedAs: created, reporter: StageReporter { _ in })
        } onCancel: {
            cancelRemotely(id)
        }
        let final = try await send(PlanRequests.plan(id, geometry: .simplified), missingPlan: .expired)
        logIfInfeasible(final)
        guard final.feasibility == PlanDTO.feasible else { throw RoutePlanMapper.infeasibility(of: final) }
        return try RoutePlanMapper.storedPlan(from: final, id: id)
    }

    public func pendingPlan(_ id: RoutePlan.ID) async throws -> RoutePlan {
        let dto = try await send(PlanRequests.plan(id.rawValue, geometry: .simplified), missingPlan: .expired)
        guard dto.status == PlanDTO.succeeded else { throw RoutePlanError.failed(retryable: true) }
        guard dto.feasibility == PlanDTO.feasible else { throw RoutePlanMapper.infeasibility(of: dto) }
        return try RoutePlanMapper.storedPlan(from: dto, id: id.rawValue)
    }

    // MARK: - Hesabı başlatma

    /// Hesabı başlatan istek: kayıtlı plandan açıldıysa ve kısıt yoksa kayıtlı girdiyle
    /// (`POST /me/saved-plans/{id}/plans`), değilse `POST /plans`.
    static func creation(for request: RoutePlanRequest) throws -> APIRequest<PlanDTO> {
        let key = IdempotencyKey()
        if let savedPlanID = request.savedPlanID, request.constraints == .none {
            let body = SavedPlanRunDTO(
                userVehicleID: request.vehicleID.rawValue,
                startSocFraction: Double(request.startBatteryPercent) / 100)
            return try SavedPlanRequests.run(savedPlanID, body, key: key)
        }
        guard let body = PlanCreateDTO(request) else { throw RoutePlanError.unavailable }
        return try PlanRequests.create(body, key: key)
    }

    private func create(_ request: APIRequest<PlanDTO>) async throws -> PlanDTO {
        var retriedConnection = false
        var retriedBusy = false
        while true {
            do {
                return try await client.send(request)
            } catch let error as APIError {
                if error.isConnectionProblem, !retriedConnection {
                    retriedConnection = true
                    continue
                }
                if let wait = busyWait(after: error), !retriedBusy {
                    retriedBusy = true
                    try await Task.sleep(for: wait)
                    continue
                }
                log.error("Plan başlatılamadı: \(error.logSummary)")
                throw Self.mapped(error, missingPlan: .unavailable)
            }
        }
    }

    /// `429 too_many_active_plans` ise yeniden denemeden önceki bekleme.
    private func busyWait(after error: APIError) -> Duration? {
        guard case .server(let server) = error, server.httpStatus == 429, server.code == .tooManyActivePlans else {
            return nil
        }
        return min(server.retryAfter ?? timing.busyRetryCap, timing.busyRetryCap)
    }

    // MARK: - Bekleme

    /// Hesap bitene kadar bekler; başarıyla bittiyse döner. Süre aşılırsa hesap iptal edilir.
    private func finish(_ id: String, startedAs created: PlanDTO, reporter: StageReporter) async throws {
        guard created.status == PlanDTO.queued || created.status == PlanDTO.running else {
            return try Self.outcome(of: created)
        }
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask { try await follow(id, reporter: reporter) }
            group.addTask {
                try await Task.sleep(for: timing.deadline)
                log.error("Plan süresinde bitmedi")
                cancelRemotely(id)
                throw RoutePlanError.failed(retryable: true)
            }
            defer { group.cancelAll() }
            try await group.next()
        }
    }

    /// Olay akışını izler; akış uç olaysız biterse ya da koparsa yoklamaya geçer.
    private func follow(_ id: String, reporter: StageReporter) async throws {
        do {
            for try await event in client.events(PlanRequests.events(id), policy: timing.streamPolicy) {
                switch PlanEvent(event) {
                case .stage(let stage): await reporter.report(stage)
                case .completed: return
                case .failed, .cancelled:
                    return try Self.outcome(of: try await send(PlanRequests.plan(id, geometry: .omitted)))
                case nil: continue
                }
            }
            try Task.checkCancellation()
        } catch let error as APIError where error.isConnectionProblem {
            log.info("Plan akışı koptu, durum yoklanacak: \(error.logSummary)")
        } catch let error as APIError {
            log.error("Plan akışı açılamadı: \(error.logSummary)")
            throw Self.mapped(error, missingPlan: .expired)
        }
        try await poll(id)
    }

    private func poll(_ id: String) async throws {
        while true {
            try Task.checkCancellation()
            let dto = try await send(PlanRequests.plan(id, geometry: .omitted))
            guard dto.status == PlanDTO.queued || dto.status == PlanDTO.running else {
                return try Self.outcome(of: dto)
            }
            try await Task.sleep(for: timing.pollInterval)
        }
    }

    /// Bitmiş ama plan çıkmayan işi günlüğe yazar; ekrandaki "plan bulunamadı" / "ulaşılamıyor" mesajının
    /// backend'deki karşılığı bu satırla bulunur.
    private func logIfInfeasible(_ dto: PlanDTO) {
        guard dto.status == PlanDTO.succeeded, dto.feasibility != PlanDTO.feasible else { return }
        log.notice(RoutePlanMapper.infeasibilitySummary(of: dto))
    }

    /// Sunucudaki hesabı iptal eder; sonucu beklenmez (bitmiş planda etkisizdir).
    private func cancelRemotely(_ id: String) {
        Task { [client] in _ = try? await client.send(PlanRequests.cancel(id)) }
    }

    private func send<Response>(
        _ request: APIRequest<Response>, missingPlan: RoutePlanError = .expired
    ) async throws -> Response {
        do {
            return try await client.send(request)
        } catch let error as APIError {
            log.error("Plan isteği başarısız: \(error.logSummary)")
            throw Self.mapped(error, missingPlan: missingPlan)
        }
    }
}

/// Aşamaları sırayla ve birer kez bildirir; geriye giden ya da tekrarlanan aşama yok sayılır.
private actor StageReporter {
    private let onStage: @Sendable (RoutePlanStage) async -> Void
    private var last: RoutePlanStage?

    init(_ onStage: @escaping @Sendable (RoutePlanStage) async -> Void) {
        self.onStage = onStage
    }

    func report(_ stage: RoutePlanStage) async {
        guard last.map({ stage > $0 }) ?? true else { return }
        last = stage
        await onStage(stage)
    }
}
