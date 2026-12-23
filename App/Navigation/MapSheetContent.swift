import OnsarjDomain
import PlaceDetailFeature
import StationDetailFeature
import SwiftUI

/// Haritanın üstündeki sayfanın içeriği: pinden açılan istasyon detayı, şimşekten açılan yakındaki istasyonlar
/// listesi, kategori çipinden açılan yakındaki yerler listesi ya da haritada dokunulan yerin kartı (ayrıntısı
/// backend'den, `PlaceDetailsSection`).
/// Sunumu (kademe, arkadaki harita) `RootView` yapar.
struct MapSheetContent: View {
    let dependencies: AppDependencies
    @Bindable var router: AppRouter
    /// Yer kartı kısayken içeriğinin yüksekliği değişti; sayfa bu boyda açılır.
    let onPlaceCardHeightChange: (CGFloat) -> Void

    var body: some View {
        Group {
            switch router.stationSheet {
            case .detail:
                if let station = router.selectedStation {
                    StationDetailView(
                        station: station,
                        sources: dependencies.stationDetailSources,
                        onClose: router.closeStationSheet,
                        onDirections: router.directionsRequested
                    )
                    .id(station.id)
                }
            case .list(let origin):
                StationListView(
                    origin: origin,
                    filters: router.stationListFilters,
                    sources: dependencies.stationDetailSources,
                    vehicleRepository: dependencies.vehicleRepository,
                    networkCatalog: dependencies.chargingNetworkCatalog,
                    onFiltersChange: { router.stationListFilters = $0 },
                    onSelectionChange: router.listSelectionChanged,
                    onClose: router.closeStationSheet,
                    onDirections: router.directionsRequested
                )
            case .place(let point):
                PlaceDetailView(
                    point: point,
                    isLoadingDetails: router.placeDetailsPhase == .searching,
                    isExpanded: isPlaceExpanded,
                    onClose: router.closeStationSheet,
                    onDirections: router.placeDirectionsRequested
                ) {
                    PlaceDetailsSection(point: point, provider: dependencies.placeDetails) { status in
                        router.placeDetailsPhaseChanged(PlaceDetailsPhase(status))
                    }
                }
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: { height in
                    // Kısa kartın içerik boyu; sayfa bu boyda açılır.
                    if !isPlaceExpanded { onPlaceCardHeightChange(height) }
                }
                .id(point.id)
            case .places(let category, let center):
                CategoryPlacesView(
                    model: CategoryPlacesModel(
                        category: category, center: center, source: dependencies.placeCategories),
                    onSelect: router.categoryPlaceSelected,
                    onClose: router.closeStationSheet
                )
                .id(category)
            case nil:
                EmptyView()
            }
        }
    }

    /// Yer kartı ayrıntılarla büyüdü mü.
    private var isPlaceExpanded: Bool {
        router.placeDetailsPhase == .shown
    }
}

extension PlaceDetailsPhase {
    init(_ status: PlaceDetailsSection.Status) {
        switch status {
        case .searching: self = .searching
        case .shown: self = .shown
        case .hidden: self = .hidden
        }
    }
}
