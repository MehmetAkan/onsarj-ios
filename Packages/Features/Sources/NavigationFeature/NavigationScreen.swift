import DesignSystem
import Localization
import NavigationEngine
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

    /// - Parameters:
    ///   - model: Ekranın durumu.
    ///   - menuItems: Alt menüdeki seçenekler, soldan sağa; boşsa menü gösterilmez.
    ///   - menuPage: Seçilen seçeneğin sayfası; bağlam sayfayı kapatır ya da bir yeri yer kartında gösterir.
    public init(
        model: NavigationScreenModel,
        menuItems: [NavigationMenuItem],
        @ViewBuilder menuPage: @escaping (NavigationMenuPage, NavigationMenuContext) -> MenuPage
    ) {
        self.model = model
        self.menuItems = menuItems
        self.menuPage = menuPage
    }

    public var body: some View {
        ZStack {
            NavigationMap(
                session: model.session, camera: model.camera, obscuredInsets: obscuredInsets,
                onInteraction: {
                    model.mapControls.reveal()
                    model.chargeStops.keepAlive()
                },
                onPlaceTapped: { model.showPlace($0) }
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
            VStack(spacing: Spacing.sm) {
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
            menuPage(item, NavigationMenuContext(model: model, onDismiss: { openMenu = nil }))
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
            ManeuverBanner(maneuver: maneuver)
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
        } else if let proposal = model.proposal {
            ReplanProposalCard(
                // Yeni hedefe giden planda mevcut varışla fark anlamsızdır.
                plan: proposal, currentArrival: model.changesDestination(proposal) ? nil : summary.arrival,
                onApply: { Task { await model.applyProposal() } }, onKeep: model.dismissProposal)
        } else if let preview = model.placePreview {
            PlaceActionCard(
                preview: preview, canAddStop: model.canAddStop, onAddStop: { Task { await model.addStop() } },
                onGoHere: { Task { await model.goHere() } }, onSetBattery: model.setPlaceBattery,
                onCancel: model.dismissPlace)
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
