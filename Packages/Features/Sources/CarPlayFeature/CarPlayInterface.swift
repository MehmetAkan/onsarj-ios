import CarPlay
import CarPlayKit
import CoreLocation
import DesignSystem
import Localization
import NavigationEngine
import Observation
import OnsarjDomain

/// Araç ekranının kökü: taban görünümde harita, üstünde Apple'ın harita şablonu (`CPMapTemplate`) ve düğmeleri.
///
/// Sahne bağlandığında uygulama katmanı oluşturur ve bağlantı süresince tutar. Düğmeler `CarPlayMapButton`'dan,
/// davranışları `CarPlayMapScreen`'den gelir. Telefonda başlayan navigasyon tek oturumdan dinlenir ve araçta
/// yansıtılır (`CarPlayGuidance`); yolculuk açıkken gezinme çubuğunda "Bitir" durur.
@MainActor
public final class CarPlayInterface {
    private let interfaceController: CPInterfaceController
    private let window: CPWindow
    private let mapTemplate = CPMapTemplate()
    private let screen: CarPlayMapScreen
    private let mapViewController: CarPlayMapViewController
    private let templateHandler: CarPlayMapTemplateHandler
    private let guidance: CarPlayGuidance
    private let onEndNavigation: () -> Void
    private let remainingTime: () -> TimeInterval?
    private var isPanning = false

    /// - Parameters:
    ///   - contentStyle: Aracın açık/koyu teması (`CPTemplateApplicationScene.contentStyle`).
    ///   - navigation: Uygulamanın tek navigasyon oturumu; araç yalnızca dinler.
    ///   - stationRepository: İstasyonların kaynağı.
    ///   - locationUpdates: Kullanıcının konum akışı.
    ///   - initialRegion: Konum gelene kadar gösterilen bölge.
    ///   - remainingTime: Hedefe kalan süre, kalan şarj süreleri dahil (telefondaki navigasyon ekranıyla aynı).
    ///   - onEndNavigation: Sürücü araçta "Bitir"i onayladı; telefondaki yolculuk da biter.
    ///   - onNavigationCancelled: Araç kendi navigasyonunu başlattı; bizimki durur, yolculuk sürdürülebilir kalır.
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
        onNavigationCancelled: @escaping () -> Void
    ) {
        self.interfaceController = interfaceController
        self.window = window
        self.onEndNavigation = onEndNavigation
        self.remainingTime = remainingTime
        screen = CarPlayMapScreen(
            navigation: navigation, stationRepository: stationRepository, locationUpdates: locationUpdates,
            initialRegion: initialRegion)
        mapViewController = CarPlayMapViewController(model: screen.model, contentStyle: contentStyle)
        templateHandler = CarPlayMapTemplateHandler(screen: screen)
        let scale = interfaceController.carTraitCollection.displayScale
        guidance = CarPlayGuidance(mapTemplate: mapTemplate) { kind in
            CarPlayButtonImage.make(kind.icon, scale: scale, font: Typography.display)
        }
        window.rootViewController = mapViewController
        mapTemplate.mapDelegate = templateHandler
        templateHandler.onPanningChanged = { [weak self] isPanning in
            self?.isPanning = isPanning
            self?.showButtons()
        }
        templateHandler.onNavigationCancelled = { [weak self] in
            self?.guidance.carDidCancel()
            self?.showButtons()
            onNavigationCancelled()
        }
        showButtons()
        interfaceController.setRootTemplate(mapTemplate, animated: false, completion: nil)
        observeNavigation()
    }

    /// Aracın açık/koyu teması değişti.
    public func contentStyleDidChange(_ contentStyle: UIUserInterfaceStyle) {
        mapViewController.contentStyle = contentStyle
    }

    // MARK: - Navigasyon

    /// Oturumun durumu her değiştiğinde araçtaki yolculuk güncellenir.
    private func observeNavigation() {
        let navigation = screen.model.navigation
        withObservationTracking {
            navigationDidChange(
                status: navigation.status, request: navigation.request, remainingTime: remainingTime())
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeNavigation() }
        }
    }

    private func navigationDidChange(
        status: NavigationStatus, request: NavigationRequest?, remainingTime: TimeInterval?
    ) {
        let wasActive = guidance.isActive
        guidance.update(CarPlayGuidanceState(status, remainingTime: remainingTime), request: request)
        if guidance.isActive != wasActive { showButtons() }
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
        mapTemplate.trailingNavigationBarButtons = isPanning ? [doneButton] : []
        mapTemplate.leadingNavigationBarButtons = guidance.isActive && !isPanning ? [endButton] : []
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

    private func handle(_ button: CarPlayMapButton) {
        screen.perform(button) {
            mapTemplate.showPanningInterface(animated: true)
        }
    }
}
