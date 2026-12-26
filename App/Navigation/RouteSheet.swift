import AuthFeature
import DesignSystem
import LocationKit
import OnsarjDomain
import RoutePlanningFeature
import SearchFeature
import StationDetailFeature
import SwiftUI

/// Hedefler (2.9: sistem `.sheet`, içerik yüksekliğinde; kademeleri ve arkadaki haritanın dokunmaya açık
/// olması `DestinationsView`'dadır). Sayfanın üst kenarı haritaya bildirilir; rota onun üstüne sığdırılır.
/// Nokta seçimi için arama, bu sayfanın üstünde seçim kipinde açılır. Plan sonucu aynı modalın yığınındadır;
/// şarj durağının istasyon detayı da oraya itilir ("Yol tarifi al" yok, solda geri). Araç yoksa "Araç ekle"
/// Hedefler'i kapatır ve garajı açar. "Sürüş" seçili planı bırakır ve Hedefler'i kapatır; navigasyon ardından açılır
/// (`DriveCoordinator`). "Plan" yalnızca kayıtlı
/// kullanıcıya açıktır (K-30): misafirde kayıt/giriş modalı bu sayfanın üstünde açılır. Konum izni reddedilmişken
/// "Sürüş" navigasyonu başlatmaz; Hedefler açık kalır ve Ayarlar'a yönlendiren uyarı çıkar (CLAUDE.md bölüm 7).
struct RouteSheet: View {
    let dependencies: AppDependencies
    @Bindable var router: AppRouter
    /// "Sürüş"e dokunuldu; seçili plan verilir.
    let onStartDriving: (RoutePlan) -> Void

    @State private var isLocationDeniedAlertPresented = false

    var body: some View {
        if let current = router.routeDraft {
            DestinationsView(
                draft: routeDraftBinding(fallback: current),
                sources: DestinationsSources(
                    estimator: dependencies.routeEstimator,
                    planner: dependencies.routePlanner,
                    vehicleRepository: dependencies.vehicleRepository,
                    batteryStore: dependencies.batteryLevelStore,
                    locationUpdates: { [locationSource = dependencies.locationSource] in
                        locationSource.locationUpdates()
                    },
                    preferencesStore: dependencies.routePreferencesStore,
                    networkCatalog: dependencies.chargingNetworkCatalog,
                    stationRepository: dependencies.stationRepository,
                    savedPlans: dependencies.savedPlans
                ),
                actions: DestinationsActions(
                    onBack: router.closeRoute,
                    onPick: { router.routePick = $0 },
                    onAddVehicle: router.addVehicleFromRoute,
                    onStartDriving: startDriving,
                    onPreviewChange: { router.routePreview = $0 },
                    authorizePlan: authorizePlan
                ),
                launch: router.routeLaunch,
                stationDetail: { station, onBack in
                    StationDetailView(
                        station: station,
                        sources: dependencies.stationDetailSources,
                        onBack: onBack,
                        onClose: router.closeRoute
                    )
                    // İstasyon listesindeki gibi: detayın kendi başlık şeridi var; sistem çubuğu ikinci geri oku çizer.
                    .hidesNavigationBar()
                }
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
            .signInModal(dependencies: dependencies)
            .driveLocationDeniedAlert(isPresented: $isLocationDeniedAlertPresented)
            .onsarjDynamicTypeRange()
        }
    }

    /// "Sürüş": konum izni reddedilmişse navigasyon başlamaz, uyarı gösterilir (`isDrivingBlockedByLocation`).
    private func startDriving(_ plan: RoutePlan) {
        if dependencies.isDrivingBlockedByLocation {
            isLocationDeniedAlertPresented = true
        } else {
            onStartDriving(plan)
        }
    }

    /// "Plan" (K-30): misafirde ya da adsız oturumda kayıt/giriş modalı Hedefler'in üstünde açılır; başarılıysa plan
    /// kaldığı yerden başlar. Misafir ana haritadan Hedefler'e ulaşamaz (K-30 ek notu); kapı yine de korur.
    private func authorizePlan() async -> Bool {
        await dependencies.authGate.authorizePlan()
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
            sources: dependencies.searchSources(),
            onClose: { router.routePick = nil },
            onSubmit: { _ in },
            onSelect: router.pickSelected,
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
}
