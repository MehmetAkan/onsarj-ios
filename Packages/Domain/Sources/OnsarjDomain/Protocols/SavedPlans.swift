/// Kullanıcının kayıtlı planları. Yalnızca hesaplı kullanıcıya açıktır (K-30); misafirin listesi boştur.
/// Hatalar `SavedPlanError`.
public protocol SavedPlans: Sendable {
    /// Kayıtlar, en yeni başta.
    func savedPlans() async throws -> [SavedPlan]

    /// Hesaplanmış bir planı (önerilen ya da alternatif) adlandırıp kaydeder. Ad `SavedPlan.validName` ile
    /// doğrulanır; geçersizse istek gönderilmez ve `invalidName` fırlatılır.
    func save(_ planID: RoutePlan.ID, name: String) async throws -> SavedPlan

    /// Kaydı yeniden adlandırır; ad `save` gibi doğrulanır.
    func rename(_ id: SavedPlan.ID, to name: String) async throws -> SavedPlan

    /// Kaydı siler.
    func delete(_ id: SavedPlan.ID) async throws
}
