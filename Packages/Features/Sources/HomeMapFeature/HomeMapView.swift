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

    private let onMenu: () -> Void
    private let onSearchTapped: (GeoCoordinate) -> Void
    private let onCategory: (PlaceCategory, GeoCoordinate) -> Void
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

    /// - Parameters:
    ///   - locationSource: Uygulama boyunca paylaşılan konum kaynağı.
    ///   - vehicleRepository: Kullanıcının araçları; araç kartı etkin aracı buradan alır.
    ///   - batteryLevelStore: Araç kartındaki batarya yüzdesinin deposu.
    ///   - stationRepository: Haritadaki şarj istasyonlarının kaynağı.
    ///   - onMenu: Sağ üstteki menü butonuna dokunulduğunda çağrılır.
    ///   - onSearchTapped: Arama alanına dokunulduğunda, yer türü aramasının noktasıyla (kullanıcının konumu,
    ///     bilinmiyorsa harita merkezi) çağrılır; arama ayrı bir ekranda açılır.
    ///   - savedPlaces: Kayıtlı yerler; kayıtlı ev varsa kategori şeridinin başında "Ev" çipi durur.
    ///   - savedPlacesRevision: Kayıtlı yerlerin sürümü; değişince ev yeniden yüklenir.
    ///   - showsHomeShortcut: "Ev" çipi gösterilir mi; misafirde `false` (kayıtlı yerler hesaplı kullanıcıya açık).
    ///   - onSavedPlace: "Ev" çipine dokunulduğunda evin noktasıyla ("Ev" adıyla) çağrılır.
    ///   - onCategory: Kategori şeridindeki bir çipe dokunulduğunda, o kategori ve arama noktasıyla (kullanıcının
    ///     konumu, bilinmiyorsa harita merkezi) çağrılır.
    ///   - onOptions: Araç kartındaki seçenekler simgesine dokunulduğunda çağrılır; plan seçenekleri açılır.
    ///   - onSavedPlans: Arama alanının yanındaki "Kayıtlı planlar" butonuna dokunulduğunda çağrılır.
    ///   - onNearbyChargers: Şimşek butonuna dokunulduğunda, kullanıcının konumu ve harita merkeziyle çağrılır.
    ///   - onSwitchVehicle: Araç kartında araç adına dokunulduğunda çağrılır.
    ///   - onAddVehicle: Araç yokken kartta "Araç ekle"ye dokunulduğunda çağrılır.
    ///   - onPlaceTapped: Haritadaki bir yer simgesine (hastane, müze, AVM…) dokunulduğunda, yerin adı ve
    ///     koordinatıyla çağrılır. İstasyon pinleri önceliklidir.
    ///   - selectedStation: Haritada seçili istasyon. Pine dokununca yazılır, boş haritaya dokununca `nil` olur;
    ///     dışarıdan `nil` yapılınca pin seçimi kalkar. Dışarıdan verilen istasyon haritada yüklü olmasa da
    ///     harita ona gider.
    ///   - presentedSheetTop: Haritanın üstünde açık sayfanın (istasyon detayı ve listesi orta kademede, Hedefler)
    ///     üst kenarı, global koordinatta. Verilirse seçili pin bu kenarın üstünde kalan alanın ortasına getirilir
    ///     ve rota bu kenarın üstüne sığdırılır; `nil` ise ana sayfanın alt sayfasına göre.
    ///   - hidesSheet: Ana sayfanın alt sayfası (yüzen butonlarıyla) aşağı kayıp gizlenir; üstte başka bir sayfa
    ///     açıkken (Hedefler) iki sayfa üst üste görünmesin diye. Kapanan alt şerit yalnızca üstteki sayfadır.
    ///   - routePreview: Haritada önizlenen rota (Hedefler açıkken); `nil` ise rota çizilmez.
    ///   - vehicleRevision: Araç verisinin sürümü. Değiştiğinde (ör. araç ayarları kapandığında) kart
    ///     aracı yeniden yükler; araç silindiyse "Araç ekle" haline geçer.
    ///   - mapStyle: Haritanın stili; değişince harita anında geçer, istasyonlar ve rota korunur.
    public init(
        locationSource: any LocationSource,
        vehicleRepository: any VehicleRepository,
        batteryLevelStore: any BatteryLevelStoring,
        stationRepository: any StationRepository,
        savedPlaces: any SavedPlaces,
        savedPlacesRevision: Int,
        showsHomeShortcut: Bool,
        onMenu: @escaping () -> Void,
        onSearchTapped: @escaping (GeoCoordinate) -> Void,
        onSavedPlace: @escaping (RoutePoint) -> Void,
        onCategory: @escaping (PlaceCategory, GeoCoordinate) -> Void,
        onOptions: @escaping () -> Void,
        onSavedPlans: @escaping () -> Void,
        onNearbyChargers: @escaping (NearbyStationsOrigin) -> Void,
        onSwitchVehicle: @escaping () -> Void,
        onAddVehicle: @escaping () -> Void,
        onPlaceTapped: @escaping (RoutePoint) -> Void,
        selectedStation: Binding<Station?>,
        presentedSheetTop: CGFloat?,
        hidesSheet: Bool,
        routePreview: MapRoutePreview?,
        vehicleRevision: Int,
        mapStyle: MapStyle
    ) {
        self.init(
            model: HomeMapModel(locationSource: locationSource, stationRepository: stationRepository),
            vehicleCard: VehicleCardModel(repository: vehicleRepository, batteryStore: batteryLevelStore),
            homeShortcut: HomeShortcutModel(savedPlaces: savedPlaces),
            savedPlacesRevision: savedPlacesRevision,
            showsHomeShortcut: showsHomeShortcut,
            onMenu: onMenu,
            onSearchTapped: onSearchTapped,
            onSavedPlace: onSavedPlace,
            onCategory: onCategory,
            onOptions: onOptions,
            onSavedPlans: onSavedPlans,
            onNearbyChargers: onNearbyChargers,
            onSwitchVehicle: onSwitchVehicle,
            onAddVehicle: onAddVehicle,
            onPlaceTapped: onPlaceTapped,
            selectedStation: selectedStation,
            presentedSheetTop: presentedSheetTop,
            hidesSheet: hidesSheet,
            routePreview: routePreview,
            vehicleRevision: vehicleRevision,
            mapStyle: mapStyle
        )
    }

    init(
        model: HomeMapModel,
        vehicleCard: VehicleCardModel,
        homeShortcut: HomeShortcutModel = HomeShortcutModel(savedPlaces: nil),
        savedPlacesRevision: Int = 0,
        showsHomeShortcut: Bool = false,
        onMenu: @escaping () -> Void = {},
        onSearchTapped: @escaping (GeoCoordinate) -> Void = { _ in },
        onSavedPlace: @escaping (RoutePoint) -> Void = { _ in },
        onCategory: @escaping (PlaceCategory, GeoCoordinate) -> Void = { _, _ in },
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
        self.savedPlacesRevision = savedPlacesRevision
        self.showsHomeShortcut = showsHomeShortcut
        self.onMenu = onMenu
        self.onSearchTapped = onSearchTapped
        self.onSavedPlace = onSavedPlace
        self.onCategory = onCategory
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
                route: mapRoute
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

    /// Sayfanın üstünde duran ve onu izleyen iki buton: sağ kenarda, konumuma dön en altta.
    private var bottomButtons: some View {
        VStack(spacing: Spacing.sm) {
            FloatingMapButton(
                icon: .nearbyChargers,
                accessibilityLabel: "home.accessibility.nearbyChargers",
                bundle: .onsarj,
                action: { onNearbyChargers(model.nearbyOrigin) }
            )
            RecenterButton(isFollowing: model.camera.isFollowingUser, action: model.recenter)
        }
        .padding(.horizontal, Spacing.screenMargin)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }

    /// Yer türü aramasının noktası: kullanıcının konumu, yoksa haritanın ortası.
    private var searchOrigin: GeoCoordinate {
        let origin = model.nearbyOrigin
        return origin.userLocation ?? origin.mapCenter
    }

    private var sheetActions: HomeSheetActions {
        HomeSheetActions(
            search: { onSearchTapped(searchOrigin) },
            savedPlans: onSavedPlans,
            home: { onSavedPlace($0.routePoint(named: String(localized: "saved.places.home", bundle: .onsarj))) },
            category: { onCategory($0, searchOrigin) },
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

#if DEBUG
/// CLAUDE.md 6.7 test matrisi: iPhone SE ve Pro Max × `Large` ve `xxxLarge` × açık ve koyu tema,
/// orta kademede. Ayrıca iki kademe, en zor durum olan SE + `xxxLarge` üzerinde.
///
/// Önizlemede harita çizilmeyebilir: Mapbox token'ı ve ağ gerekir. Butonlar ve sayfa görünür.
struct HomeMapViewPreviews: PreviewProvider {
    private static let devices = ["iPhone SE (3rd generation)", "iPhone 17 Pro Max"]
    private static let typeSizes: [DynamicTypeSize] = [.large, .xxxLarge]
    private static let schemes: [ColorScheme] = [.light, .dark]
    private static let detents: [HomeMapModel.SheetDetent] = [.collapsed, .medium]

    static var previews: some View {
        Group {
            ForEach(devices, id: \.self) { device in
                ForEach(typeSizes, id: \.self) { typeSize in
                    ForEach(schemes, id: \.self) { scheme in
                        screen(detent: .medium)
                            .environment(\.dynamicTypeSize, typeSize)
                            .preferredColorScheme(scheme)
                            .previewDevice(PreviewDevice(rawValue: device))
                            .previewDisplayName("\(device) · \(typeSize) · \(scheme == .dark ? "koyu" : "açık")")
                    }
                }
            }
            ForEach(detents, id: \.self) { detent in
                screen(detent: detent)
                    .environment(\.dynamicTypeSize, .xxxLarge)
                    .previewDevice(PreviewDevice(rawValue: devices[0]))
                    .previewDisplayName("Kademe: \(detent) · SE · xxxLarge")
            }
        }
    }

    @MainActor
    private static func screen(detent: HomeMapModel.SheetDetent) -> some View {
        let model = HomeMapModel(locationSource: PreviewLocationSource(), stationRepository: PreviewStationRepository())
        model.sheetDetent = detent
        let vehicleCard = VehicleCardModel(
            repository: PreviewVehicleRepository(content: .vehicle(PreviewVehicleRepository.dolphin)),
            batteryStore: PreviewBatteryLevelStore(percent: nil)
        )
        return HomeMapView(model: model, vehicleCard: vehicleCard)
    }
}

/// Önizleme için istasyon deposu: önizlemede harita çizilmediği için boş.
private struct PreviewStationRepository: StationRepository {
    func stationMap(in box: GeoBoundingBox, zoom: Double) async throws -> StationMapContent { .stations([]) }

    func stationDetail(_ id: Station.ID) async throws -> StationDetail {
        throw StationRepositoryError.stationNotFound
    }
    func nearbyStations(_ query: StationQuery) async throws -> [StationListItem] { [] }
}

/// Önizleme için konum kaynağı: izin sorulmamış, konum yok.
@MainActor
private final class PreviewLocationSource: LocationSource {
    let authorization = LocationAuthorization.notDetermined

    func requestAuthorization() {}

    func authorizationUpdates() -> AsyncStream<LocationAuthorization> {
        AsyncStream { $0.yield(authorization) }
    }

    func locationUpdates() -> AsyncStream<CLLocation> {
        AsyncStream { _ in }
    }
}
#endif
