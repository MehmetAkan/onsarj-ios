import CoreLocation
import DesignSystem
import Localization
import LocationKit
import MapEngine
import OnsarjDomain
import SwiftUI
import UIKit

/// Ana harita ekranı.
///
/// İki bağımsız katmandan oluşur:
/// - **Arka plan:** tam ekran harita ve sağ üstte menü butonu; menü hiç hareket etmez. Mapbox logosu
///   Mapbox'ın varsayılan yerinde (sol alt, alt sayfanın arkası) sabit durur.
/// - **Ön katman:** iki kademeli alt sayfa (`HomeBottomSheet`, `DetentSheet` üzerine, K-25) ve sağ kenarda
///   üst üste iki yüzen buton (yakındaki istasyonlar, altında konumuma dön). Butonlar sayfanın üst kenarının
///   hemen üstünde durur ve sayfayı sürüklerken parmakla birlikte izler. Mapbox'ın bilgi (i) butonu sol
///   kenarda, konumuma dön ile aynı yükseklikte durur ve onunla birlikte kayar (`MapControlsLayout`). Sayfa
///   yalnızca kendi alanındaki dokunuşları alır. Alt sayfada araç kartı (`VehicleCard`) durur.
///
/// Haritada şarj istasyonları kümelenerek gösterilir (`StationFeed`). Pine dokununca pin seçilir, harita
/// onu alt sayfanın ve butonların üstünde kalan alanın ortasına getirir; seçim `selectedStation` bağına yazılır.
/// Boş haritaya dokununca seçim kalkar. Seçimin ne açacağına uygulama katmanı karar verir.
///
/// **Yer türü araması** (`HomePlaceSearch`): kategori kartı ya da aramadaki kategori uygulama katmanından istek olarak
/// gelir (`placeRequest`). Arama haritanın görünen ortasında yapılır; sonuçlar istasyonların üstünde pin ve adla
/// çizilir, alt sayfa küçük kademeye iner ve kamera sonuçları kullanıcının konumuyla birlikte sığdırır. Sayfanın
/// üstünde aramanın etiketi (`MapSearchChip`) durumu söyler; "×" aramayı kaldırır. Pine dokununca yerin kartı açılır
/// (`onSearchPlaceTapped`), kart kapansa da pinler kalır. Hedefler açılınca (rota önizlemesi gelince) arama kalkar.
///
/// Uygulama katmanı bir rota önizlemesi verirse (`routePreview`, Hedefler açıkken) harita çizgiyi ve noktaları
/// çizer ve rotayı üstteki sayfanın dışında kalan alana sığdırır. Ana sayfanın yerleşimi değişmez.
///
/// Ekran kendi geçişini yapmaz (CLAUDE.md 5.3 kural 1); kullanıcının isteklerini kapanışlarla
/// dışarı bildirir. Harita stilini (`mapStyle`, Ayarlar'daki harita türü ve sade gece) uygulama katmanı verir; stil
/// uygulamanın temasını izler.
public struct HomeMapView: View {
    @State private var model: HomeMapModel
    @State private var vehicleCard: VehicleCardModel
    @State private var homeShortcut: HomeShortcutModel
    @Environment(\.openURL) private var openURL
    /// Haritanın alt kenarı ve sayfanın üstündeki butonların üst kenarı (global); aradaki şerit haritanın
    /// kapanan kısmıdır. Butonların alt kenarı (konumuma dön) Mapbox'ın bilgi butonunu hizalar.
    @State private var mapBottom: CGFloat = 0
    @State private var bottomButtonsTop: CGFloat = 0
    @State private var bottomButtonsBottom: CGFloat = 0
    /// Üstte açık sayfanın (istasyon, Hedefler) yerleşmiş üst kenarı (global); ölçüm durulunca güncellenir.
    @State private var settledSheetTop: CGFloat?
    @State private var placeSearch: HomePlaceSearch

    private let onMenu: () -> Void
    private let onSearchTapped: () -> Void
    private let onCategory: (PlaceCategory) -> Void
    private let placeRequest: HomePlaceRequest?
    private let onSearchPlaceTapped: (RoutePoint) -> Void
    private let onSavedPlace: (RoutePoint) -> Void
    private let savedPlacesRevision: Int
    private let showsHomeShortcut: Bool
    private let onOptions: () -> Void
    private let onSavedPlans: () -> Void
    private let onNearbyChargers: (NearbyStationsOrigin) -> Void
    private let onSwitchVehicle: () -> Void
    private let vehicleRevision: Int
    private let onAddVehicle: () -> Void
    private let onPlaceTapped: ((RoutePoint) -> Void)?
    @Binding private var selectedStation: Station?
    private let presentedSheetTop: CGFloat?
    private let hidesSheet: Bool
    private let routePreview: MapRoutePreview?
    private let mapStyle: MapStyle

    init(
        model: HomeMapModel,
        vehicleCard: VehicleCardModel,
        homeShortcut: HomeShortcutModel = HomeShortcutModel(savedPlaces: nil),
        placeSearch: HomePlaceSearch = HomePlaceSearch(source: nil),
        savedPlacesRevision: Int = 0,
        showsHomeShortcut: Bool = false,
        onMenu: @escaping () -> Void = {},
        onSearchTapped: @escaping () -> Void = {},
        onSavedPlace: @escaping (RoutePoint) -> Void = { _ in },
        onCategory: @escaping (PlaceCategory) -> Void = { _ in },
        placeRequest: HomePlaceRequest? = nil,
        onSearchPlaceTapped: @escaping (RoutePoint) -> Void = { _ in },
        onOptions: @escaping () -> Void = {},
        onSavedPlans: @escaping () -> Void = {},
        onNearbyChargers: @escaping (NearbyStationsOrigin) -> Void = { _ in },
        onSwitchVehicle: @escaping () -> Void = {},
        onAddVehicle: @escaping () -> Void = {},
        onPlaceTapped: ((RoutePoint) -> Void)? = nil,
        selectedStation: Binding<Station?> = .constant(nil),
        presentedSheetTop: CGFloat? = nil,
        hidesSheet: Bool = false,
        routePreview: MapRoutePreview? = nil,
        vehicleRevision: Int = 0,
        mapStyle: MapStyle = .standard
    ) {
        _model = State(initialValue: model)
        _vehicleCard = State(initialValue: vehicleCard)
        _homeShortcut = State(initialValue: homeShortcut)
        _placeSearch = State(initialValue: placeSearch)
        self.savedPlacesRevision = savedPlacesRevision
        self.showsHomeShortcut = showsHomeShortcut
        self.onMenu = onMenu
        self.onSearchTapped = onSearchTapped
        self.onSavedPlace = onSavedPlace
        self.onCategory = onCategory
        self.placeRequest = placeRequest
        self.onSearchPlaceTapped = onSearchPlaceTapped
        self.onOptions = onOptions
        self.onSavedPlans = onSavedPlans
        self.onNearbyChargers = onNearbyChargers
        self.onSwitchVehicle = onSwitchVehicle
        self.onAddVehicle = onAddVehicle
        self.onPlaceTapped = onPlaceTapped
        _selectedStation = selectedStation
        self.presentedSheetTop = presentedSheetTop
        self.hidesSheet = hidesSheet
        self.routePreview = routePreview
        self.vehicleRevision = vehicleRevision
        self.mapStyle = mapStyle
    }

    public var body: some View {
        ZStack {
            MapView(
                style: mapStyle,
                camera: model.camera,
                userLocation: model.userLocation,
                controlsLayout: mapControlsLayout,
                stations: mapStations,
                route: mapRoute,
                places: mapPlaces
            )
            .ignoresSafeArea()
            .onGeometryChange(for: CGFloat.self) {
                $0.frame(in: .global).maxY
            } action: {
                mapBottom = $0
            }

            menuButton

            if !hidesSheet {
                HomeBottomSheet(
                    detent: $model.sheetDetent, actions: sheetActions, vehicleCard: vehicleCard,
                    homeShortcut: homeShortcut
                ) {
                    bottomButtons
                        .onGeometryChange(for: CGRect.self) {
                            $0.frame(in: .global)
                        } action: {
                            bottomButtonsTop = $0.minY
                            bottomButtonsBottom = $0.maxY
                        }
                }
                .transition(.move(edge: .bottom))
            }
        }
        .animation(.default, value: hidesSheet)
        .task { await model.observeAuthorization() }
        .task { await model.observeLocation() }
        .task { await vehicleCard.load() }
        .task(id: HomeShortcutModel.Trigger(revision: savedPlacesRevision, isEnabled: showsHomeShortcut)) {
            await homeShortcut.load(isEnabled: showsHomeShortcut)
        }
        .task(id: presentedSheetTop) { await settleSheetTop() }
        .task(id: placeRequest) { await searchPlaces() }
        .onChange(of: routePreview != nil) { _, hasRoute in
            if hasRoute { placeSearch.clear() }
        }
        .onChange(of: vehicleRevision) {
            Task { await vehicleCard.refresh() }
        }
        .alert(
            Text("home.map.locationDenied.title", bundle: .onsarj),
            isPresented: $model.isLocationDeniedAlertPresented
        ) {
            Button(action: openSettings) {
                Text("home.map.locationDenied.openSettings", bundle: .onsarj)
            }
            Button(role: .cancel) {
            } label: {
                Text("home.map.locationDenied.cancel", bundle: .onsarj)
            }
        } message: {
            Text("home.map.locationDenied.message", bundle: .onsarj)
        }
    }

    // MARK: - İstasyonlar

    private var mapStations: MapStations {
        MapStations(
            stations: stationsIncludingSelection,
            clusters: model.stationFeed.clusters,
            selectedID: selectedStation?.id,
            selectedCoordinate: selectedStation?.coordinate,
            obscuredBottom: obscuredBottom,
            onStationTapped: { id in
                selectedStation = model.station(withID: id)
            },
            onMapTapped: { selectedStation = nil },
            onPlaceTapped: onPlaceTapped,
            onCameraIdle: model.cameraDidIdle
        )
    }

    /// Haritanın kapanan alt şeridi: ana sayfanın alt sayfası ve butonları ile üstte açık sayfadan (istasyon,
    /// Hedefler) hangisi daha yukarı uzanıyorsa. Kısa bir sayfanın (ör. Hedefler) üstünde ana sayfanın butonları
    /// görünür kalabilir; pin ve rota onların da üstünde tutulur.
    private var obscuredBottom: CGFloat {
        guard !hidesSheet else { return max(0, mapBottom - (settledSheetTop ?? mapBottom)) }
        return max(0, mapBottom - min(settledSheetTop ?? bottomButtonsTop, bottomButtonsTop))
    }

    /// Rota önizlemesi, kapanan alt şeritle; rota bu şeridin üstüne sığdırılır.
    private var mapRoute: MapRoutePreview? {
        guard var routePreview else { return nil }
        routePreview.obscuredBottom = obscuredBottom
        return routePreview
    }

    /// Haritadaki istasyonlar ve seçili istasyon. Listeden uzaktaki bir istasyon seçilince o bölge henüz
    /// yüklenmemiş olabilir; seçili pin bölge yüklenmeyi beklemeden görünür.
    private var stationsIncludingSelection: [Station] {
        let stations = model.stationFeed.stations
        guard let selectedStation, !stations.contains(where: { $0.id == selectedStation.id }) else { return stations }
        return stations + [selectedStation]
    }

    /// Üstteki sayfanın üst kenarı, sayfa açılırken ve sürüklenirken sürekli değişir. Değer `sheetSettleDelay`
    /// boyunca değişmeden kalınca kullanılır; böylece pin veya rota her ara değerde yeniden ortalanmaz, yalnızca
    /// sayfa yerleşince bir kez ortalanır. Sayfa kapanınca (`nil`) hemen bırakılır.
    private func settleSheetTop() async {
        guard let presentedSheetTop else {
            settledSheetTop = nil
            return
        }
        do {
            try await Task.sleep(for: Self.sheetSettleDelay)
        } catch {
            return
        }
        settledSheetTop = presentedSheetTop
    }

    /// Üstteki sayfanın üst kenarının yerleşmiş sayılması için değişmeden kalması gereken süre.
    private static let sheetSettleDelay: Duration = .milliseconds(300)

    // MARK: - Yüzen butonlar

    /// Mapbox öğelerinin yeri: ölçek çubuğu sol üstte menüyle aynı üst hizada, pusula menünün altında; bilgi
    /// butonu sol kenarda, alt kenarı konumuma dön butonununkiyle aynı (ölçülene kadar Mapbox'ın yerinde).
    private var mapControlsLayout: MapControlsLayout {
        MapControlsLayout(
            top: Spacing.sm,
            horizontalMargin: Spacing.screenMargin,
            rowHeight: Spacing.minTapTarget,
            spacing: Spacing.sm,
            attributionBottomY: bottomButtonsBottom > 0 ? bottomButtonsBottom : nil
        )
    }

    private var menuButton: some View {
        FloatingMapButton(
            icon: .menu,
            accessibilityLabel: "home.accessibility.menu",
            bundle: .onsarj,
            action: onMenu
        )
        .padding(.horizontal, Spacing.screenMargin)
        .padding(.top, Spacing.sm)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }

    /// Sayfanın üstünde duran ve onu izleyen öğeler: sağ kenarda iki buton (konumuma dön en altta); yer araması
    /// varken etiketi butonların üstünde, sol kenarda. Etiket ayrı satırdadır: sol kenardaki Mapbox bilgi düğmesi
    /// (konumuma dön hizasında) kapanmaz (CLAUDE.md 7).
    private var bottomButtons: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            if let category = placeSearch.category {
                HomePlaceSearchChip(
                    category: category, phase: placeSearch.phase,
                    onRetry: { Task { await placeSearch.retry() } }, onClear: placeSearch.clear)
            }
            floatingButtons
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, Spacing.screenMargin)
    }

    private var floatingButtons: some View {
        VStack(spacing: Spacing.sm) {
            FloatingMapButton(
                icon: .nearbyChargers,
                accessibilityLabel: "home.accessibility.nearbyChargers",
                bundle: .onsarj,
                action: { onNearbyChargers(model.nearbyOrigin) }
            )
            RecenterButton(isFollowing: model.camera.isFollowingUser, action: model.recenter)
        }
    }

    // MARK: - Yer türü araması

    /// Sonuçların pinleri; ana sayfada hepsi öne çıkar (rota yok).
    private var mapPlaces: MapPlaces {
        guard let category = placeSearch.category else { return MapPlaces() }
        return MapPlaces(
            places: placeSearch.results.map {
                MapPlace(id: $0.id, name: $0.name, coordinate: $0.coordinate, icon: category.icon)
            },
            onPlaceTapped: { id in
                if let point = placeSearch.point(forPlaceID: id) { onSearchPlaceTapped(point) }
            })
    }

    /// İstenen türü haritanın görünen ortasında arar; alt sayfa küçük kademeye iner, sonuçlar ekrana sığdırılır.
    /// Kamera kullanıcıyı izliyorsa (kendi çevresinde arıyorsa) kullanıcının konumunda aranır ve konumu da görünür
    /// kalır; harita açılışta henüz konuma varmamış olsa da arama doğru yerde yapılır.
    private func searchPlaces() async {
        guard let placeRequest else { return }
        selectedStation = nil
        model.sheetDetent = .collapsed
        let origin = model.nearbyOrigin
        let user = model.camera.isFollowingUser ? origin.userLocation : nil
        await placeSearch.search(placeRequest.category, near: user ?? origin.mapCenter)
        let shown = placeSearch.results.map(\.coordinate)
        guard !shown.isEmpty else { return }
        model.camera.show(shown + [user].compactMap { $0 })
    }

    private var sheetActions: HomeSheetActions {
        HomeSheetActions(
            search: onSearchTapped,
            savedPlans: onSavedPlans,
            home: { onSavedPlace($0.routePoint(named: String(localized: "saved.places.home", bundle: .onsarj))) },
            category: onCategory,
            options: onOptions,
            switchVehicle: onSwitchVehicle,
            addVehicle: onAddVehicle
        )
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}
