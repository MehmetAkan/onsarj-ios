import AuthFeature
import DesignSystem
import GarageFeature
import HomeMapFeature
import LocationKit
import MapEngine
import OnsarjDomain
import ProfileFeature
import RoutePlanningFeature
import SearchFeature
import StationDetailFeature
import SwiftUI
import UIKit

/// Uygulamanın kök görünümü: açılış akışı (K-30) ve ana harita ile onun sayfaları.
///
/// Ekranların kapanışları burada `AppRouter` çağrılarına bağlanır. Açılışta kayıtlı oturum yoksa ve karşılama seçimi
/// yapılmadıysa karşılama atlanamaz; kayıtlı ama adsız oturumda önce ad istenir. Oturumun istem dışı bitmesi ve
/// `403 registration_required` burada dinlenir.
struct RootView: View {
    let dependencies: AppDependencies

    @State private var router: AppRouter
    /// İstasyon sayfasının kademesi; sayfanın üst kenarı yalnızca orta kademedeyken haritaya bildirilir.
    @State private var stationSheetDetent: PresentationDetent = .medium
    /// Görünüm tercihi (Ayarlar → Ekran ve görünüm); pencereye uygulanır, açık modallar dahil tüm uygulamayı etkiler.
    @AppStorage(AppearancePreference.storageKey) private var storedAppearance = AppearancePreference.system.rawValue
    /// Harita tercihi (Ayarlar → Ekran ve görünüm → Harita); değişince harita anında geçer.
    @AppStorage(MapPreference.kindStorageKey) private var storedMapKind = MapStyleKind.standard.rawValue
    @AppStorage(MapPreference.simplifiedNightStorageKey) private var storedSimplifiedNight = false

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _router = State(initialValue: AppRouter(flow: AppRouter.Flow(dependencies.backend.launchDestination)))
    }

    var body: some View {
        Group {
            switch router.flow {
            case .welcome:
                launchFlow(.welcome)
            case .nameEntry:
                launchFlow(.name)
            case .home:
                // Butonların açacağı ekranlar henüz yazılmadı; istekler o ekranlar yazıldığında
                // `AppRouter`'a bağlanır. Arama sayfası büyük bir modal olarak açılır (K-25).
                HomeMapView(
                    locationSource: dependencies.locationSource,
                    vehicleRepository: dependencies.vehicleRepository,
                    batteryLevelStore: dependencies.batteryLevelStore,
                    stationRepository: dependencies.stationRepository,
                    onMenu: unlessRouteOpen { router.isSettingsPresented = true },
                    onSearchTapped: unlessRouteOpen { router.isSearchPresented = true },
                    onAssistant: {},
                    onCategory: { _ in },
                    onOptions: unlessRouteOpen { router.isPlanOptionsPresented = true },
                    onSavedPlans: {},
                    onNearbyChargers: { origin in
                        router.openNearbyStations(
                            from: origin.userLocation.map(StationListOrigin.userLocation)
                                ?? .mapCenter(origin.mapCenter))
                    },
                    onSwitchVehicle: unlessRouteOpen { router.garage = .vehicles },
                    onVehicleSettings: { id in
                        guard !router.isRouteOpen else { return }
                        router.vehicleSettings = VehicleSettingsPresentation(vehicleID: id)
                    },
                    onAddVehicle: unlessRouteOpen { router.garage = .addVehicle },
                    selectedStation: Binding(get: { router.selectedStation }, set: router.mapSelectionChanged),
                    presentedSheetTop: router.presentedSheetTop,
                    hidesSheet: router.hidesHomeSheet,
                    routePreview: router.routePreview,
                    vehicleRevision: router.vehicleRevision,
                    mapStyle: MapStyle(MapPreference(storedKind: storedMapKind, simplifiedNight: storedSimplifiedNight))
                )
                .sheet(isPresented: $router.isSearchPresented, onDismiss: router.presentPendingRoute) {
                    searchSheet
                }
                .sheet(isPresented: $router.isPlanOptionsPresented) {
                    planOptionsSheet
                }
                .sheet(isPresented: $router.isSettingsPresented, onDismiss: router.vehiclesDidChange) {
                    SettingsSheet(
                        dependencies: dependencies,
                        router: router,
                        onSignedOut: signedOut,
                        onClose: { router.isSettingsPresented = false }
                    )
                }
                .sheet(item: $router.vehicleSettings, onDismiss: router.vehiclesDidChange) { presentation in
                    vehicleSettingsSheet(presentation)
                }
                .sheet(item: $router.garage, onDismiss: router.vehiclesDidChange) { presentation in
                    garageSheet(presentation)
                }
                .sheet(
                    isPresented: isStationSheetPresented,
                    onDismiss: {
                        stationSheetDetent = .medium
                        router.presentPendingRoute()
                    },
                    content: { stationSheet }
                )
                .sheet(isPresented: isRouteSheetPresented, onDismiss: router.presentPendingGarage) {
                    RouteSheet(dependencies: dependencies, router: router)
                }
                .signInModal(host: .root, router: router, dependencies: dependencies)
                .sessionEndedNotice(router.sessionEndedNotice) { router.sessionEndedNotice = nil }
            }
        }
        .task { await listenForSessionEndings() }
        .task { await listenForRegistrationRequired() }
        .onsarjDynamicTypeRange()
        .onChange(of: storedAppearance, initial: true) { _, stored in
            applyAppearance(AppearancePreference(storedValue: stored))
        }
    }

    /// Görünüm tercihini pencerelere uygular; açık modallar ve harita stili anında geçer.
    private func applyAppearance(_ preference: AppearancePreference) {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows {
                window.overrideUserInterfaceStyle = preference.userInterfaceStyle
            }
        }
    }

    /// Hedefler açıkken ana sayfadan başka bir sayfa açılmaz: aynı anda iki sayfa sunulamaz.
    private func unlessRouteOpen(_ action: @escaping () -> Void) -> () -> Void {
        { if !router.isRouteOpen { action() } }
    }

    /// İstasyon sayfası (detay veya liste) açık mı. Sayfa kapanınca (X, aşağı çekme) seçim kalkar.
    private var isStationSheetPresented: Binding<Bool> {
        Binding(
            get: { router.stationSheet != nil },
            set: { isPresented in
                if !isPresented { router.closeStationSheet() }
            }
        )
    }

    /// İstasyon sayfası (2.9: sistem `.sheet`, orta ve büyük kademe). Pinden açılan detayda orta kademede arkadaki
    /// harita etkileşime açıktır: başka bir pine dokununca seçim değişir ve sayfa kapanmadan o istasyonla yenilenir
    /// (`.id`); boş haritaya dokununca sayfa kapanır. Şimşekten açılan liste odaklı bir ekrandır; harita dokunmaya
    /// kapalıdır. Sayfanın orta kademedeki üst kenarı haritaya bildirilir; seçili pin onun üstünde kalan alanın
    /// ortasına gelir. "Yol tarifi al" sayfayı kapatır ve Hedefler'i açar. Oylar henüz yazılmadı; o istek boş.
    private var stationSheet: some View {
        Group {
            switch router.stationSheet {
            case .detail:
                if let station = router.selectedStation {
                    StationDetailView(
                        station: station,
                        repository: dependencies.stationRepository,
                        onClose: router.closeStationSheet,
                        onDirections: router.directionsRequested,
                        onShowReviews: { _ in }
                    )
                    .id(station.id)
                }
            case .list(let origin):
                StationListView(
                    origin: origin,
                    filters: router.stationListFilters,
                    stationRepository: dependencies.stationRepository,
                    vehicleRepository: dependencies.vehicleRepository,
                    networkCatalog: dependencies.chargingNetworkCatalog,
                    onFiltersChange: { router.stationListFilters = $0 },
                    onSelectionChange: router.listSelectionChanged,
                    onClose: router.closeStationSheet,
                    onDirections: router.directionsRequested,
                    onShowReviews: { _ in }
                )
            case nil:
                EmptyView()
            }
        }
        .onGeometryChange(for: CGFloat.self) {
            $0.frame(in: .global).minY
        } action: { top in
            if stationSheetDetent == .medium { router.stationSheetTop = top }
        }
        .presentationDetents([.medium, .large], selection: $stationSheetDetent)
        .presentationDragIndicator(.visible)
        .presentationBackgroundInteraction(router.stationSheet == .detail ? .enabled(upThrough: .medium) : .disabled)
        .onsarjDynamicTypeRange()
    }

    /// Arama sayfası. Bir satır seçilip rota noktasına çözülünce arama kapanır ve Hedefler açılır. Sonuç listesi
    /// ("Ara") ve kayıtlı yer ekranları henüz yazılmadı; o istekler boş.
    private var searchSheet: some View {
        SearchView(
            sources: dependencies.searchSources(),
            onClose: { router.isSearchPresented = false },
            onSubmit: { _ in },
            onSelect: router.searchSelected,
            onSetHome: {},
            onSetWork: {},
            onAddSaved: {}
        )
        .presentationDragIndicator(.visible)
        .onsarjDynamicTypeRange()
    }

    // MARK: - Hedefler

    /// Hedefler açık mı. Sayfa aşağı çekilerek kapanırsa geri okuyla aynı iş yapılır: taslak ve rota kalkar.
    private var isRouteSheetPresented: Binding<Bool> {
        Binding(
            get: { router.routeDraft != nil },
            set: { isPresented in
                if !isPresented { router.closeRoute() }
            }
        )
    }

    /// Plan seçenekleri; arama sayfasıyla aynı sunum. Değişiklikler anında kaydedildiği için aşağı
    /// çekerek kapatmak bir şey kaybettirmez.
    private var planOptionsSheet: some View {
        PlanOptionsView(
            preferencesStore: dependencies.routePreferencesStore,
            networkCatalog: dependencies.chargingNetworkCatalog,
            stationRepository: dependencies.stationRepository,
            onClose: { router.isPlanOptionsPresented = false }
        )
        .presentationDragIndicator(.visible)
        .onsarjDynamicTypeRange()
    }

    /// Araç ayarları; plan seçenekleriyle aynı sunum. Kapanınca ana sayfadaki kart yeniden yüklenir.
    private func vehicleSettingsSheet(_ presentation: VehicleSettingsPresentation) -> some View {
        VehicleSettingsView(
            repository: dependencies.vehicleRepository,
            appConfig: dependencies.appConfig,
            vehicleID: presentation.vehicleID,
            onClose: { router.vehicleSettings = nil }
        )
        .presentationDragIndicator(.visible)
        .onsarjDynamicTypeRange()
    }

    /// "Araçlarınız" (içerik yüksekliğinde) veya "Araç ekle" (tam yükseklik). Kademeleri `GarageView`
    /// yönetir. Kapanınca ana sayfadaki kart yeniden yüklenir.
    private func garageSheet(_ presentation: GaragePresentation) -> some View {
        GarageView(
            repository: dependencies.vehicleRepository,
            catalog: dependencies.vehicleCatalog,
            appConfig: dependencies.appConfig,
            start: presentation == .vehicles ? .vehicles : .addVehicle,
            onClose: { router.garage = nil }
        )
        .presentationDragIndicator(.visible)
        .onsarjDynamicTypeRange()
    }

    // MARK: - Oturum (K-30)

    /// Açılıştaki kayıt/giriş akışı: karşılama (misafir düğmesi telefon ekranında) ya da yalnızca ad.
    private func launchFlow(_ entry: SignInEntry) -> some View {
        let onContinueAsGuest: (() -> Void)? = entry == .welcome ? { continueAsGuest() } : nil
        return SignInFlow(
            entry: entry,
            signIn: dependencies.backend.phoneSignIn,
            account: dependencies.accountRepository,
            formatter: dependencies.phoneNumberFormatter,
            onContinueAsGuest: onContinueAsGuest,
            onFinished: { completeLaunchFlow() }
        )
    }

    /// "Misafir olarak devam et": seçim cihazda saklanır, sonraki açılışlar doğrudan haritaya gelir.
    private func continueAsGuest() {
        dependencies.backend.continueAsGuest()
        router.completeLaunchFlow()
    }

    private func completeLaunchFlow() {
        router.completeLaunchFlow()
        refreshAccess()
    }

    /// Çıkış veya hesap silme: oturum misafire döndü, karşılama seçimi sıfırlandı.
    private func signedOut() {
        router.didSignOut()
        refreshAccess()
    }

    private func refreshAccess() {
        let gate = dependencies.authGate
        Task { await gate.refresh() }
    }

    /// Oturum istem dışı bitti (yenileme reddedildi ya da süresi doldu); yeni misafir açıldı. Kayıtlı oturumsa şerit
    /// gösterilir; ad adımındaysa haritaya geçilir (ad artık kaydedilemez).
    private func listenForSessionEndings() async {
        for await kind in dependencies.backend.sessionEndings {
            await dependencies.authGate.refresh()
            guard kind == .registered else { continue }
            if router.flow == .nameEntry { router.completeLaunchFlow() }
            router.sessionDidEnd()
        }
    }

    /// Bir istek `403 registration_required` aldı: kayıt/giriş modalı açık sayfanın üstünde açılır.
    private func listenForRegistrationRequired() async {
        for await _ in dependencies.backend.registrationRequiredSignals {
            guard router.flow == .home, let host = router.registrationRequiredHost else { continue }
            await dependencies.authGate.refresh()
            router.signInHost = host
            dependencies.authGate.requestSignIn(.registrationRequired)
        }
    }
}

extension MapStyle {
    /// Ayarlar'daki harita tercihinin stili. Sade gece yalnızca Standart'ta uygulanır (`MapPreference`).
    fileprivate init(_ preference: MapPreference) {
        switch preference.kind {
        case .standard: self = .standard(simplifiedNight: preference.appliesSimplifiedNight)
        case .satellite: self = .satellite
        }
    }
}
