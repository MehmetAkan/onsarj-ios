import CarPlay
import CarPlayFeature
import LocationKit
import NavigationFeature
import UIKit

/// Araç ekranının sahnesi (`AppDelegate` tanımlar). Telefon sahnesi SwiftUI'da kalır; bu sahne
/// telefon ekranı hiç açılmadan da bağlanabilir (uygulama kapalıyken sürücü araçta onsarj'a dokunur). Bu yüzden
/// backend hazırlığını kendisi de başlatır; `startBackend` yalnızca ilk çağrıda çalışır.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    private var interface: CarPlayInterface?

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController,
        to window: CPWindow
    ) {
        let dependencies = AppDependencies.shared
        interface = CarPlayInterface(
            interfaceController: interfaceController,
            window: window,
            contentStyle: templateApplicationScene.contentStyle,
            navigation: dependencies.navigationSession,
            stationRepository: dependencies.stationRepository,
            locationUpdates: { [locationSource = dependencies.locationSource] in locationSource.locationUpdates() },
            initialRegion: dependencies.initialMapRegion,
            remainingTime: { [drive = dependencies.drive] in drive.screen?.remainingTime },
            onEndNavigation: { [drive = dependencies.drive] in Task { await drive.screen?.end() } },
            onNavigationCancelled: { [drive = dependencies.drive] in drive.screen?.close() },
            stopPrompt: { [drive = dependencies.drive] in drive.screen?.decision.map(CarPlayStopPrompt.init) },
            stopActions: .phone(dependencies.drive),
            launch: CarPlayLaunchModel(sources: .app(dependencies))
        )
        Task { await dependencies.startBackend() }
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController,
        from window: CPWindow
    ) {
        interface = nil
    }

    /// Aracın açık/koyu teması değişti; harita ve düğmeler aracın temasını izler (telefonunkini değil).
    func contentStyleDidChange(_ contentStyle: UIUserInterfaceStyle) {
        interface?.contentStyleDidChange(contentStyle)
    }
}
