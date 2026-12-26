import DesignSystem
import Localization
import MapEngine
import OnsarjDomain
import SwiftUI

/// Navigasyonda haritada gösterilen aramanın etiketi (`MapSearchChip`): aramanın durumunu rotaya göre söyler. Rotanın
/// önünde yer yoksa "Rotanın önünde bulunamadı", yalnızca rotanın dışında sonuç varsa "Rotada yok, yakındakiler",
/// bağlantı yoksa ya da arama yapılamadıysa mesaj ve "Tekrar dene".
struct RouteSearchChip: View {
    let category: PlaceCategory
    let phase: RoutePlaceSearch.Phase
    let onRetry: () -> Void
    let onClear: () -> Void

    var body: some View {
        MapSearchChip(
            icon: category.icon, title: Text(category.titleKey, bundle: .onsarj), status: status,
            clearLabel: Text("mapSearch.clear", bundle: .onsarj), onClear: onClear)
    }

    private var status: MapSearchChip.Status {
        switch phase {
        case .idle, .loaded(hasOnRoute: true):
            .none
        case .loading:
            .loading(Text("mapSearch.loading", bundle: .onsarj))
        case .loaded(hasOnRoute: false):
            .note(Text("navigation.search.nearbyOnly", bundle: .onsarj))
        case .empty:
            .note(Text("navigation.search.empty", bundle: .onsarj))
        case .failed(let isOffline):
            .failed(
                Text(isOffline ? "mapSearch.offline" : "mapSearch.failed", bundle: .onsarj),
                retryLabel: Text("common.retry", bundle: .onsarj), onRetry: onRetry)
        }
    }
}

#if DEBUG
#Preview("Navigasyondaki arama etiketi") {
    VStack(alignment: .leading, spacing: Spacing.md) {
        RouteSearchChip(category: .pharmacy, phase: .loading, onRetry: {}, onClear: {})
        RouteSearchChip(category: .pharmacy, phase: .loaded(hasOnRoute: true), onRetry: {}, onClear: {})
        RouteSearchChip(category: .cafe, phase: .loaded(hasOnRoute: false), onRetry: {}, onClear: {})
        RouteSearchChip(category: .atm, phase: .empty, onRetry: {}, onClear: {})
        RouteSearchChip(category: .restaurant, phase: .failed(isOffline: true), onRetry: {}, onClear: {})
    }
    .padding(Spacing.screenMargin)
    .background(Theme.backgroundSubtle)
}
#endif
