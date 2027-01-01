import DesignSystem
import Localization
import MapEngine
import NavigationEngine
import OnsarjDomain
import SwiftUI

/// Tam ekran navigasyon: haritanın üstünde manevra bandı, altta varış saati ve kalan yol; durakta ve hedefte eylem
/// kartı. Rota hesaplanırken bekleme, alınamazsa sebebi ve "Tekrar dene". Yönlendirme sürerken haritaya dokununca
/// yakınlık ve konuma dönüş düğmeleri görünür (`NavigationMapControls`).
///
/// **Alt menü** (`NavigationMenuBar`): alt şeridin altında, harita düğmeleriyle birlikte görünür ve kaybolur (VoiceOver
/// açıksa hep görünür); bir kart karar beklerken ve "Şarj" şeridi açıkken gizlidir. "Şarj" alt şeritte kalan şarj
/// duraklarını kaydırmalı kartlarla gösterir (`ChargeStopsStrip`). Diğer seçenekler navigasyonun üstünde sayfa açar,
/// navigasyon arkada sürer; sayfanın görünümünü uygulama katmanı verir (`menuPage`). Menü haritanın kamera boşluğuna
/// eklenmez: her dokunuşta kamera kaymaz. Sayfa ya da şerit açıkken bir kart karar beklemeye başlarsa (durağa varış,
/// öneri) kapanır.
///
/// **Yer araması** (`RoutePlaceSearch`): arama sayfasında bir yer türü seçilince sayfa kapanır ve sonuçlar haritada
/// pin ve adla gösterilir; kamera aracı ve rotanın üzerindeki sonuçları ekrana sığdırır. Alt şeridin üstünde aramanın
/// etiketi (`RouteSearchChip`) durumu söyler ve "×" ile aramayı kaldırır. Pine dokununca yer kartı açılır; kart
/// kapansa da pinler kalır. Yer kartından istenen plan uygulanınca arama kalkar.
///
/// **Ara duraklar:** haritada numaralı ara durağa dokununca alt şeritte durak kartı açılır ve durak "Rotadan çıkar"
/// ile yolculuktan çıkarılabilir (`NavigationScreenModel+Stops`); durak bu arada geçilirse kart kapanır.
public struct NavigationScreen<MenuPage: View>: View {
    @Bindable private var model: NavigationScreenModel
    private let menuItems: [NavigationMenuItem]
    private let menuPage: (NavigationMenuPage, NavigationMenuContext) -> MenuPage
    /// Açık menü sayfası.
    @State private var openMenu: NavigationMenuPage?
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    /// Haritanın üstünü ve altını kapatan her şey (durum çubuğu, üst bant, alt şerit, alt menü, ana ekran çizgisi);
    /// harita kamerası ve süsleri bunların arasında kalır.
    @State private var coveredInsets = EdgeInsets()
    @State private var placeSearch: RoutePlaceSearch

    /// - Parameters:
    ///   - model: Ekranın durumu.
    ///   - placeSources: Rotada ve yakında yer araması, yer kartının ayrıntısı.
    ///   - menuItems: Alt menüdeki seçenekler, soldan sağa; boşsa menü gösterilmez.
    ///   - menuPage: Seçilen seçeneğin sayfası; bağlam sayfayı kapatır ya da bir yeri yer kartında gösterir.
    public init(
        model: NavigationScreenModel,
        placeSources: NavigationPlaceSources,
        menuItems: [NavigationMenuItem],
        @ViewBuilder menuPage: @escaping (NavigationMenuPage, NavigationMenuContext) -> MenuPage
    ) {
        self.model = model
        _placeSearch = State(
            initialValue: RoutePlaceSearch(
                sources: placeSources, session: model.session, journey: { [sync = model.sync] in sync.journey }))
        self.menuItems = menuItems
        self.menuPage = menuPage
    }

    public var body: some View {
        ZStack {
            NavigationMap(
                session: model.session, camera: model.camera, obscuredInsets: obscuredInsets,
                places: mapPlaces,
                onInteraction: {
                    model.mapControls.reveal()
                    model.chargeStops.keepAlive()
                },
                onPlaceTapped: { model.showPlace($0) },
                onSearchPlaceTapped: showResult,
                onRouteStopTapped: { model.showStop($0) }
            )
            .ignoresSafeArea()
            if showsMapControls {
                NavigationMapControls(camera: model.camera, visibility: model.mapControls)
            }
        }
        .onGeometryChange(for: EdgeInsets.self, of: \.safeAreaInsets) { coveredInsets = $0 }
        .safeAreaInset(edge: .top, spacing: 0) {
            topContent
                .padding(.horizontal, Spacing.screenMargin)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                if let category = placeSearch.category, model.failure == nil {
                    RouteSearchChip(
                        category: category, phase: placeSearch.phase,
                        onRetry: { Task { await search(category) } }, onClear: clearSearch)
                }
                bottomContent
                if showsMenu {
                    NavigationMenuBar(items: menuItems, onSelect: select)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.horizontal, Spacing.screenMargin)
            .animation(reduceMotion ? nil : .easeInOut, value: showsMenu)
        }
        .sheet(item: $openMenu) { item in
            menuPage(
                item,
                NavigationMenuContext(
                    model: model, onDismiss: { openMenu = nil },
                    onCategory: { category in
                        openMenu = nil
                        Task { await search(category) }
                    }))
        }
        .onChange(of: model.appliedPlacePlans) { clearSearch() }
        .onChange(of: model.session.stopMarkers) { model.closePassedStop() }
        .task(id: model.placePreview?.point.id) {
            guard let point = model.placePreview?.point else { return }
            await placeSearch.loadDetails(for: point)
        }
        .onChange(of: model.awaitsDecision) { _, awaits in
            guard awaits else { return }
            openMenu = nil
            model.closeChargeStops()
        }
        .task { await model.start() }
        .onChange(of: scenePhase) { _, phase in
            guard phase != .inactive else { return }
            model.setLiveUpdatesActive(phase == .active)
        }
        .statusToast(
            model.toast, placement: .top, closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: model.dismissToast
        )
        .alert(Text("navigation.end.title", bundle: .onsarj), isPresented: $model.confirmingEnd) {
            Button(role: .destructive) {
                Task { await model.end() }
            } label: {
                Text("navigation.end.confirm", bundle: .onsarj)
            }
            Button(role: .cancel) {
            } label: {
                Text("navigation.end.keep", bundle: .onsarj)
            }
        }
    }

    /// Harita düğmeleri yalnızca rota varken; rota hesaplanırken ya da hata kartında anlamsızdır.
    private var showsMapControls: Bool {
        guard model.failure == nil else { return false }
        switch model.session.status.phase {
        case .guiding, .arrivedAtStop, .arrived: return true
        case .idle, .routing, .failed: return false
        }
    }

    /// Alt menü: harita düğmeleriyle birlikte (VoiceOver'da hep), yalnızca yönlendirme sürerken.
    private var showsMenu: Bool {
        !menuItems.isEmpty && model.allowsMenu && (model.mapControls.isRevealed || isVoiceOverOn)
    }

    /// Kapalı alan ve bir boşluk. Güvenli alan ekleri (`safeAreaInset`) üst bandı, alt şeridi ve açıksa alt menüyü
    /// içerir; takip kamerası araç işaretini alt sınırın hemen üstüne koyduğundan araç kartların üstünde kalır.
    private var obscuredInsets: EdgeInsets {
        EdgeInsets(
            top: coveredInsets.top + Spacing.sm, leading: 0, bottom: coveredInsets.bottom + Spacing.xl, trailing: 0)
    }

    @ViewBuilder
    private var topContent: some View {
        if let maneuver = model.session.status.maneuver {
            NavigationTopBar(maneuver: maneuver, speed: model.session.status.speed)
        } else if model.session.status.phase == .routing {
            routingBanner
        }
    }

    @ViewBuilder
    private var bottomContent: some View {
        if let failure = model.failure {
            failureCard(failure)
        } else if let card = model.stopCard {
            StopActionCard(
                content: card, onPrimary: primaryAction, onSkip: { Task { await model.skipStop() } },
                onSetBattery: model.setBattery)
        } else if let check = model.batteryCheck {
            BatteryCheckCard(
                check: check, onSet: model.setCheckedBattery,
                onConfirm: { Task { await model.confirmBatteryCheck() } }, onDismiss: model.dismissBatteryCheck)
        } else if let question = model.chargeFeedback.question {
            ChargeFeedbackCard(
                question: question, onOK: { Task { await model.chargeFeedback.confirmOK() } },
                onProblem: model.chargeFeedback.showProblemKinds,
                onKind: { kind in Task { await model.chargeFeedback.reportProblem(kind) } },
                onDismiss: model.chargeFeedback.dismiss)
        } else if let proposal = model.proposal {
            ReplanProposalCard(
                // Yeni hedefe giden planda mevcut varışla fark anlamsızdır.
                plan: proposal, currentArrival: model.changesDestination(proposal) ? nil : summary.arrival,
                onApply: { Task { await model.applyProposal() } }, onKeep: model.dismissProposal)
        } else if let preview = model.placePreview {
            PlaceActionCard(
                preview: preview, routeInfo: preview.point.coordinate.flatMap(placeSearch.routeInfo(for:)),
                summary: placeSearch.details[preview.point.id], canAddStop: model.canAddStop,
                onAddStop: { Task { await model.addStop() } },
                onGoHere: { Task { await model.goHere() } }, onSetBattery: model.setPlaceBattery,
                onCancel: model.dismissPlace)
        } else if let stop = model.selectedStop {
            RouteStopCard(
                preview: stop, routeInfo: placeSearch.routeInfo(for: stop.coordinate),
                onRemove: { Task { await model.removeStop() } }, onSetBattery: model.setStopBattery,
                onCancel: model.dismissStop)
        } else if model.chargeStops.isOpen {
            ChargeStopsStrip(
                browser: model.chargeStops, onSelect: model.selectChargeStop, onClose: model.closeChargeStops)
        } else {
            TripSummaryBar(
                summary: summary, overview: model.session.routeOverview, isStale: model.isOffline,
                onShowRoute: model.camera.showRoute,
                onEnd: { model.confirmingEnd = true })
        }
    }

    // MARK: - Yer araması

    /// Sonuçların pinleri; rotanın üzerindekiler öne çıkar.
    private var mapPlaces: [MapPlace] {
        guard let category = placeSearch.category else { return [] }
        return placeSearch.results.map { result in
            MapPlace(
                id: result.id, name: result.place.name, coordinate: result.place.coordinate, icon: category.icon,
                isEmphasized: result.isOnRoute)
        }
    }

    /// Arar ve sonuçları aracın konumuyla birlikte ekrana sığdırır: önce rotanın üzerindekiler, yoksa hepsi.
    private func search(_ category: PlaceCategory) async {
        model.dismissPlace()
        await placeSearch.search(category)
        let onRoute = placeSearch.results.filter(\.isOnRoute)
        let shown = (onRoute.isEmpty ? placeSearch.results : onRoute).map(\.place.coordinate)
        guard !shown.isEmpty else { return }
        model.camera.show(shown + [placeSearch.vehicleCoordinate].compactMap { $0 })
    }

    private func clearSearch() {
        placeSearch.clear()
        model.dismissPlace()
        model.camera.recenter()
    }

    /// Pine dokunuldu: yerin kartı açılır.
    private func showResult(_ id: String) {
        guard let result = placeSearch.result(withID: id) else { return }
        model.showPlace(result.point)
    }

    private func select(_ item: NavigationMenuItem) {
        if let page = item.page {
            openMenu = page
        } else {
            model.showChargeStops()
        }
    }

    private var summary: NavigationSummary {
        NavigationSummary(
            status: model.session.status, stops: model.stops, forecast: model.liveForecast, now: .now)
    }

    private var routingBanner: some View {
        HStack(spacing: Spacing.md) {
            ProgressView()
            Text("navigation.routing", bundle: .onsarj)
                .font(Typography.headline)
            Spacer(minLength: 0)
        }
        .foregroundStyle(Theme.textPrimary)
        .padding(Spacing.lg)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.card))
        .accessibilityIdentifier("navigation.routing")
    }

    private func failureCard(_ failure: NavigationFailure) -> some View {
        VStack(spacing: Spacing.md) {
            RetryMessage(
                Text(LocalizedStringKey(Self.failureKey(failure)), bundle: .onsarj),
                retryTitle: Text("navigation.retry", bundle: .onsarj)
            ) { Task { await model.retry() } }
            SecondaryButton("navigation.close", bundle: .onsarj) { model.close() }
                .accessibilityIdentifier("navigation.close")
        }
        .padding(Spacing.lg)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.sheet))
        .accessibilityIdentifier("navigation.failure")
    }

    private func primaryAction() {
        Task {
            switch model.stopCard {
            case .arrivedAtCharger: await model.startCharging()
            case .charging: await model.finishCharging()
            case .arrivedAtDestination: await model.end()
            case nil: break
            }
        }
    }

    static func failureKey(_ failure: NavigationFailure) -> String {
        switch failure {
        case .noRoute: "navigation.failure.noRoute"
        case .offline: "navigation.failure.offline"
        case .unavailable: "navigation.failure.unavailable"
        }
    }
}
