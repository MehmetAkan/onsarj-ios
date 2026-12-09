/// Şarj duraklı rota planının kaynağı (backend, CLAUDE.md 3).
public protocol RoutePlanning: Sendable {
    /// En çok üç alternatif; ilki önerilen ve seçili gelen plandır. Hata `RoutePlanError`.
    func plan(_ request: RoutePlanRequest) async throws -> [RoutePlan]
}
