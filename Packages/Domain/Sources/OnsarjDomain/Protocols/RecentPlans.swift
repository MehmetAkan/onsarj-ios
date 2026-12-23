/// Kullanıcının son planları (`/me/recent-plans`). Liste cihazda tutulmaz; misafirin listesi boştur. Hatalar
/// `SavedPlanError` (`notFound`, `offline`, `unavailable`, `registrationRequired`).
public protocol RecentPlans: Sendable {
    /// Son planlar, en yeni başta; en çok 20.
    func recentPlans() async throws -> [RecentPlan]

    /// Satırı listeden kaldırır; planın kendisi silinmez.
    func delete(_ id: RoutePlan.ID) async throws
}
