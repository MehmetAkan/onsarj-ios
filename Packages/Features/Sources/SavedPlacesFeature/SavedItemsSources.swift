import OnsarjDomain

/// "Kaydedilenler" ekranının veri kaynakları. Somut uygulamalar uygulama katmanında bağlanır (CLAUDE.md 5.3 kural 2).
public struct SavedItemsSources {
    let savedPlaces: any SavedPlaces
    let savedPlans: any SavedPlans
    let recentPlans: any RecentPlans

    /// - Parameters:
    ///   - savedPlaces: Kayıtlı yerler.
    ///   - savedPlans: Kayıtlı planlar.
    ///   - recentPlans: Son planlar.
    public init(savedPlaces: any SavedPlaces, savedPlans: any SavedPlans, recentPlans: any RecentPlans) {
        self.savedPlaces = savedPlaces
        self.savedPlans = savedPlans
        self.recentPlans = recentPlans
    }
}

/// "Kaydedilenler" ekranının dışarı bildirdiği istekler (CLAUDE.md 5.3 kural 1).
public struct SavedItemsActions {
    let onClose: () -> Void
    let onOpenPlan: (SavedPlan) -> Void
    let onOpenRecentPlan: (RecentPlan) -> Void
    let onOpenPlace: (RoutePoint) -> Void
    let onAddPlace: (SavedPlace.Kind) -> Void

    /// - Parameters:
    ///   - onClose: X'e dokunuldu; ekran kapanmalı.
    ///   - onOpenPlan: Kayıtlı bir plan açılmak istendi; ekran kapanıp plan açılmalı.
    ///   - onOpenRecentPlan: Son plan açılmak istendi; ekran kapanıp Hedefler satırın noktalarıyla açılmalı ve plan
    ///     yeniden hesaplanmalı (`RecentPlan.routeDraft`).
    ///   - onOpenPlace: Kayıtlı bir yere rota istendi; ekran kapanıp Hedefler bu hedefle açılmalı. Ev ve işte
    ///     noktanın adı türün adıdır ("Ev").
    ///   - onAddPlace: Bu türde bir yer kaydedilmek (ev ve işte değiştirilmek) istendi; kaydedilecek yer aramada
    ///     seçilir. Kayıt bitince ekran `placesRevision` artırılarak yenilenir.
    public init(
        onClose: @escaping () -> Void,
        onOpenPlan: @escaping (SavedPlan) -> Void,
        onOpenRecentPlan: @escaping (RecentPlan) -> Void,
        onOpenPlace: @escaping (RoutePoint) -> Void,
        onAddPlace: @escaping (SavedPlace.Kind) -> Void
    ) {
        self.onClose = onClose
        self.onOpenPlan = onOpenPlan
        self.onOpenRecentPlan = onOpenRecentPlan
        self.onOpenPlace = onOpenPlace
        self.onAddPlace = onAddPlace
    }
}
