/// Şarj duraklı rota planının kaynağı (backend, CLAUDE.md 3).
public protocol RoutePlanning: Sendable {
    /// En çok üç alternatif; ilki önerilen ve seçili gelen plandır. Hata `RoutePlanError`.
    func plan(_ request: RoutePlanRequest) async throws -> [RoutePlan]

    /// `plan`'ın `stopIndex`'teki şarj durağının yerine geçebilecek, ulaşılabilir istasyonlar; `request` planı
    /// üreten istektir (kısıtlarıyla). Hata `RoutePlanError`.
    func alternatives(
        for stopIndex: Int, in plan: RoutePlan, request: RoutePlanRequest
    ) async throws -> [StopAlternative]
}
