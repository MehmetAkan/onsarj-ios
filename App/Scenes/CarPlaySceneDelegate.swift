import CarPlay
import CarPlayFeature
import LocationKit
import NavigationFeature
import OnsarjCore
import Storage
import UIKit

/// Araç ekranının sahnesi. `Info.plist`'teki `UISceneConfigurations` bu sınıfı araç rolüne bağlar; kodla bağlamak
/// (`application(_:configurationForConnecting:options:)`) SwiftUI'da işe yaramaz: SwiftUI sahneyi kendi temsilcisiyle
/// açar ve o yöntemi ancak sonra çağırır, CarPlay de temsilcide araç yöntemlerini bulamayınca uygulamayı çökertir.
/// Telefon sahnesi SwiftUI'da kalır; bu sahne telefon ekranı hiç açılmadan da bağlanabilir (uygulama kapalıyken
/// sürücü araçta onsarj'a dokunur). Bu yüzden
/// backend hazırlığını kendisi de başlatır; `startBackend` yalnızca ilk çağrıda çalışır. Telefon yeniden başlayıp
/// kilidi hiç açılmamışsa oturum okunamaz; arayüz kilit açılana kadar kurulmaz (`CarPlayLockedNotice`).
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    private var interface: CarPlayInterface?
    /// İlk kilit açılışını bekleyen görev (`waitForFirstUnlock`).
    private var unlockWait: Task<Void, Never>?

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController,
        to window: CPWindow
    ) {
        guard FirstUnlockState.hasOccurred() else {
            waitForFirstUnlock(templateApplicationScene, interfaceController: interfaceController, window: window)
            return
        }
        connect(templateApplicationScene, interfaceController: interfaceController, window: window)
    }

    /// Telefon yeniden başladı ve kilidi hiç açılmadı: oturum ve ayarlar okunamaz. Bağımlılıklara dokunulmaz (oturum
    /// okunamayınca misafir sanılırdı); araçta durum yazar, kilit açılınca asıl arayüz kurulur.
    private func waitForFirstUnlock(
        _ scene: CPTemplateApplicationScene, interfaceController: CPInterfaceController, window: CPWindow
    ) {
        Log(.navigation).notice("Araç bağlandı; telefon yeniden başladıktan sonra kilidi hiç açılmamış, bekleniyor.")
        interfaceController.setRootTemplate(CarPlayLockedNotice.makeTemplate(), animated: false, completion: nil)
        unlockWait = Task { [weak self] in
            let unlocked = NotificationCenter.default.notifications(
                named: UIApplication.protectedDataDidBecomeAvailableNotification)
            for await _ in unlocked where FirstUnlockState.hasOccurred() {
                self?.connect(scene, interfaceController: interfaceController, window: window)
                return
            }
        }
    }

    private func connect(
        _ scene: CPTemplateApplicationScene, interfaceController: CPInterfaceController, window: CPWindow
    ) {
        unlockWait = nil
        let dependencies = AppDependencies.shared
        interface = CarPlayInterface(
            interfaceController: interfaceController,
            window: window,
            contentStyle: scene.contentStyle,
            navigation: dependencies.navigationSession,
            stationRepository: dependencies.stationRepository,
            locationUpdates: { [locationSource = dependencies.locationSource] in locationSource.locationUpdates() },
            initialRegion: dependencies.initialMapRegion,
            remainingTime: { [drive = dependencies.drive] in drive.screen?.remainingTime },
            onEndNavigation: { [drive = dependencies.drive] in Task { await drive.screen?.end() } },
            onNavigationCancelled: { [drive = dependencies.drive] in drive.screen?.close() },
            stopPrompt: { [drive = dependencies.drive] in drive.screen?.decision.map(CarPlayStopPrompt.init) },
            stopActions: .phone(dependencies.drive),
            launch: CarPlayLaunchModel(sources: .app(dependencies)),
            connectivity: NetworkReachability.updates,
            shortcuts: CarPlayDashboardSceneDelegate.shortcuts
        )
        dependencies.drive.onEndedByDriver = { [weak self] in self?.interface?.navigationEndedByDriver() }
        Task { await dependencies.startBackend() }
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController,
        from window: CPWindow
    ) {
        unlockWait?.cancel()
        unlockWait = nil
        interface?.disconnect()
        interface = nil
        AppDependencies.shared.drive.onEndedByDriver = {}
    }

    /// Aracın açık/koyu teması değişti; harita ve düğmeler aracın temasını izler (telefonunkini değil).
    func contentStyleDidChange(_ contentStyle: UIUserInterfaceStyle) {
        interface?.contentStyleDidChange(contentStyle)
    }
}
