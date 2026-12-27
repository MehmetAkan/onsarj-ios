import CarPlay
import CarPlayKit
import CoreLocation
import NavigationEngine
import Observation
import OnsarjCore
import OnsarjDomain
import UIKit

/// Gösterge paneli (CarPlay Dashboard): küçük harita ve navigasyon yokken kısayol düğmeleri.
///
/// Navigasyon sürerken panelde sıradaki dönüşü Apple çizer; kaynağı araç ekranının navigasyon oturumudur
/// (`CarPlayGuidance`), panel ayrıca bir şey göndermez. Navigasyon yokken Ev, İş ya da "Planlar" düğmeleri durur
/// (`CarPlayDashboardShortcut`); basılınca araç ekranı öne gelir ve istek oraya taşınır (`CarPlayShortcutRelay`).
/// Düğmeler bağlanınca ve her navigasyon bitişinde yeniden kurulur.
@MainActor
public final class CarPlayDashboard {
    private let controller: CPDashboardController
    private let window: UIWindow
    private let model: CarPlayDashboardMapModel
    private let sources: CarPlayLaunchSources
    private let relay: CarPlayShortcutRelay
    private var loadTask: Task<Void, Never>?
    private var isConnected = true
    /// Son bakıldığında navigasyon sürüyordu.
    private var wasNavigating = false

    /// - Parameters:
    ///   - navigation: Uygulamanın tek navigasyon oturumu; panel yalnızca dinler.
    ///   - locationUpdates: Kullanıcının konum akışı.
    ///   - initialRegion: Konum gelene kadar gösterilen bölge.
    ///   - sources: Araçtan başlatmanın kaynakları; düğmeler açılış listesinin Ev ve İş satırlarından kurulur.
    ///   - relay: Basılan düğmeyi araç ekranına taşır.
    public init(
        controller: CPDashboardController,
        window: UIWindow,
        navigation: NavigationSession,
        locationUpdates: @escaping () -> AsyncStream<CLLocation>,
        initialRegion: GeoBoundingBox?,
        sources: CarPlayLaunchSources,
        relay: CarPlayShortcutRelay
    ) {
        self.controller = controller
        self.window = window
        self.sources = sources
        self.relay = relay
        model = CarPlayDashboardMapModel(
            navigation: navigation, locationUpdates: locationUpdates, initialRegion: initialRegion)
        window.rootViewController = CarPlayMapViewController(dashboard: model)
        observeNavigation()
        if !wasNavigating { loadShortcuts() }
    }

    /// Panel ayrıldı: düğmeler kaldırılır, harita bırakılır.
    public func disconnect() {
        isConnected = false
        loadTask?.cancel()
        loadTask = nil
        controller.shortcutButtons = []
        window.rootViewController = nil
    }

    /// Navigasyon bitince düğmeler yeniden kurulur (Ev ya da İş bu arada değişmiş olabilir).
    private func observeNavigation() {
        wasNavigating = withObservationTracking {
            model.isNavigating
        } onChange: { [weak self] in
            Task { @MainActor in self?.navigationMayHaveChanged() }
        }
    }

    private func navigationMayHaveChanged() {
        guard isConnected else { return }
        let didNavigate = wasNavigating
        observeNavigation()
        if didNavigate, !wasNavigating { loadShortcuts() }
    }

    private func loadShortcuts() {
        loadTask?.cancel()
        loadTask = Task { [weak self, sources] in
            let isBlocked = await sources.blocker() != nil
            let entries = isBlocked ? nil : await sources.entries()
            guard !Task.isCancelled else { return }
            self?.show(CarPlayDashboardShortcut.make(entries: entries, isBlocked: isBlocked))
        }
    }

    private func show(_ shortcuts: [CarPlayDashboardShortcut]) {
        let scale = window.traitCollection.displayScale
        Log(.navigation).notice("Gösterge paneli kısayol düğmeleri verildi: \(shortcuts.count).")
        controller.shortcutButtons = shortcuts.map { shortcut in
            CPDashboardButton(
                titleVariants: [shortcut.title], subtitleVariants: shortcut.subtitle.map { [$0] } ?? [],
                image: CarPlayButtonImage.make(shortcut.icon, scale: scale)
            ) { [relay] _ in
                relay.request(shortcut)
            }
        }
    }
}
