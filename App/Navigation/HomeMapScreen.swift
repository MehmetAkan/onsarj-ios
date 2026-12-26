import AuthFeature
import HomeMapFeature
import MapEngine
import OnsarjDomain
import ProfileFeature
import StationDetailFeature
import SwiftUI

/// Ana harita ekranı ve kapanışlarının `AppRouter` bağları; `RootView`'un ana sayfasının kökü.
struct HomeMapScreen: View {
    let dependencies: AppDependencies
    @Bindable var router: AppRouter
    /// Harita tercihi (Ayarlar → Ekran ve görünüm → Harita); değişince harita anında geçer.
    @AppStorage(MapPreference.kindStorageKey) private var storedMapKind = MapStyleKind.standard.rawValue
    @AppStorage(MapPreference.simplifiedNightStorageKey) private var storedSimplifiedNight = false

    /// Ana harita. Kategori çipi o türdeki yerleri haritada pinle gösterir. Arama sayfası büyük
    /// bir modal olarak açılır (K-25). Misafirde harita kaydırılır, yakınlaşır ve "Konumuma dön" çalışır; diğer her
    /// aksiyon küçük modalı açar (`performHomeAction`).
    var body: some View {
        HomeMapView(
            locationSource: dependencies.locationSource,
            vehicleRepository: dependencies.vehicleRepository,
            batteryLevelStore: dependencies.batteryLevelStore,
            stationRepository: dependencies.stationRepository,
            placeCategories: dependencies.placeCategories,
            savedPlaces: dependencies.savedPlaces,
            savedPlacesRevision: router.savedPlacesRevision,
            showsHomeShortcut: dependencies.authGate.access == .registered,
            onMenu: { performHomeAction { router.isSettingsPresented = true } },
            onSearchTapped: { performHomeAction { router.isSearchPresented = true } },
            onSavedPlace: { point in performHomeAction { router.homeShortcutSelected(point) } },
            onCategory: { category in performHomeAction { router.showPlacesOnMap(category) } },
            placeRequest: router.homePlaceRequest,
            onSearchPlaceTapped: router.searchPlaceSelected,
            onOptions: { performHomeAction { router.isPlanOptionsPresented = true } },
            onSavedPlans: { performHomeAction { router.isSavedItemsPresented = true } },
            onNearbyChargers: { origin in
                performHomeAction {
                    router.openNearbyStations(
                        from: origin.userLocation.map(StationListOrigin.userLocation) ?? .mapCenter(origin.mapCenter))
                }
            },
            onSwitchVehicle: { performHomeAction { router.garage = .vehicles } },
            onAddVehicle: { performHomeAction { router.garage = .addVehicle } },
            onPlaceTapped: { point in performHomeAction { router.placeTapped(point) } },
            selectedStation: Binding(get: { router.selectedStation }, set: mapSelectionChanged),
            presentedSheetTop: router.presentedSheetTop,
            hidesSheet: router.hidesHomeSheet,
            routePreview: router.routePreview,
            vehicleRevision: router.vehicleRevision,
            mapStyle: MapStyle(MapPreference(storedKind: storedMapKind, simplifiedNight: storedSimplifiedNight))
        )
    }

    /// Ana haritadaki bir aksiyon. Hedefler açıkken hiçbir şey yapılmaz (aynı anda iki sayfa sunulamaz); misafirde
    /// aksiyon yapılmaz, küçük modal açılır (K-30 ek notu).
    private func performHomeAction(_ action: () -> Void) {
        guard !router.isRouteOpen else { return }
        if dependencies.authGate.access == .guest {
            router.promptGuest()
        } else {
            action()
        }
    }

    /// Haritada pine ya da boş haritaya dokunuldu. Misafirde pin seçilmez, küçük modal açılır.
    private func mapSelectionChanged(_ station: Station?) {
        if station != nil, dependencies.authGate.access == .guest {
            if !router.isRouteOpen { router.promptGuest() }
            return
        }
        router.mapSelectionChanged(station)
    }
}
