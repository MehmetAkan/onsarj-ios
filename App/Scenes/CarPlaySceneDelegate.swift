import CarPlay
import CarPlayFeature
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
        interface = CarPlayInterface(interfaceController: interfaceController, window: window)
        Task { await dependencies.startBackend() }
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController,
        from window: CPWindow
    ) {
        interface = nil
    }
}
