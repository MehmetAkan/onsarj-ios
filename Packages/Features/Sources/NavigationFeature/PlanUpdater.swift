import OnsarjCore
import OnsarjDomain

/// Yolda yeniden plan: hesabı ister (`JourneyReplanning`) ve sonucu yolculuğa uygular (`applyPlan`).
///
/// - Yeni istek, süren hesabı iptal eder; yalnızca en son isteğin sonucu döner.
/// - Hata (bağlantı yok, plan uygulanamaz, `stale_plan`) sessizdir: `nil`/`false` döner, navigasyon mevcut planla
///   sürer (CLAUDE.md 5.5).
@MainActor
final class PlanUpdater {
    private let replanner: any JourneyReplanning
    private let journeys: any JourneyRepository
    private let sync: JourneySync
    private var running: Task<RoutePlan, any Error>?
    private let log = Log(.journeys)

    init(replanner: any JourneyReplanning, journeys: any JourneyRepository, sync: JourneySync) {
        self.replanner = replanner
        self.journeys = journeys
        self.sync = sync
    }

    /// Hesabı başlatır ve bitmesini bekler.
    /// - Returns: Yeni plan; hesap alınamadıysa ya da daha yeni bir istekle geçersiz kaldıysa `nil`.
    func replan(_ request: JourneyReplanRequest) async -> RoutePlan? {
        let replanner = replanner
        return await compute { try await replanner.replan(request) }
    }

    /// Bir plan hesabını (yolda yeniden plan ya da yeni hedef, "Buraya") aynı kurallarla yürütür: yeni hesap süreni
    /// iptal eder, hata sessizdir.
    func compute(_ work: @escaping @Sendable () async throws -> RoutePlan) async -> RoutePlan? {
        running?.cancel()
        let task = Task { try await work() }
        running = task
        defer { if running == task { running = nil } }
        do {
            let plan = try await task.value
            return task.isCancelled ? nil : plan
        } catch {
            if !task.isCancelled { log.notice("Yeni plan alınamadı: \(error)") }
            return nil
        }
    }

    /// Planı yolculuğun etkin planı yapar.
    /// - Returns: Uygulandı mı; uygulanamadıysa mevcut plan sürer.
    func apply(_ plan: RoutePlan) async -> Bool {
        do {
            sync.adopt(try await journeys.applyPlan(plan.id, to: sync.journey.id))
            return true
        } catch {
            log.notice("Yeni plan uygulanamadı: \(error)")
            return false
        }
    }

    /// Süren hesabı iptal eder (navigasyon bitti).
    func cancel() {
        running?.cancel()
        running = nil
    }
}
