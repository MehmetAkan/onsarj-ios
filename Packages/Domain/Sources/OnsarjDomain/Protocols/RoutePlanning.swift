/// Şarj duraklı rota planının kaynağı (backend, CLAUDE.md 3).
public protocol RoutePlanning: Sendable {
    /// En çok üç alternatif; ilki önerilen ve seçili gelen plandır. Hata `RoutePlanError`; çağıran görev iptal
    /// edilirse `CancellationError` ve sunucudaki hesap da iptal edilir.
    /// - Parameter onStage: Hesabın her yeni aşamasında, sırayla çağrılır. Plan dönmeden önce son çağrı bitmiş olur.
    func plan(
        _ request: RoutePlanRequest, onStage: @escaping @Sendable (RoutePlanStage) async -> Void
    ) async throws -> [RoutePlan]

    /// `plan`'ın `stopIndex`'teki şarj durağının yerine geçebilecek, ulaşılabilir istasyonlar; `request` planı
    /// üreten istektir (kısıtlarıyla). Hata `RoutePlanError`.
    func alternatives(
        for stopIndex: Int, in plan: RoutePlan, request: RoutePlanRequest
    ) async throws -> [StopAlternative]
}

extension RoutePlanning {
    /// Aşamaları dinlemeden plan.
    public func plan(_ request: RoutePlanRequest) async throws -> [RoutePlan] {
        try await plan(request, onStage: { _ in })
    }
}
