/// Navigasyondaki planın cihazdaki kopyası (CLAUDE.md 5.5). Navigasyon başlarken plan backend'den alınıp cihaza
/// yazılır; uygulama yeniden açılınca yarım kalan yolculuk önce bu kopyayla sürer, bağlantı varsa kopya tazelenir.
/// Cihazda yalnızca son navigasyonun planı tutulur.
public protocol NavigationPlanStore: Sendable {
    /// Cihazdaki plan; yoksa ya da okunamazsa `nil`. Ağa çıkmaz.
    func storedPlan(_ id: RoutePlan.ID) async -> RoutePlan?

    /// Planı backend'den alır (`GET /plans/{id}`) ve cihazdaki kopyanın yerine yazar.
    /// - Throws: `RoutePlanError` (`offline`, `expired`, `unavailable`).
    @discardableResult
    func refreshPlan(_ id: RoutePlan.ID) async throws -> RoutePlan

    /// Cihazdaki kopyayı siler (yarım kalan yolculuk yoksa).
    func discardPlans() async
}
