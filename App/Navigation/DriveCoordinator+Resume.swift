import Foundation
import OnsarjCore
import OnsarjDomain

/// Açılışta yarım kalan yolculuk (CLAUDE.md 5.5).
///
/// Yolculuk önce cihazdan okunur; bağlantı varsa sunucudaki hali esas alınır (bitmişse sorulmaz). Plan önce
/// cihazdaki kopyadan gelir ve arka planda backend'den tazelenir; kopya yoksa backend'den istenir. Plan hiçbir yerden
/// alınamazsa sorulmaz, bir sonraki açılışta yeniden denenir.
extension DriveCoordinator {
    /// Yarım kalan yolculuk varsa `resumable`'ı doldurur; ekran açıkken ya da soru zaten sorulurken bir şey yapmaz.
    /// Oturum hazırlanmadan aranmaz (`startBackend`).
    func findResumable(dependencies: AppDependencies) async {
        defer { hasCheckedResumable = true }
        await dependencies.startBackend()
        guard screen == nil, resumable == nil else { return }
        let store = dependencies.navigationPlans
        guard let journey = await Self.activeJourney(in: dependencies.journeys) else {
            await store.discardPlans()
            return
        }
        let planID = journey.activePlanID
        if let stored = await store.storedPlan(planID) {
            resumable = ResumableJourney(journey: journey, plan: stored)
            if let fresh = try? await store.refreshPlan(planID), resumable?.journey.id == journey.id {
                resumable = ResumableJourney(journey: journey, plan: fresh)
            }
        } else if let fetched = try? await store.refreshPlan(planID) {
            resumable = ResumableJourney(journey: journey, plan: fetched)
        } else {
            Log(.journeys).notice("Yarım kalan yolculuğun planı alınamadı")
        }
    }

    /// Araçtaki açılış listesi için yarım kalan yolculuk: telefondaki soruyu açmaz (`resumable`'a yazmaz). Telefonda
    /// soru "Vazgeç"le kapatıldıysa aynı açılışta yeniden çıkmaz; araçtaki satır yine gösterilir. Plan önce
    /// backend'den, olmazsa cihazdaki kopyadan gelir.
    func lookUpResumable(dependencies: AppDependencies) async -> ResumableJourney? {
        await dependencies.startBackend()
        guard screen == nil else { return nil }
        if let resumable { return resumable }
        let store = dependencies.navigationPlans
        guard let journey = await Self.activeJourney(in: dependencies.journeys) else { return nil }
        let planID = journey.activePlanID
        if let fresh = try? await store.refreshPlan(planID) { return ResumableJourney(journey: journey, plan: fresh) }
        if let stored = await store.storedPlan(planID) { return ResumableJourney(journey: journey, plan: stored) }
        return nil
    }

    /// "Devam et": navigasyon sıradaki duraktan sürer.
    func resume(_ resumable: ResumableJourney, dependencies: AppDependencies) {
        self.resumable = nil
        open(resumable.journey, plan: resumable.plan, dependencies: dependencies)
    }

    /// "Vazgeç" (sistemin eklediği düğme): yolculuk olduğu gibi kalır; soru bir sonraki açılışta yeniden sorulur.
    /// Soru hangi düğmeyle kapanırsa kapansın çağrılır; diğer düğmeler sorulan yolculuğu parametre olarak alır.
    func postponeResumable() {
        resumable = nil
    }

    /// "Bitir": yolculuk iptal edilir ve plan kopyası silinir. Bağlantı yoksa yolculuk sunucuda yarım kalır; bir
    /// sonraki açılışta yeniden sorulur.
    func end(_ resumable: ResumableJourney, dependencies: AppDependencies) async {
        self.resumable = nil
        let journey = resumable.journey
        do {
            _ = try await dependencies.journeys.perform(.cancel, on: journey.id, expectedVersion: nil)
            await dependencies.navigationPlans.discardPlans()
        } catch {
            Log(.journeys).notice("Yarım kalan yolculuk bitirilemedi: \(error)")
        }
    }

    /// Bitmemiş yolculuk: cihazdaki kayıt ya da (kayıt yoksa) sunucudaki etkin liste. Sunucu bitmiş ya da bilinmeyen
    /// derse yoktur; bağlantı yoksa cihazdaki kayıt geçerlidir.
    private static func activeJourney(in journeys: any JourneyRepository) async -> Journey? {
        let candidate: Journey
        if let local = await journeys.lastKnownActiveJourney() {
            candidate = local
        } else if let listed = try? await journeys.journeys(activeOnly: true).first {
            candidate = listed.journey
        } else {
            return nil
        }
        do {
            let current = try await journeys.journey(candidate.id)
            return current.state.isFinished ? nil : current
        } catch JourneyError.offline {
            return candidate
        } catch {
            return nil
        }
    }
}

/// Açılışta sürdürülmesi sorulan yolculuk ve planı.
struct ResumableJourney {
    let journey: Journey
    let plan: RoutePlan

    /// Hedefin adı; soru metninde kullanılır.
    var destinationName: String? {
        guard case .destination(let point) = plan.stops.last?.kind else { return nil }
        return point.displayName.flatMap { $0.isEmpty ? nil : $0 }
    }
}
