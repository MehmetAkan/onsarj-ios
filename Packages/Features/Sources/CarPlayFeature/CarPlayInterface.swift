import CarPlay
import CarPlayKit
import CoreLocation
import Localization
import OnsarjDomain

/// Araç ekranının kökü: taban görünümde harita, üstünde Apple'ın harita şablonu (`CPMapTemplate`) ve düğmeleri.
///
/// Sahne bağlandığında uygulama katmanı oluşturur ve bağlantı süresince tutar. Düğmeler `CarPlayMapButton`'dan,
/// davranışları `CarPlayMapScreen`'den gelir.
@MainActor
public final class CarPlayInterface {
    private let interfaceController: CPInterfaceController
    private let window: CPWindow
    private let mapTemplate = CPMapTemplate()
    private let screen: CarPlayMapScreen
    private let mapViewController: CarPlayMapViewController
    private let templateHandler: CarPlayMapTemplateHandler

    /// - Parameters:
    ///   - contentStyle: Aracın açık/koyu teması (`CPTemplateApplicationScene.contentStyle`).
    ///   - stationRepository: İstasyonların kaynağı.
    ///   - locationUpdates: Kullanıcının konum akışı.
    ///   - initialRegion: Konum gelene kadar gösterilen bölge.
    public init(
        interfaceController: CPInterfaceController,
        window: CPWindow,
        contentStyle: UIUserInterfaceStyle,
        stationRepository: any StationRepository,
        locationUpdates: @escaping () -> AsyncStream<CLLocation>,
        initialRegion: GeoBoundingBox?
    ) {
        self.interfaceController = interfaceController
        self.window = window
        screen = CarPlayMapScreen(
            stationRepository: stationRepository, locationUpdates: locationUpdates, initialRegion: initialRegion)
        mapViewController = CarPlayMapViewController(model: screen.model, contentStyle: contentStyle)
        templateHandler = CarPlayMapTemplateHandler(screen: screen)
        window.rootViewController = mapViewController
        mapTemplate.mapDelegate = templateHandler
        templateHandler.onPanningChanged = { [weak self] isPanning in self?.showButtons(isPanning: isPanning) }
        showButtons(isPanning: false)
        interfaceController.setRootTemplate(mapTemplate, animated: false, completion: nil)
    }

    /// Aracın açık/koyu teması değişti.
    public func contentStyleDidChange(_ contentStyle: UIUserInterfaceStyle) {
        mapViewController.contentStyle = contentStyle
    }

    private func showButtons(isPanning: Bool) {
        let buttons = isPanning ? CarPlayMapButton.panningButtons : CarPlayMapButton.allCases
        let scale = interfaceController.carTraitCollection.displayScale
        mapTemplate.mapButtons = buttons.map { button in
            let mapButton = CPMapButton { [weak self] _ in self?.handle(button) }
            mapButton.image = CarPlayButtonImage.make(button.icon, scale: scale)
            return mapButton
        }
        mapTemplate.trailingNavigationBarButtons = isPanning ? [doneButton] : []
    }

    private var doneButton: CPBarButton {
        CPBarButton(title: String(localized: "carplay.pan.done", bundle: .onsarj)) { [weak self] _ in
            self?.mapTemplate.dismissPanningInterface(animated: true)
        }
    }

    private func handle(_ button: CarPlayMapButton) {
        screen.perform(button) {
            mapTemplate.showPanningInterface(animated: true)
        }
    }
}
