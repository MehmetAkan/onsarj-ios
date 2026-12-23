import DesignSystem
import NavigationFeature
import OnsarjDomain
import SavedPlacesFeature
import SearchFeature
import SwiftUI

/// Navigasyon sürerken "Kaydedilenler" (alt menü): ana sayfadakiyle aynı sayfa (kayıtlı yerler, kayıtlı planlar, son
/// planlar). Yer seçilince sayfa kapanır ve yer navigasyonun yer kartında açılır ("Uğra", "Buraya"). Plan seçmek
/// yolculuğu değiştirmez: planın hedefi aynı yer kartında açılır, sürücü değişikliği kartta onaylar. Yer eklemek ana
/// sayfadaki gibi: arama bu sayfanın üstünde kayıt kipinde açılır, kayıttan sonra yerler yeniden yüklenir.
struct DriveSavedPlacesSheet: View {
    let dependencies: AppDependencies
    let context: NavigationMenuContext

    @State private var placeSave: PlaceSaveRequest?
    @State private var placesRevision = 0

    var body: some View {
        SavedItemsView(
            sources: SavedItemsSources(
                savedPlaces: dependencies.savedPlaces, savedPlans: dependencies.savedPlans,
                recentPlans: dependencies.recentPlans),
            actions: SavedItemsActions(
                onClose: context.dismiss,
                onOpenPlan: { showDestination(of: $0.routeDraft) },
                onOpenRecentPlan: { showDestination(of: $0.routeDraft) },
                onOpenPlace: context.showPlace,
                onAddPlace: { placeSave = PlaceSaveRequest(kind: $0) }
            ),
            placesRevision: placesRevision
        )
        .presentationDragIndicator(.visible)
        .onsarjDynamicTypeRange()
        .sheet(item: $placeSave) { request in
            SearchView(
                sources: dependencies.searchSources(),
                onClose: { placeSave = nil },
                onSubmit: { _ in },
                onSelect: { _ in },
                mode: .save(request.kind),
                onPlaceSaved: { _ in
                    placeSave = nil
                    placesRevision += 1
                }
            )
            .presentationDragIndicator(.visible)
            .onsarjDynamicTypeRange()
        }
    }

    /// Planın hedefi (taslağın son noktası) navigasyonun yer kartında açılır.
    private func showDestination(of draft: RouteDraft?) {
        guard let destination = draft?.points.last else { return }
        context.showPlace(destination)
    }
}
