import CarPlay
import CarPlayKit
import CoreLocation
import DesignSystem
import Localization
import NavigationEngine
import Observation
import OnsarjCore
import OnsarjDomain

/// Araç ekranının kökü: taban görünümde harita, üstünde Apple'ın harita şablonu (`CPMapTemplate`) ve düğmeleri.
///
/// Sahne bağlandığında uygulama katmanı oluşturur ve bağlantı süresince tutar. Düğmeler `CarPlayMapButton`'dan,
/// davranışları `CarPlayMapScreen`'den gelir. Telefonda başlayan navigasyon tek oturumdan dinlenir ve araçta
/// yansıtılır (`CarPlayGuidance`); yolculuk açıkken gezinme çubuğunda "Bitir" durur. Sürücünün kararını bekleyen
/// durum (durak, batarya, yeni plan, hedef) Apple'ın uyarısıyla sorulur (`CarPlayStopPrompter`); kaçırılan uyarı
/// gezinme çubuğundaki düğmeyle yeniden açılır. Navigasyon yokken araçtan başlatılır: yarım kalan yolculuk, Son
/// planlar ve Kayıtlı planlar (`CarPlayLauncher`). Bağlantı koparsa navigasyon sürer ve kısa bir uyarı çıkar
/// (`CarPlayOfflineNotice`); bağlantı gelince eksik yüklenen liste yenilenir. Araçtan ayrılınca `disconnect()`
/// çağrılır: araçtaki akış kapanır, navigasyon telefonda sürer. Gösterge panelindeki düğmeler buraya taşınır
/// (`CarPlayShortcutRelay`).
@MainActor
public final class CarPlayInterface {
    private let interfaceController: CPInterfaceController
    private let window: CPWindow
    private let mapTemplate = CPMapTemplate()
    private let screen: CarPlayMapScreen
    private let mapViewController: CarPlayMapViewController
    private let templateHandler: CarPlayMapTemplateHandler
    private let guidance: CarPlayGuidance
    private let prompter: CarPlayStopPrompter
    private let launcher: CarPlayLauncher
    private let offlineNotice: CarPlayOfflineNotice
    private var connectivityTask: Task<Void, Never>?
    private let shortcuts: CarPlayShortcutRelay
    private var isOffline = false
    private let stopPrompt: () -> CarPlayStopPrompt?
    private let onEndNavigation: () -> Void
    private let remainingTime: () -> TimeInterval?
    private var isPanning = false
    private var plansAfterNavigation = CarPlayPlansAfterNavigation()

    /// - Parameters:
    ///   - contentStyle: Aracın açık/koyu teması (`CPTemplateApplicationScene.contentStyle`).
    ///   - navigation: Uygulamanın tek navigasyon oturumu; araç yalnızca dinler.
    ///   - stationRepository: İstasyonların kaynağı.
    ///   - locationUpdates: Kullanıcının konum akışı.
    ///   - initialRegion: Konum gelene kadar gösterilen bölge.
    ///   - remainingTime: Hedefe kalan süre, kalan şarj süreleri dahil (telefondaki navigasyon ekranıyla aynı).
    ///   - onEndNavigation: Sürücü araçta "Bitir"i onayladı; telefondaki yolculuk da biter.
    ///   - onNavigationCancelled: Araç kendi navigasyonunu başlattı; bizimki durur, yolculuk sürdürülebilir kalır.
    ///   - stopPrompt: Sürücünün kararını bekleyen durum (telefondaki navigasyonla aynı); okunan değerler izlenir.
    ///   - stopActions: Araçta verilen kararlar; telefondaki navigasyonun aynı işlevleri.
    ///   - launch: Araçtan başlatma (açılış listesi); navigasyon yokken bağlanınca açılır.
    ///   - connectivity: Cihazın bağlantı durumu (`true` bağlı); ilk değer hemen gelir.
    ///   - shortcuts: Gösterge panelinde basılan düğmeler (Ev, İş, "Planlar"); navigasyon yokken uygulanır.
    public init(
        interfaceController: CPInterfaceController,
        window: CPWindow,
        contentStyle: UIUserInterfaceStyle,
        navigation: NavigationSession,
        stationRepository: any StationRepository,
        locationUpdates: @escaping () -> AsyncStream<CLLocation>,
        initialRegion: GeoBoundingBox?,
        remainingTime: @escaping () -> TimeInterval?,
        onEndNavigation: @escaping () -> Void,
        onNavigationCancelled: @escaping () -> Void,
        stopPrompt: @escaping () -> CarPlayStopPrompt?,
        stopActions: CarPlayStopActions,
        launch: CarPlayLaunchModel,
        connectivity: @escaping () -> AsyncStream<Bool>,
        shortcuts: CarPlayShortcutRelay
    ) {
        self.interfaceController = interfaceController
        self.window = window
        self.onEndNavigation = onEndNavigation
        self.remainingTime = remainingTime
        self.stopPrompt = stopPrompt
        self.shortcuts = shortcuts
        prompter = CarPlayStopPrompter(
            mapTemplate: mapTemplate, interfaceController: interfaceController, actions: stopActions)
        launcher = CarPlayLauncher(model: launch, mapTemplate: mapTemplate, interfaceController: interfaceController)
        offlineNotice = CarPlayOfflineNotice(mapTemplate: mapTemplate)
        screen = CarPlayMapScreen(
            navigation: navigation, stationRepository: stationRepository, locationUpdates: locationUpdates,
            initialRegion: initialRegion)
        mapViewController = CarPlayMapViewController(model: screen.model, contentStyle: contentStyle)
        mapTemplate.guidanceBackgroundColor = CarPlayGuidanceBackground.color(for: contentStyle)
        templateHandler = CarPlayMapTemplateHandler(screen: screen)
        let scale = interfaceController.carTraitCollection.displayScale
        guidance = CarPlayGuidance(mapTemplate: mapTemplate) { kind in
            CarPlayButtonImage.make(kind.icon, scale: scale, font: Typography.display)
        }
        window.rootViewController = mapViewController
        connect(onNavigationCancelled: onNavigationCancelled)
        showButtons()
        interfaceController.setRootTemplate(mapTemplate, animated: false, completion: nil)
        observeNavigation()
        if !guidance.isActive { Task { await launch.open() } }
        listen(connectivity: connectivity)
    }

    /// Bağlantı durumunu ve gösterge panelindeki düğmeleri dinlemeye başlar.
    private func listen(connectivity: @escaping () -> AsyncStream<Bool>) {
        connectivityTask = Task { [weak self] in
            for await isConnected in connectivity() {
                await self?.connectivityDidChange(isConnected: isConnected)
            }
        }
        shortcuts.onRequest = { [weak self] shortcut in self?.perform(shortcut) }
    }

    /// Araçtan ayrıldı: araçtaki akış kapanır, bağlantı izlenmez, harita bırakılır. Navigasyon telefonda sürer;
    /// yeniden bağlanınca yeni bir arayüz kurulur ve aynı oturumu kaldığı yerden gösterir.
    public func disconnect() {
        connectivityTask?.cancel()
        connectivityTask = nil
        shortcuts.onRequest = nil
        launcher.model.close()
        window.rootViewController = nil
    }

    /// Gösterge panelindeki düğme: Ev ya da İş için plan istenir, "Planlar" açılış listesini açar. Navigasyon
    /// sürerken düğmeler görünmez; arada gelen istek yok sayılır.
    private func perform(_ shortcut: CarPlayDashboardShortcut) {
        guard !guidance.isActive else { return }
        let model = launcher.model
        switch shortcut {
        case .place(let entry): Task { await model.select(entry) }
        case .plans: Task { await model.open() }
        }
    }

    private func connectivityDidChange(isConnected: Bool) async {
        isOffline = !isConnected
        offlineNotice.update(isOffline: isOffline, isGuiding: guidance.isActive)
        if isConnected { await launcher.model.connectionRestored() }
    }

    /// Şablonun bildirimlerini ve uyarı yöneticisini bağlar.
    private func connect(onNavigationCancelled: @escaping () -> Void) {
        mapTemplate.mapDelegate = templateHandler
        templateHandler.onPanningChanged = { [weak self] isPanning in
            self?.isPanning = isPanning
            self?.showButtons()
        }
        templateHandler.onNavigationCancelled = { [weak self] in
            self?.plansAfterNavigation.carCancelledNavigation()
            self?.guidance.carDidCancel()
            self?.showButtons()
            onNavigationCancelled()
        }
        templateHandler.onAlertDismissed = { [weak self] alert in
            self?.prompter.alertDidDismiss(alert)
            self?.offlineNotice.alertDidDismiss(alert)
        }
        prompter.onPromptChanged = { [weak self] in self?.showButtons() }
        interfaceController.delegate = templateHandler
        templateHandler.onTripStarted = { [weak self] choice in self?.launcher.start(choice) }
        templateHandler.onTemplateDisappeared = { [weak self] template in
            self?.launcher.templateDidDisappear(template)
        }
        templateHandler.onPreviewSelected = { [weak self] choice in
            guard let planID = CarPlayLauncher.planID(of: choice) else { return }
            self?.screen.model.selectPreviewedPlan(planID)
        }
        launcher.onPreviewChanged = { [weak self] in self?.previewDidChange() }
    }

    /// Planların önizlemesi açıldı ya da kapandı: harita planları çizer ya da istasyonlara döner, düğmeler yenilenir.
    private func previewDidChange() {
        let model = screen.model
        if launcher.isPreviewing {
            model.showTripPreview(
                launcher.previewedPlans, startsAtCurrentLocation: launcher.previewStartsAtCurrentLocation)
        } else {
            model.hideTripPreview()
        }
        showButtons()
    }

    /// Aracın açık/koyu teması değişti.
    public func contentStyleDidChange(_ contentStyle: UIUserInterfaceStyle) {
        mapViewController.contentStyle = contentStyle
        mapTemplate.guidanceBackgroundColor = CarPlayGuidanceBackground.color(for: contentStyle)
    }

    // MARK: - Navigasyon

    /// Oturumun ya da sürücünün kararını bekleyen durumun her değişiminde araçtaki yolculuk ve uyarı güncellenir.
    private func observeNavigation() {
        let navigation = screen.model.navigation
        withObservationTracking {
            navigationDidChange(
                status: navigation.status, request: navigation.request, remainingTime: remainingTime())
            prompter.update(stopPrompt())
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeNavigation() }
        }
    }

    private func navigationDidChange(
        status: NavigationStatus, request: NavigationRequest?, remainingTime: TimeInterval?
    ) {
        let wasActive = guidance.isActive
        let state = CarPlayGuidanceState(status, remainingTime: remainingTime)
        guidance.update(state, request: request)
        offlineNotice.update(isOffline: isOffline, isGuiding: guidance.isActive)
        guard guidance.isActive != wasActive else { return }
        if guidance.isActive {
            plansAfterNavigation.navigationStarted()
            launcher.model.close()
        } else if plansAfterNavigation.navigationDidEnd(in: state) {
            let model = launcher.model
            Task { await model.open() }
        }
        showButtons()
    }

    /// Sürücü navigasyonu bitirdi (telefonda ya da araçta "Bitir"); yolculuk araçta kapanınca Planlar listesi açılır.
    public func navigationEndedByDriver() {
        plansAfterNavigation.driverEnded()
    }

    private func confirmEnd() {
        let end = CPAlertAction(
            title: String(localized: "navigation.end.confirm", bundle: .onsarj), style: .destructive
        ) { [weak self] _ in
            self?.interfaceController.dismissTemplate(animated: true, completion: nil)
            self?.onEndNavigation()
        }
        let keepTitle = String(localized: "navigation.end.keep", bundle: .onsarj)
        let keep = CPAlertAction(title: keepTitle, style: .cancel) { [weak self] _ in
            self?.interfaceController.dismissTemplate(animated: true, completion: nil)
        }
        let alert = CPAlertTemplate(
            titleVariants: [String(localized: "navigation.end.title", bundle: .onsarj)], actions: [end, keep])
        interfaceController.presentTemplate(alert, animated: true, completion: nil)
    }

    // MARK: - Düğmeler

    private func showButtons() {
        let buttons = isPanning ? CarPlayMapButton.panningButtons : CarPlayMapButton.allCases
        let scale = interfaceController.carTraitCollection.displayScale
        mapTemplate.mapButtons = buttons.map { button in
            let mapButton = CPMapButton { [weak self] _ in self?.handle(button) }
            mapButton.image = CarPlayButtonImage.make(button.icon, scale: scale)
            return mapButton
        }
        mapTemplate.trailingNavigationBarButtons = trailingButtons
        mapTemplate.leadingNavigationBarButtons = leadingButtons
    }

    private var leadingButtons: [CPBarButton] {
        if isPanning { return [] }
        if launcher.isPreviewing { return [cancelPreviewButton] }
        return [guidance.isActive ? endButton : nil, reopenButton].compactMap { $0 }
    }

    private var trailingButtons: [CPBarButton] {
        if isPanning { return [doneButton] }
        return guidance.isActive || launcher.isPreviewing ? [] : [plansButton]
    }

    /// Açılış listesini açar (navigasyon yokken).
    private var plansButton: CPBarButton {
        CPBarButton(title: CarPlayLaunchText.title) { [weak self] _ in
            Log(.navigation).notice("Araç: Planlar düğmesine basıldı.")
            guard let model = self?.launcher.model else { return }
            Task { await model.open() }
        }
    }

    /// Planların özetinden açılış listesine döner.
    private var cancelPreviewButton: CPBarButton {
        CPBarButton(title: CarPlayLaunchText.cancel) { [weak self] _ in self?.launcher.model.showList() }
    }

    private var doneButton: CPBarButton {
        CPBarButton(title: String(localized: "carplay.pan.done", bundle: .onsarj)) { [weak self] _ in
            self?.mapTemplate.dismissPanningInterface(animated: true)
        }
    }

    private var endButton: CPBarButton {
        CPBarButton(title: String(localized: "navigation.end.confirm", bundle: .onsarj)) { [weak self] _ in
            self?.confirmEnd()
        }
    }

    /// Kaçırılan uyarıyı yeniden açar; karar beklenmiyorsa yoktur.
    private var reopenButton: CPBarButton? {
        prompter.reopenTitle.map { title in
            CPBarButton(title: title) { [weak self] _ in self?.prompter.reopen() }
        }
    }

    private func handle(_ button: CarPlayMapButton) {
        screen.perform(button) {
            mapTemplate.showPanningInterface(animated: true)
        }
    }
}
