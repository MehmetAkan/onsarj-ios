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
    }

    @Binding private var draft: RouteDraft
    @State private var model: DestinationsModel
    @State private var preferences: RoutePreferencesModel
    @State private var plan: PlanResultModel
    @State private var path: [Destination] = []
    @State private var fittedHeight: CGFloat?
    @State private var planHeight: CGFloat?
    @State private var detent = PresentationDetent.medium
    /// Plan sonucu büyük kademede mi (durak listesi açık); istasyon detayından dönünce aynı kademeye geri gelinir.
    @State private var isPlanExpanded = false
    /// Durak listesinde dokunulan noktanın haritadaki odağı.
    @State private var focus: MapRoutePreview.Focus?
    private let catalog: any ChargingNetworkCatalog
    private let actions: DestinationsActions
    private let stationDetail: (Station, _ onBack: @escaping () -> Void) -> StationDetail

    /// - Parameters:
    ///   - draft: Rota taslağı.
    ///   - sources: Ön rota, plan, araç, batarya, konum, tercih ve ağ kaynakları.
    ///   - actions: Ekranın dışarı bildirdiği istekler.
    ///   - stationDetail: Plan sonucunda şarj durağına dokunulunca itilen istasyon detayı; geri kapanışı verilir.
    public init(
        draft: Binding<RouteDraft>,
        sources: DestinationsSources,
        actions: DestinationsActions,
        @ViewBuilder stationDetail: @escaping (Station, _ onBack: @escaping () -> Void) -> StationDetail
    ) {
        self.init(
            draft: draft,
            model: DestinationsModel(
                estimator: sources.estimator,
                locationUpdates: sources.locationUpdates,
                estimateLabel: String(localized: "routePlanning.estimateLabel", bundle: .onsarj)
            ),
            preferences: RoutePreferencesModel(store: sources.preferencesStore, catalog: sources.networkCatalog),
            plan: PlanResultModel(
                planner: sources.planner, vehicleRepository: sources.vehicleRepository,
                batteryStore: sources.batteryStore),
            catalog: sources.networkCatalog,
            actions: actions,
            stationDetail: stationDetail
        )
    }

    init(
        draft: Binding<RouteDraft>,
        model: DestinationsModel,
        preferences: RoutePreferencesModel,
        plan: PlanResultModel,
        catalog: any ChargingNetworkCatalog,
        actions: DestinationsActions,
        stationDetail: @escaping (Station, _ onBack: @escaping () -> Void) -> StationDetail
    ) {
        _draft = draft
        _model = State(initialValue: model)
        _preferences = State(initialValue: preferences)
        _plan = State(initialValue: plan)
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
                onPlan: { _ in path.append(.planResult) },
                onIdealHeightChange: { fittedHeight = $0 }
            )
            .navigationDestination(for: Destination.self, destination: destination)
        }
        .presentationDetents([fittedDetent, planDetent, .large], selection: $detent)
        .presentationBackgroundInteraction(.enabled(upThrough: path.last == .planResult ? planDetent : fittedDetent))
        .onChange(of: path) {
            if !path.contains(.planResult) {
                isPlanExpanded = false
                focus = nil
            }
            updateDetent()
        }
        .onChange(of: detent) { _, detent in
            if path.last == .planResult { isPlanExpanded = detent == .large }
        }
        .onChange(of: plan.selectedID) { focus = nil }
        .onChange(of: fittedHeight) { updateDetent() }
        .onChange(of: planHeight) { updateDetent() }
        .onChange(of: draft, initial: true) { _, draft in model.draftDidChange(draft) }
        .onChange(of: planInput, initial: true) { _, input in requestPlan(input) }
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
            PlanResultPage(
                title: draft.destination.displayName
                    ?? String(localized: "routePlanning.currentLocation", bundle: .onsarj),
                model: plan,
                isExpanded: detent == .large,
                origin: draft.points.first,
                onBack: pop,
                onPlanOptions: { path.append(.planOptions) },
                onAddVehicle: actions.onAddVehicle,
                onStartDriving: actions.onStartDriving,
                onSelectStop: selectStop,
                onIdealHeightChange: { planHeight = $0 }
            )
        case .station(let station):
            stationDetail(station, pop)
        }
    }

    // MARK: - Plan

    /// Plan sonucu en üstteyken planı belirleyen girdiler; başka bir sayfadayken `nil` (istek atılmaz).
    private var planInput: PlanResultModel.Input? {
        guard path.last == .planResult, preferences.isLoaded else { return nil }
        return PlanResultModel.Input(draft: draft, preferences: preferences.preferences)
    }

    private func requestPlan(_ input: PlanResultModel.Input?) {
        if let input {
            plan.request(input, currentLocation: model.currentLocation)
        } else if !path.contains(.planResult) {
            plan.cancel()
        }
    }

    /// Haritanın önizlemesi: plan sonucu yığındayken ve plan geldiyse alternatifler, balonlar ve şarj durakları;
    /// tahmini rota çizgisi ve alternatif tahmini rotalar kalkar. Plan beklenirken veya alınamadıysa tahmini rota
    /// kalır.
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
            onChargeStopTapped: { station in showStation(station) }
        )
        preview.focus = focus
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
    private func showStation(_ station: Station) {
        guard let index = path.firstIndex(of: .planResult) else { return }
        path = Array(path.prefix(through: index)) + [.station(station)]
    }

    // MARK: - Kademe ve gezinme

    /// Hedefler'in içerik yüksekliği.
    private var fittedDetent: PresentationDetent {
        fittedHeight.map { .height($0) } ?? .medium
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
            default: .large
            }
    }

    private func pop() {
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
