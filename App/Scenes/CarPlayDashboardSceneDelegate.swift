import CarPlay
import CarPlayFeature
import LocationKit
import OnsarjCore
import UIKit

/// Gösterge panelinin (CarPlay Dashboard) sahnesi (`Info.plist`'teki `UISceneConfigurations` bağlar; bkz.
/// `CarPlaySceneDelegate`). Araç ekranının sahnesinden ayrıdır ve ondan önce de bağlanabilir. Telefon yeniden başlayıp
/// kilidi hiç açılmamışsa bağımlılıklara dokunulmaz (oturum okunamayınca misafir sanılırdı); panel kilit açılana kadar
/// boş kalır, sonra kurulur.
final class CarPlayDashboardSceneDelegate: UIResponder, CPTemplateApplicationDashboardSceneDelegate {
    /// Paneldeki düğmeyi araç ekranına taşır; iki sahne de aynı nesneyi kullanır.
    @MainActor static let shortcuts = CarPlayShortcutRelay()

    private var dashboard: CarPlayDashboard?
    /// İlk kilit açılışını bekleyen görev.
    private var unlockWait: Task<Void, Never>?

    func templateApplicationDashboardScene(
        _ templateApplicationDashboardScene: CPTemplateApplicationDashboardScene,
        didConnect dashboardController: CPDashboardController,
        to window: UIWindow
    ) {
        guard UIApplication.shared.isProtectedDataAvailable else {
            Log(.navigation).notice("Gösterge paneli bağlandı; telefonun kilidi hiç açılmamış, bekleniyor.")
            unlockWait = Task { [weak self] in
                let unlocked = NotificationCenter.default.notifications(
                    named: UIApplication.protectedDataDidBecomeAvailableNotification)
                for await _ in unlocked where UIApplication.shared.isProtectedDataAvailable {
                    self?.connect(dashboardController, window: window)
                    return
                }
            }
            return
        }
        connect(dashboardController, window: window)
    }

    private func connect(_ controller: CPDashboardController, window: UIWindow) {
        unlockWait = nil
        let dependencies = AppDependencies.shared
        dashboard = CarPlayDashboard(
            controller: controller,
            window: window,
            navigation: dependencies.navigationSession,
            locationUpdates: { [locationSource = dependencies.locationSource] in locationSource.locationUpdates() },
            initialRegion: dependencies.initialMapRegion,
            sources: .app(dependencies),
            relay: Self.shortcuts
        )
    }

    func templateApplicationDashboardScene(
        _ templateApplicationDashboardScene: CPTemplateApplicationDashboardScene,
        didDisconnect dashboardController: CPDashboardController,
        from window: UIWindow
    ) {
        unlockWait?.cancel()
        unlockWait = nil
        dashboard?.disconnect()
        dashboard = nil
    }
}
