import DesignSystem
import OnsarjDomain
import RoutePlanningFeature
import SavedPlacesFeature
import SearchFeature
import SwiftUI

/// "Kaydedilenler" (yer imi düğmesi). Kayıtlı plan seçilince modal kapanır, Hedefler kaydın noktalarıyla açılır ve
/// plan kendiliğinden hesaplanır; kayıtlı yer seçilince Hedefler "Benim konumum → yer" ile açılır. Yer eklemek için
/// arama bu modalın üstünde kayıt kipinde açılır; yer kaydedilince arama kapanır ve yerler yeniden yüklenir.
struct SavedItemsSheet: View {
    let dependencies: AppDependencies
    @Bindable var router: AppRouter

    var body: some View {
        SavedItemsView(
            sources: SavedItemsSources(
                savedPlaces: dependencies.savedPlaces, savedPlans: dependencies.savedPlans,
                recentPlans: dependencies.recentPlans),
            actions: SavedItemsActions(
                onClose: { router.isSavedItemsPresented = false },
                onOpenPlan: openSavedPlan,
                onOpenRecentPlan: openRecentPlan,
                onOpenPlace: router.savedPlaceSelected,
                onAddPlace: { router.placeSave = PlaceSaveRequest(kind: $0) }
            ),
            placesRevision: router.savedPlacesRevision
        )
        .presentationDragIndicator(.visible)
        .onsarjDynamicTypeRange()
        .sheet(item: $router.placeSave) { request in
            SearchView(
                sources: dependencies.searchSources(),
                onClose: { router.placeSave = nil },
                onSubmit: { _ in },
                onSelect: { _ in },
                mode: .save(request.kind),
                onPlaceSaved: { _ in router.placeSaved() }
            )
            .presentationDragIndicator(.visible)
            .onsarjDynamicTypeRange()
        }
    }

    /// Son plan: Hedefler satırın noktalarıyla açılır, plan `POST /plans` ile güncel araç ve tercihlerle hesaplanır.
    private func openRecentPlan(_ plan: RecentPlan) {
        guard let draft = plan.routeDraft else { return }
        router.savedPlanSelected(SavedPlanLaunch(draft: draft, savedPlanID: nil))
    }

    /// Kayıtlı plan: başlangıcı "Benim konumum" değilse plan kayıtlı girdiden hesaplanır.
    private func openSavedPlan(_ plan: SavedPlan) {
        guard let draft = plan.routeDraft else { return }
        router.savedPlanSelected(
            SavedPlanLaunch(draft: draft, savedPlanID: plan.startsAtCurrentLocation ? nil : plan.id))
    }
}
