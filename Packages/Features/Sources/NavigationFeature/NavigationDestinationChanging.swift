import OnsarjDomain

/// "Buraya": navigasyon sürerken hedefi değiştiren yeni planın kaynağı. Uygulamasını uygulama katmanı verir (plan
/// servisi ve garaj); özellik somut servisleri bilmez (CLAUDE.md 5.3 kural 2).
public protocol NavigationDestinationChanging: Sendable {
    /// Bulunulan konumdan yeni hedefe, etkin planın aracı ve tercihleriyle önerilen plan; kalkış şimdidir.
    /// Hata: plan alınamadı. Çağıran görev iptal edilirse hesap da iptal edilir.
    func plan(
        from position: GeoCoordinate, battery: BatteryLevel, to destination: RoutePoint, basis: RoutePlanBasis
    ) async throws -> RoutePlan
}
