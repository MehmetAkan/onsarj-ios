import OnsarjCore
import OnsarjDomain

/// Yolda yeniden plan: hesabı ister (`JourneyReplanning`) ve sonucu yolculuğa uygular (`applyPlan`).
///
/// - Yeni istek, süren hesabı iptal eder; yalnızca en son isteğin sonucu döner.
/// - Hata (bağlantı yok, plan uygulanamaz, `stale_plan`) sessizdir: `nil`/`false` döner, navigasyon mevcut planla
///   sürer (CLAUDE.md 5.5). Sunucu bataryayı tahmin edemediyse (`batteryRequired`) bu ayrıca bildirilir.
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

    /// Hesabın sonucu.
    enum Outcome: Equatable {
        case plan(RoutePlan)
        /// Batarya verilmedi ve sunucu tahmin edemedi; sürücüye sorulup istek yinelenir.
        case batteryRequired
        /// Hesap alınamadı ya da daha yeni bir istekle geçersiz kaldı.
        case failed
    }

    /// Hesabı başlatır ve bitmesini bekler.
    /// - Returns: Yeni plan; hesap alınamadıysa ya da daha yeni bir istekle geçersiz kaldıysa `nil`.
    func replan(_ request: JourneyReplanRequest) async -> RoutePlan? {
        guard case .plan(let plan) = await outcome(of: request) else { return nil }
        return plan
    }

    /// Hesabı başlatır ve sonucunu döner; yeni hesap süreni iptal eder.
    func outcome(of request: JourneyReplanRequest) async -> Outcome {
        running?.cancel()
        let replanner = replanner
        let task = Task { try await replanner.replan(request) }
        running = task
        defer { if running == task { running = nil } }
        do {
            let plan = try await task.value
            return task.isCancelled ? .failed : .plan(plan)
        } catch {
            if task.isCancelled { return .failed }
            if error as? RoutePlanError == .batteryRequired { return .batteryRequired }
            log.notice("Yeni plan alınamadı: \(error)")
            return .failed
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

    /// Sunucunun yolculuğa yazdığı bekleyen plan (öneri için); alınamazsa `nil`.
    func pendingPlan(_ id: RoutePlan.ID) async -> RoutePlan? {
        do {
            return try await replanner.pendingPlan(id)
        } catch {
            log.notice("Bekleyen plan alınamadı: \(error)")
            return nil
        }
    }

    /// Süren hesabı iptal eder (navigasyon bitti).
    func cancel() {
        running?.cancel()
        running = nil
    }
}
