import DesignSystem
import NavigationFeature
import OnsarjDomain
import SavedPlacesFeature
import SearchFeature
import SwiftUI

/// Navigasyon sürerken "Kaydedilenler" (alt menü): yalnızca kayıtlı yerler. Yer seçilince sayfa kapanır ve yer
/// navigasyonun yer kartında açılır ("Uğra"). Yer eklemek ana sayfadaki gibi: arama bu sayfanın üstünde kayıt kipinde
/// açılır, kayıttan sonra yerler yeniden yüklenir.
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
                onOpenPlan: { _ in },
                onOpenRecentPlan: { _ in },
                onOpenPlace: context.showPlace,
                onAddPlace: { placeSave = PlaceSaveRequest(kind: $0) }
            ),
            placesRevision: placesRevision,
            scope: .places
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
}
