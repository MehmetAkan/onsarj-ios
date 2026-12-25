import AuthFeature
import DesignSystem
import GarageFeature
import HomeMapFeature
import Localization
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
/// `403 registration_required` burada dinlenir. Misafir yalnızca haritayı görür; aksiyonları küçük modalı açar
/// (K-30 ek notu).
struct RootView: View {
    let dependencies: AppDependencies

    @State private var router: AppRouter
    /// "Sürüş" ile açılan navigasyon ekranı.
    /// İstasyon sayfasının kademesi; sayfanın üst kenarı yalnızca orta kademedeyken haritaya bildirilir.
    @State private var stationSheetDetent: PresentationDetent = .medium
    /// Kısa yer kartının içerik yüksekliği; ölçülene kadar `nil` (sayfa o arada orta kademede açılır).
    @State private var placeCardHeight: CGFloat?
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
                home
            }
        }
        .task { await listenForSessionEndings() }
        .task { await listenForRegistrationRequired() }
        .consentUpdates(dependencies: dependencies, router: router, onSignedOut: signedOut)
        .onsarjDynamicTypeRange()
        .onChange(of: storedAppearance, initial: true) { _, stored in
            applyAppearance(AppearancePreference(storedValue: stored))
        }
    }

    /// Ana harita ve onun sayfaları. Harita bir `NavigationStack`'in köküdür (çubuğu gizli): misafirin kayıt/giriş
    /// sayfaları modal olarak değil, sayfa geçişiyle bu yığına itilir (K-30 ek notu).
    private var home: some View {
        NavigationStack(path: $router.homePath) {
            homeMap
                .statusToast(
                    router.homeToast,
                    placement: .floatingButtons(leadingButton: false, trailingButton: true),
                    closeLabel: Text("common.close", bundle: .onsarj),
                    onDismiss: { router.homeToast = nil }
                )
                .hidesNavigationBar()
                .navigationDestination(for: HomeDestination.self, destination: homeDestination)
        }
        .sheet(isPresented: $router.isGuestPromptPresented, onDismiss: router.presentPendingSignIn) {
            GuestPromptView(onChoose: router.guestPromptChose, onClose: { router.isGuestPromptPresented = false })
                .onsarjDynamicTypeRange()
        }
        .sheet(isPresented: $router.isSearchPresented, onDismiss: router.savedPlacesSheetClosed) {
            searchSheet
        }
        .sheet(isPresented: $router.isSavedItemsPresented, onDismiss: router.savedPlacesSheetClosed) {
            SavedItemsSheet(dependencies: dependencies, router: router)
        }
        .sheet(isPresented: $router.isPlanOptionsPresented) {
            planOptionsSheet
        }
        .sheet(isPresented: $router.isSettingsPresented, onDismiss: router.vehiclesDidChange) {
            SettingsSheet(
                dependencies: dependencies,
                onSignedOut: signedOut,
                onClose: { router.isSettingsPresented = false }
            )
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
        .sheet(isPresented: isRouteSheetPresented, onDismiss: routeSheetDismissed) {
            RouteSheet(dependencies: dependencies, router: router, onStartDriving: startDriving)
        }
        .driving(
            dependencies.drive, dependencies: dependencies,
            canResume: router.flow == .home && dependencies.authGate.access == .registered)
    }

    /// Ana harita. Kategori çipi yakındaki yerler listesini istasyon sayfasında açar. Arama sayfası büyük
    /// bir modal olarak açılır (K-25). Misafirde harita kaydırılır, yakınlaşır ve "Konumuma dön" çalışır; diğer her
    /// aksiyon küçük modalı açar (`performHomeAction`).
    private var homeMap: some View {
        HomeMapView(
            locationSource: dependencies.locationSource,
            vehicleRepository: dependencies.vehicleRepository,
            batteryLevelStore: dependencies.batteryLevelStore,
            stationRepository: dependencies.stationRepository,
            savedPlaces: dependencies.savedPlaces,
            savedPlacesRevision: router.savedPlacesRevision,
            showsHomeShortcut: dependencies.authGate.access == .registered,
            onMenu: { performHomeAction { router.isSettingsPresented = true } },
            onSearchTapped: { origin in performHomeAction { router.openSearch(near: origin) } },
            onSavedPlace: { point in performHomeAction { router.homeShortcutSelected(point) } },
            onCategory: { category, center in performHomeAction { router.openPlaces(category, near: center) } },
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

    /// Ana haritanın yığınına itilen sayfa: misafirin seçtiği kayıt/giriş yolu.
    @ViewBuilder
    private func homeDestination(_ destination: HomeDestination) -> some View {
        switch destination {
        case .signIn(let intent):
            SignInHostedFlow(
                intent: intent,
                signIn: dependencies.backend.phoneSignIn,
                account: dependencies.accountRepository,
                formatter: dependencies.phoneNumberFormatter,
                path: $router.homePath,
                onNeedsName: {
                    router.signInNeedsName()
                    refreshAccess()
                },
                onFinished: {
                    router.signInFinished()
                    refreshAccess()
                }
            )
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

    /// İstasyon sayfası (detay veya liste) açık mı. Sayfa kapanınca (X, aşağı çekme) seçim kalkar.
    private var isStationSheetPresented: Binding<Bool> {
        Binding(
            get: { router.stationSheet != nil },
            set: { isPresented in
                if !isPresented { router.closeStationSheet() }
            }
        )
    }

    /// Sayfanın kademeleri. Yer kartı ayrıntı gelene kadar (ya da hiç gelmezse) yalnızca kendi içerik boyundadır;
    /// ayrıntı gelince orta ve büyük kademeye açılır. İstasyon detayı ve listesi orta ve büyük kademededir.
    private var stationSheetDetents: Set<PresentationDetent> {
        guard case .place = router.stationSheet, !isPlaceCardExpanded else { return [.medium, .large] }
        guard let placeCardHeight else { return [.medium] }
        return [.height(placeCardHeight)]
    }

    private var isPlaceCardExpanded: Bool {
        router.placeDetailsPhase == .shown
    }

    /// Arkadaki harita: pin ve yer kartında orta kademeye kadar (kısa yer kartı kendi boyunda) dokunmaya açık,
    /// listede kapalı.
    private var mapInteractionBehindSheet: PresentationBackgroundInteraction {
        switch router.stationSheet {
        case .detail: .enabled(upThrough: .medium)
        case .place:
            .enabled(upThrough: stationSheetDetents.contains(.medium) ? .medium : stationSheetDetents.first ?? .medium)
        case .list, .places, nil: .disabled
        }
    }

    /// İstasyon sayfası (2.9: sistem `.sheet`, orta ve büyük kademe). Pinden açılan detayda orta kademede arkadaki
    /// harita etkileşime açıktır: başka bir pine dokununca seçim değişir ve sayfa kapanmadan o istasyonla yenilenir
    /// (`.id`); boş haritaya dokununca sayfa kapanır. Şimşekten açılan liste odaklı bir ekrandır; harita dokunmaya
    /// kapalıdır. Sayfanın orta kademedeki üst kenarı haritaya bildirilir; seçili pin onun üstünde kalan alanın
    /// ortasına gelir. "Yol tarifi al" sayfayı kapatır ve Hedefler'i açar; oylar detayın içinde açılır.
    /// Haritada bir yer simgesine dokununca aynı sayfada yer kartı açılır (`PlaceDetailView`).
    private var stationSheet: some View {
        MapSheetContent(
            dependencies: dependencies, router: router, onPlaceCardHeightChange: { placeCardHeight = $0 }
        )
        .onGeometryChange(for: CGFloat.self) {
            $0.frame(in: .global).minY
        } action: { top in
            if stationSheetDetent != .large { router.stationSheetTop = top }
        }
        .presentationDetents(stationSheetDetents, selection: $stationSheetDetent)
        .onChange(of: stationSheetDetents) { _, detents in
            // Yer kartı büyüyünce orta kademeye geçer; kısalınca (başka yere dokunuldu) kendi boyuna döner.
            guard !detents.contains(stationSheetDetent) else { return }
            stationSheetDetent = detents.contains(.medium) ? .medium : detents.first ?? .medium
        }
        .presentationDragIndicator(.visible)
        .presentationBackgroundInteraction(mapInteractionBehindSheet)
        .onsarjDynamicTypeRange()
    }

    /// Arama sayfası. Bir satır ya da kayıtlı yer seçilince arama kapanır ve Hedefler açılır; yer türü seçilince
    /// arama kapanır ve yakındaki yerler listesi açılır. Kayıtlı yer eklemeyi arama kendi içinde yapar. Sonuç listesi
    /// ("Ara") henüz yazılmadı; o istek boş.
    private var searchSheet: some View {
        SearchView(
            sources: dependencies.searchSources(),
            onClose: { router.isSearchPresented = false },
            onSubmit: { _ in },
            onSelect: router.searchSelected,
            onCategory: router.searchCategorySelected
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

    /// "Sürüş": plan bırakılır ve Hedefler kapanır; navigasyon Hedefler kapandıktan sonra açılır.
    private func startDriving(_ plan: RoutePlan) {
        dependencies.drive.request(plan)
        router.closeRoute()
    }

    /// Hedefler kapandı: bekleyen garaj ya da navigasyon açılır.
    private func routeSheetDismissed() {
        router.presentPendingGarage()
        Task {
            await dependencies.drive.presentPending(dependencies: dependencies) { message in
                router.homeToast = .error(message)
            }
        }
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

    /// "Araçlarınız" (içerik yüksekliğinde) veya "Araç ekle" (tam yükseklik). Kademeleri `GarageView`
    /// yönetir. Kapanınca ana sayfadaki kart yeniden yüklenir.
    private func garageSheet(_ presentation: GaragePresentation) -> some View {
        GarageView(
            repository: dependencies.vehicleRepository,
            catalog: dependencies.vehicleCatalog,
            appConfig: dependencies.appConfig,
            start: presentation == .vehicles ? .vehicles : .addVehicle,
            onAdded: router.vehicleAdded,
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
            consents: dependencies.consentServices,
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

    /// Çıkış veya hesap silme: oturum misafire döndü, karşılama seçimi sıfırlandı, arama geçmişi silindi.
    private func signedOut() {
        router.didSignOut()
        refreshAccess()
        let history = dependencies.searchHistoryStore
        Task { await history.removeAll() }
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

    /// Bir istek `403 registration_required` aldı: Hedefler açıksa kayıt/giriş modalı onun üstünde, hiçbir sayfa açık
    /// değilse misafire küçük modal açılır.
    private func listenForRegistrationRequired() async {
        for await _ in dependencies.backend.registrationRequiredSignals {
            guard router.flow == .home, let prompt = router.registrationPrompt else { continue }
            await dependencies.authGate.refresh()
            switch prompt {
            case .route:
                dependencies.authGate.requestSignIn(.registrationRequired)
            case .guestPrompt:
                if dependencies.authGate.access == .guest { router.promptGuest() }
            }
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
