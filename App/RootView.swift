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

/// Uygulamanın kök görünümü: gezinme yığını ve ekranların `Route` karşılıkları.
///
/// Ekranların kapanışları burada `AppRouter` çağrılarına bağlanır. Henüz karşılığı
/// olmayan istekler (giriş yap, kodun doğrulanması ve tekrar gönderilmesi, ad ve soyadın
/// kaydı) ilgili ekran ve servisler yazıldığında bağlanır.
struct RootView: View {
    let dependencies: AppDependencies

    /// Açılışın kayıt akışını atlayıp doğrudan ana haritaya gitmesi.
    ///
    /// Proje sahibinin kararıyla **geçicidir**: ana sayfa tasarlanırken her açılışta kayıt
    /// akışından geçilmesin diye açıldı (PROGRESS.md Adım 27). Kayıt akışına dönmek için
    /// `false` yapılır. Oturum (`AuthService`, K-10) kurulduğunda bu sabit kaldırılır.
    private static let opensMapOnLaunch = true

    @State private var router = AppRouter(flow: Self.opensMapOnLaunch ? .home : .signUp)
    /// İstasyon sayfasının kademesi; sayfanın üst kenarı yalnızca orta kademedeyken haritaya bildirilir.
    @State private var stationSheetDetent: PresentationDetent = .medium
    /// Görünüm tercihi (Ayarlar → Ekran ve görünüm); pencereye uygulanır, açık modallar dahil tüm uygulamayı etkiler.
    @AppStorage(AppearancePreference.storageKey) private var storedAppearance = AppearancePreference.system.rawValue
    /// Harita tercihi (Ayarlar → Ekran ve görünüm → Harita); değişince harita anında geçer.
    @AppStorage(MapPreference.kindStorageKey) private var storedMapKind = MapStyleKind.standard.rawValue
    @AppStorage(MapPreference.simplifiedNightStorageKey) private var storedSimplifiedNight = false

    var body: some View {
        Group {
            switch router.flow {
            case .signUp:
                signUpFlow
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
                        onSignedOut: router.didSignOut,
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
                .sheet(isPresented: isRouteSheetPresented) {
                    routeSheet
                }
            }
        }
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

    /// Arama sayfası. Bir satır seçilince arama kapanır ve Hedefler açılır. Sonuç listesi ve kayıtlı yer
    /// ekranları henüz yazılmadı; o istekler boş.
    private var searchSheet: some View {
        SearchView(
            history: dependencies.searchHistory,
            suggestions: dependencies.searchSuggestions,
            onClose: { router.isSearchPresented = false },
            onSubmit: { _ in },
            onSelect: { id in
                if let point = dependencies.searchRoutePoint(id) { router.searchSelected(point) }
            },
            onSetHome: {},
            onSetWork: {},
            onAddSaved: {},
            onDeleteHistory: { _ in }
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

    /// Hedefler (2.9: sistem `.sheet`, içerik yüksekliğinde; kademeleri ve arkadaki haritanın dokunmaya açık
    /// olması `DestinationsView`'dadır). Sayfanın üst kenarı haritaya bildirilir; rota onun üstüne sığdırılır.
    /// Nokta seçimi için arama, bu sayfanın üstünde seçim kipinde açılır. "Plan" R2'de bağlanacak; istek boş.
    @ViewBuilder private var routeSheet: some View {
        if let current = router.routeDraft {
            DestinationsView(
                draft: routeDraftBinding(fallback: current),
                estimator: dependencies.routeEstimator,
                locationUpdates: { [locationSource = dependencies.locationSource] in locationSource.locationUpdates() },
                preferencesStore: dependencies.routePreferencesStore,
                networkCatalog: dependencies.chargingNetworkCatalog,
                onBack: router.closeRoute,
                onPick: { router.routePick = $0 },
                onPlan: { _ in },
                onPreviewChange: { router.routePreview = $0 }
            )
            .onGeometryChange(for: CGFloat.self) {
                $0.frame(in: .global).minY
            } action: {
                router.routeSheetTop = $0
            }
            .presentationDragIndicator(.visible)
            .sheet(item: $router.routePick) { target in
                routePickSheet(target, in: router.routeDraft ?? current)
            }
            .onsarjDynamicTypeRange()
        }
    }

    /// Taslağın bağı. Sayfa kapanırken taslak `nil` olur ama içerik kapanış hareketi boyunca bir süre daha çizilir;
    /// o sırada son değer okunur ve yazma yok sayılır (kapanan taslak geri gelmez).
    private func routeDraftBinding(fallback: RouteDraft) -> Binding<RouteDraft> {
        Binding(
            get: { router.routeDraft ?? fallback },
            set: { draft in
                if router.routeDraft != nil { router.routeDraft = draft }
            }
        )
    }

    /// Arama, seçim kipinde: seçilen satır taslağa yazılır. "Benim konumum" yalnızca taslağı bozmayacaksa sunulur.
    private func routePickSheet(_ target: RoutePickTarget, in draft: RouteDraft) -> some View {
        SearchView(
            history: dependencies.searchHistory,
            suggestions: dependencies.searchSuggestions,
            onClose: { router.routePick = nil },
            onSubmit: { _ in },
            onSelect: { id in
                if let point = dependencies.searchRoutePoint(id) { router.pickSelected(point) }
            },
            onSetHome: {},
            onSetWork: {},
            onAddSaved: {},
            onDeleteHistory: { _ in },
            mode: .pick(
                title: Self.pickTitle(target.purpose(in: draft)),
                offersCurrentLocation: target.offersCurrentLocation(in: draft)
            ),
            onSelectCurrentLocation: { router.pickSelected(RoutePoint(kind: .currentLocation)) }
        )
        .presentationDragIndicator(.visible)
        .onsarjDynamicTypeRange()
    }

    private static func pickTitle(_ purpose: RoutePickTarget.Purpose) -> SearchPickTitle {
        switch purpose {
        case .addStop: .addStop
        case .start: .chooseStart
        case .stop: .chooseStop
        case .destination: .chooseDestination
        }
    }

    /// Plan seçenekleri; arama sayfasıyla aynı sunum. Değişiklikler anında kaydedildiği için aşağı
    /// çekerek kapatmak bir şey kaybettirmez.
    private var planOptionsSheet: some View {
        PlanOptionsView(
            preferencesStore: dependencies.routePreferencesStore,
            networkCatalog: dependencies.chargingNetworkCatalog,
            onClose: { router.isPlanOptionsPresented = false }
        )
        .presentationDragIndicator(.visible)
        .onsarjDynamicTypeRange()
    }

    /// Araç ayarları; plan seçenekleriyle aynı sunum. Kapanınca ana sayfadaki kart yeniden yüklenir.
    private func vehicleSettingsSheet(_ presentation: VehicleSettingsPresentation) -> some View {
        VehicleSettingsView(
            repository: dependencies.vehicleRepository,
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
            start: presentation == .vehicles ? .vehicles : .addVehicle,
            onClose: { router.garage = nil }
        )
        .presentationDragIndicator(.visible)
        .onsarjDynamicTypeRange()
    }

    private var signUpFlow: some View {
        NavigationStack(path: $router.path) {
            WelcomeView(
                onContinue: { router.push(.phoneEntry) },
                onLogin: {}
            )
            // Karşılama ekranının gezinme çubuğu yok; boş çubuk logoyu aşağı iterdi.
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self, destination: destination)
        }
    }

    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        case .phoneEntry:
            PhoneEntryView(
                formatter: dependencies.phoneNumberFormatter,
                onBack: { router.pop() },
                onContinue: { router.push(.verificationCode(phoneNumber: $0)) }
            )
        case .verificationCode(let phoneNumber):
            VerificationCodeView(
                phoneNumber: phoneNumber,
                formatter: dependencies.phoneNumberFormatter,
                // Telefon ekranı yığında altta durur ve durumunu korur; geri dönüldüğünde
                // girilen numara alanda dolu kalır.
                onBack: { router.pop() },
                onResend: {},
                // Kayıtlı kullanıcıyı ayırmak backend'e bağlı (K-10); şimdilik her kod ad
                // ekranına geçer.
                // SMS kodu tek kullanımlıktır: kod doğrulanınca bu ekran yığından çıkarılır ve
                // hiçbir yoldan (geri oku, kenardan kaydırma) geri açılamaz. Harcanmış kodun
                // ekranına dönen kullanıcı çalışmayan bir kodla kalırdı. Yığın:
                // telefon → ad-soyad.
                onSubmit: { _ in router.replaceTop(with: .nameEntry) }
            )
        case .nameEntry:
            NameEntryView(
                // Altta telefon ekranı durur; girilen numara alanda dolu kalır.
                onBack: { router.pop() },
                // Ad ve soyadın kaydı backend'e bağlı (K-10); değerler henüz bir yere
                // gönderilmiyor. Kayıt akışı burada biter ve ana haritaya geçilir.
                onContinue: { _, _ in router.completeSignUp() }
            )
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
