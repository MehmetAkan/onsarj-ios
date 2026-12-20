import CoreLocation
import DesignSystem
import Localization
import MapEngine
import OnsarjDomain
import SwiftUI

/// Hedefler modalının kökü: rota noktaları, haritadaki tahmini rota, plan seçenekleri ve plan sonucu.
///
/// Uygulama katmanı bu görünümü haritanın üstünde sistem sayfası olarak sunar. Hedefler ve plan sonucu içerik
/// yüksekliğinde açılır ve arkadaki harita dokunmaya açık kalır. Plan seçenekleri ve istasyon detayı aynı modal
/// içinde itilir; o sayfalarda modal tam yüksekliğe çıkar, geri dönülünce yeniden içerik yüksekliğine iner.
///
/// "Plan" plan sonucunu aynı yığına iter; geri oku Hedefler'e döner ve taslak kalır. Plan sonucundan açılan plan
/// seçenekleri kapanınca, seçenekler değiştiyse plan bir kez yeniden istenir. Haritadaki şarj durağına dokunulunca
/// istasyon detayı yığına itilir; görünümü uygulama katmanı verir (`stationDetail`, CLAUDE.md 5.3 notu).
///
/// **Durak sayfaları** (`DestinationsView+StopPages`): "Haritada gör", ⋮ menüsünden "Haritada yakından incele" veya
/// haritada şarj durağına uzun basma "Haritada plan"ı plan sonucunun üstüne iter. ⋮ menüsünden veya "Haritada
/// plan"dan "Alternatif istasyon bul" "Alternatif istasyonlar"ı (kodda "Durağı düzenle") iter; geri oku açıldığı
/// sayfaya döner. Değiştirme veya kaçınmadan sonra plana dönülür ve plan yeniden istenir. İki sayfa da içerik
/// yüksekliğindedir; harita seçili kartın noktasına yakınlaşır, haritadaki işarete dokunmak kartı seçer. Sayfalardan
/// çıkınca harita planı yeniden sığdırır.
///
/// Taslak uygulama katmanındadır (`draft` bağı): ekran listeyi sıralar, ters çevirir ve nokta kaldırır; yeni nokta
/// için aramayı kendisi açmaz, `onPick` ile bildirir (CLAUDE.md 5.3 kural 1). Haritanın önizlemesi (tahmini rota
/// veya plan) `onPreviewChange` ile bildirilir.
public struct DestinationsView<StationDetail: View>: View {
    enum Destination: Hashable {
        case planOptions
        case networks
        case picker(NetworkPickerMode)
        case planResult
        case station(Station)
        /// Seçili planın durakları, haritada kart kart.
        case planMap
        /// Seçili planın bu sıradaki şarj durağının alternatifleri.
        case editStop(Int)
    }

    // Durumların bir kısmı `private` değildir: durak sayfaları `DestinationsView+StopPages` dosyasındaki uzantıdadır.
    @Binding var draft: RouteDraft
    @State private var model: DestinationsModel
    @State var preferences: RoutePreferencesModel
    @State var plan: PlanResultModel
    @State private var planSave: PlanSaveModel
    @State var path: [Destination] = []
    @State private var fittedHeight: CGFloat?
    @State private var planHeight: CGFloat?
    @State var editHeight: CGFloat?
    @State var planMapHeight: CGFloat?
    /// Açık "Durağı düzenle" sayfasının durumu; harita da ondan beslenir.
    @State var stopEdit: StopEditModel?
    /// Açık "Haritada plan" sayfasının durumu; harita da ondan beslenir.
    @State var planMap: PlanMapModel?
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State var detent = PresentationDetent.medium
    /// Plan sonucu büyük kademede mi (durak listesi açık); istasyon detayından dönünce aynı kademeye geri gelinir.
    @State var isPlanExpanded = false
    /// Durak listesinde dokunulan noktanın haritadaki odağı.
    @State var focus: MapRoutePreview.Focus?
    /// "Plan" izni bekleniyor (kayıt/giriş modalı açık olabilir); ikinci dokunuş yok sayılır.
    @State private var isAuthorizingPlan = false
    /// Kayıtlı planla açılışta plan henüz kendiliğinden başlatılmadı.
    @State private var isLaunchPending = true
    private let launch: SavedPlanLaunch?
    private let catalog: any ChargingNetworkCatalog
    private let actions: DestinationsActions
    private let stationDetail: (Station, _ onBack: @escaping () -> Void) -> StationDetail

    /// - Parameters:
    ///   - draft: Rota taslağı.
    ///   - sources: Ön rota, plan, araç, batarya, konum, tercih ve ağ kaynakları.
    ///   - actions: Ekranın dışarı bildirdiği istekler.
    ///   - launch: Kayıtlı planla açılış; plan kendiliğinden başlar.
    ///   - stationDetail: Plan sonucunda şarj durağına dokunulunca itilen istasyon detayı; geri kapanışı verilir.
    public init(
        draft: Binding<RouteDraft>,
        sources: DestinationsSources,
        actions: DestinationsActions,
        launch: SavedPlanLaunch? = nil,
        @ViewBuilder stationDetail: @escaping (Station, _ onBack: @escaping () -> Void) -> StationDetail
    ) {
        self.init(
            draft: draft,
            model: DestinationsModel(
                estimator: sources.estimator,
                locationUpdates: sources.locationUpdates,
                estimateLabel: String(localized: "routePlanning.estimateLabel", bundle: .onsarj)
            ),
            preferences: RoutePreferencesModel(
                store: sources.preferencesStore, catalog: sources.networkCatalog,
                stationRepository: sources.stationRepository),
            plan: PlanResultModel(
                planner: sources.planner, vehicleRepository: sources.vehicleRepository,
                batteryStore: sources.batteryStore),
            planSave: PlanSaveModel(source: sources.savedPlans),
            catalog: sources.networkCatalog,
            actions: actions,
            launch: launch,
            stationDetail: stationDetail
        )
    }

    init(
        draft: Binding<RouteDraft>,
        model: DestinationsModel,
        preferences: RoutePreferencesModel,
        plan: PlanResultModel,
        planSave: PlanSaveModel,
        catalog: any ChargingNetworkCatalog,
        actions: DestinationsActions,
        launch: SavedPlanLaunch?,
        stationDetail: @escaping (Station, _ onBack: @escaping () -> Void) -> StationDetail
    ) {
        _draft = draft
        self.launch = launch
        _model = State(initialValue: model)
        _preferences = State(initialValue: preferences)
        _plan = State(initialValue: plan)
        _planSave = State(initialValue: planSave)
        self.catalog = catalog
        self.actions = actions
        self.stationDetail = stationDetail
    }

    public var body: some View {
        NavigationStack(path: $path) {
            DestinationsPage(
                draft: $draft,
                model: model,
                onBack: actions.onBack,
                onPlanOptions: { path.append(.planOptions) },
                onPick: actions.onPick,
                onPlan: { _ in startPlan() },
                onIdealHeightChange: { fittedHeight = $0 }
            )
            .navigationDestination(for: Destination.self, destination: destination)
        }
        .presentationDetents([fittedDetent, planDetent, editDetent, planMapDetent, .large], selection: $detent)
        .presentationBackgroundInteraction(.enabled(upThrough: interactiveDetent))
        .onChange(of: path) {
            if !path.contains(.planResult) {
                isPlanExpanded = false
                focus = nil
            }
            if !path.contains(where: \.isEditStop) {
                stopEdit = nil
            }
            if !path.contains(.planMap) {
                planMap = nil
            }
            updateDetent()
        }
        .onChange(of: detent) { _, detent in
            if path.last == .planResult { isPlanExpanded = detent == .large }
        }
        .onChange(of: plan.selectedID) { focus = nil }
        .onChange(of: fittedHeight) { updateDetent() }
        .onChange(of: planHeight) { updateDetent() }
        .onChange(of: editHeight) { updateDetent() }
        .onChange(of: planMapHeight) { updateDetent() }
        .onChange(of: draft, initial: true) { _, draft in model.draftDidChange(draft) }
        .onChange(of: planTrigger, initial: true) { _, trigger in requestPlan(trigger) }
        .onChange(of: model.canPlan, initial: true) { _, canPlan in launchPlanIfNeeded(canPlan: canPlan) }
        .onChange(of: mapPreview, initial: true) { _, preview in actions.onPreviewChange(preview) }
        .task { await model.observeLocation() }
        .task { await preferences.load() }
    }

    @ViewBuilder
    private func destination(_ destination: Destination) -> some View {
        switch destination {
        case .planOptions:
            PlanOptionsPage(
                model: preferences, onEditNetworks: { path.append(.networks) }, onBack: pop, onClose: closeOptions)
        case .networks:
            ChargingNetworksView(
                model: preferences, onAdd: { path.append(.picker($0)) }, onBack: pop, onClose: closeOptions)
        case .picker(let mode):
            NetworkPickerView(
                model: NetworkPickerModel(mode: mode, preferences: preferences, catalog: catalog),
                onBack: pop,
                onClose: closeOptions
            )
        case .planResult:
            planResultPage
        case .station(let station):
            stationDetail(station, pop)
        case .planMap:
            planMapPage
        case .editStop(let index):
            editStopPage(index)
        }
    }

    private var planResultPage: some View {
        PlanResultPage(
            title: Self.name(of: draft.destination),
            model: plan,
            saveModel: planSave,
            defaultSaveName: defaultSaveName,
            isExpanded: detent == .large,
            origin: draft.points.first,
            onBack: pop,
            onPlanOptions: { path.append(.planOptions) },
            onAddVehicle: actions.onAddVehicle,
            onStartDriving: actions.onStartDriving,
            onSelectStop: selectStop,
            onShowMap: { showPlanMap(at: 0) },
            onInspectStop: { showPlanMap(at: $0) },
            onFindAlternatives: { findAlternatives($0) },
            onIdealHeightChange: { planHeight = $0 }
        )
    }

    // MARK: - Plan

    /// Noktanın adı; kullanıcının konumunda "Benim konumum".
    private static func name(of point: RoutePoint) -> String {
        point.displayName ?? String(localized: "routePlanning.currentLocation", bundle: .onsarj)
    }

    /// Plan kaydının ad önerisi: "Antalya → Gaziantep".
    private var defaultSaveName: String {
        "\(Self.name(of: draft.origin)) → \(Self.name(of: draft.destination))"
    }

    /// Plan sonucu en üstteyken ne yapılacağı: tercihler okunduysa planı belirleyen girdilerle istek, okunamadıysa
    /// hata. Başka bir sayfadayken veya tercihler okunurken `nil` (istek atılmaz).
    private enum PlanTrigger: Equatable {
        case request(PlanResultModel.Input)
        case preferencesUnavailable
    }

    private var planTrigger: PlanTrigger? {
        guard path.last == .planResult else { return nil }
        switch preferences.loadState {
        case .loading: return nil
        case .failed: return .preferencesUnavailable
        case .loaded:
            let savedPlanID = launch?.draft == draft ? launch?.savedPlanID : nil
            return .request(
                PlanResultModel.Input(draft: draft, preferences: preferences.preferences, savedPlanID: savedPlanID))
        }
    }

    /// Kayıtlı planla açılışta plan, istenebilir olunca (konum biliniyorsa) bir kez kendiliğinden başlar.
    private func launchPlanIfNeeded(canPlan: Bool) {
        guard launch != nil, isLaunchPending, canPlan else { return }
        isLaunchPending = false
        startPlan()
    }

    /// "Plan": plan başlatan tek yol (K-30). İzin verilirse plan sonucu açılır ve istek oradan gider; verilmezse
    /// Hedefler'de kalınır.
    private func startPlan() {
        guard !isAuthorizingPlan, !path.contains(.planResult) else { return }
        isAuthorizingPlan = true
        Task {
            defer { isAuthorizingPlan = false }
            if await actions.authorizePlan() {
                path.append(.planResult)
            }
        }
    }

    private func requestPlan(_ trigger: PlanTrigger?) {
        switch trigger {
        case .request(let input):
            plan.request(input, currentLocation: model.currentLocation)
        case .preferencesUnavailable:
            plan.inputsUnavailable { [preferences] in Task { await preferences.load() } }
        case nil:
            if !path.contains(.planResult) { plan.cancel() }
        }
    }

    /// Haritanın önizlemesi: plan sonucu yığındayken ve plan geldiyse alternatifler, balonlar ve şarj durakları;
    /// tahmini rota çizgisi ve alternatif tahmini rotalar kalkar. Plan beklenirken veya alınamadıysa tahmini rota
    /// kalır. Durak sayfaları açıkken işaretler ve odak onlardan gelir.
    private var mapPreview: MapRoutePreview? {
        guard var preview = model.preview else { return nil }
        guard path.contains(.planResult), !plan.plans.isEmpty else { return preview }
        preview.geometry = []
        preview.label = nil
        preview.estimates = nil
        preview.plan = MapRoutePlan(
            plans: plan.plans,
            selectedID: plan.selectedID,
            onAlternativeTapped: { [plan] id in plan.select(id) },
            onChargeStopTapped: { station in chargeStopTapped(station) },
            onChargeStopLongPressed: { station in showPlanMap(of: station) },
            stopEdit: editingStop?.mapStopEdit,
            stopFocus: viewingPlanMap?.mapStopFocus,
            onStopEditMarkerTapped: { id in selectStopMarker(id) }
        )
        preview.focus = editingStop?.mapFocus ?? viewingPlanMap?.mapFocus ?? focus
        return preview
    }

    /// Durak listesinde bir karta dokunuldu: şarj durağında istasyon detayı itilir; başlangıç, ara durak ve hedefte
    /// harita o noktaya gider. Sayfa büyük kademedeyse önce orta kademeye iner ki nokta görünsün.
    private func selectStop(_ stop: RoutePlanStop) {
        if let station = stop.station {
            showStation(station)
            return
        }
        if detent == .large {
            isPlanExpanded = false
            detent = planDetent
        }
        focus = MapRoutePreview.Focus(coordinate: stop.coordinate, revision: (focus?.revision ?? 0) + 1)
    }

    /// Şarj durağının detayı plan sonucunun üstüne itilir; başka bir detay açıksa onun yerine geçer.
    func showStation(_ station: Station) {
        guard let index = path.firstIndex(of: .planResult) else { return }
        path = Array(path.prefix(through: index)) + [.station(station)]
    }

    /// Düzenlemeden sonra plan sonucuna dönülür.
    func returnToPlan() {
        guard let index = path.firstIndex(of: .planResult) else { return }
        path = Array(path.prefix(through: index))
    }

    // MARK: - Kademe ve gezinme

    /// Hedefler'in içerik yüksekliği.
    private var fittedDetent: PresentationDetent {
        fittedHeight.map { .height($0) } ?? .medium
    }

    /// Arkasındaki haritanın dokunmaya açık kaldığı en yüksek kademe: o sayfanın içerik yüksekliği.
    private var interactiveDetent: PresentationDetent {
        switch path.last {
        case .planResult: planDetent
        case .editStop: editDetent
        case .planMap: planMapDetent
        default: fittedDetent
        }
    }

    /// Plan sonucunun içerik yüksekliği.
    private var planDetent: PresentationDetent {
        planHeight.map { .height($0) } ?? .medium
    }

    private func updateDetent() {
        detent =
            switch path.last {
            case nil: fittedDetent
            case .planResult: isPlanExpanded ? .large : planDetent
            case .editStop: editDetent
            case .planMap: planMapDetent
            default: .large
            }
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    /// Plan seçenekleri sayfalarındaki X: seçenekler hangi sayfadan açıldıysa (Hedefler veya plan sonucu) oraya döner.
    private func closeOptions() {
        if let index = path.firstIndex(of: .planResult) {
            path = Array(path.prefix(through: index))
        } else {
            path.removeAll()
        }
    }
}
