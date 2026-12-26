import DesignSystem
import Localization
import MapEngine
import OnsarjDomain
import SwiftUI

/// Ana sayfada haritada gösterilen yer türü aramasının etiketi (`MapSearchChip`): aranırken bekleme göstergesi,
/// görünen bölgede yer yoksa "Bu bölgede bulunamadı", bağlantı yoksa ya da arama yapılamadıysa mesaj ve
/// "Tekrar dene".
struct HomePlaceSearchChip: View {
    let category: PlaceCategory
    let phase: HomePlaceSearch.Phase
    let onRetry: () -> Void
    let onClear: () -> Void

    var body: some View {
        MapSearchChip(
            icon: category.icon, title: Text(category.titleKey, bundle: .onsarj), status: status,
            clearLabel: Text("mapSearch.clear", bundle: .onsarj), onClear: onClear)
    }

    private var status: MapSearchChip.Status {
        switch phase {
        case .idle, .loaded:
            .none
        case .loading:
            .loading(Text("mapSearch.loading", bundle: .onsarj))
        case .empty:
            .note(Text("home.placeSearch.empty", bundle: .onsarj))
        case .failed(let isOffline):
            .failed(
                Text(isOffline ? "mapSearch.offline" : "mapSearch.failed", bundle: .onsarj),
                retryLabel: Text("common.retry", bundle: .onsarj), onRetry: onRetry)
        }
    }
}

#if DEBUG
#Preview("Ana sayfadaki arama etiketi") {
    VStack(alignment: .leading, spacing: Spacing.md) {
        HomePlaceSearchChip(category: .mosque, phase: .loading, onRetry: {}, onClear: {})
        HomePlaceSearchChip(category: .mosque, phase: .loaded, onRetry: {}, onClear: {})
        HomePlaceSearchChip(category: .hotel, phase: .empty, onRetry: {}, onClear: {})
        HomePlaceSearchChip(category: .cafe, phase: .failed(isOffline: true), onRetry: {}, onClear: {})
    }
    .padding(Spacing.screenMargin)
    .background(Theme.backgroundSubtle)
}
#endif
