import CarPlay
import Localization

/// Navigasyon sürerken bağlantı koptu: araç ekranında kısa bir uyarı yönlendirmenin sürdüğünü, varış ve batarya
/// tahmininin güncel olmadığını söyler (CLAUDE.md 5.5). Her kopuşta bir kez ve kısa süre görünür; bağlantı gelince ya
/// da yolculuk bitince kalkar. Sürücünün kararını bekleyen bir uyarı açıksa gösterilmez, o daha önemlidir.
@MainActor
final class CarPlayOfflineNotice {
    private let mapTemplate: CPMapTemplate
    private var state = CarPlayOfflineNoticeState()
    private var alert: CPNavigationAlert?

    init(mapTemplate: CPMapTemplate) {
        self.mapTemplate = mapTemplate
    }

    func update(isOffline: Bool, isGuiding: Bool) {
        switch state.update(isOffline: isOffline, isGuiding: isGuiding) {
        case .show: show()
        case .dismiss: dismiss()
        case .none: break
        }
    }

    /// Uyarı kapandı (süresi doldu ya da sürücü kapattı); aynı kopuşta yeniden gösterilmez.
    func alertDidDismiss(_ dismissed: CPNavigationAlert) {
        guard dismissed === alert else { return }
        alert = nil
        state.noticeClosed()
    }

    private func show() {
        guard mapTemplate.currentNavigationAlert == nil else {
            state.noticeClosed()
            return
        }
        let closeTitle = String(localized: "common.close", bundle: .onsarj)
        let close = CPAlertAction(title: closeTitle, style: .cancel) { [weak self] _ in self?.dismiss() }
        let alert = CPNavigationAlert(
            titleVariants: [String(localized: "carplay.offline.title", bundle: .onsarj)],
            subtitleVariants: [String(localized: "carplay.offline.message", bundle: .onsarj)],
            image: nil, primaryAction: close, secondaryAction: nil, duration: Self.duration)
        self.alert = alert
        mapTemplate.present(navigationAlert: alert, animated: true)
    }

    private func dismiss() {
        guard let alert, mapTemplate.currentNavigationAlert === alert else {
            self.alert = nil
            return
        }
        mapTemplate.dismissNavigationAlert(animated: true) { _ in }
    }

    /// Uyarının ekranda kaldığı süre (saniye).
    static let duration: TimeInterval = 8
}

/// Bağlantı uyarısının kararı; şablondan bağımsızdır, birim testleri bunu sınar.
struct CarPlayOfflineNoticeState: Equatable {
    enum Action: Equatable {
        case show
        case dismiss
        case none
    }

    private(set) var isShown = false
    /// Bu kopuşta uyarı gösterildi (ya da gösterilemedi); bağlantı gelene kadar yeniden gösterilmez.
    private(set) var isNotified = false

    mutating func update(isOffline: Bool, isGuiding: Bool) -> Action {
        if !isOffline { isNotified = false }
        if isShown, !(isOffline && isGuiding) {
            isShown = false
            return .dismiss
        }
        guard isOffline, isGuiding, !isNotified, !isShown else { return .none }
        isShown = true
        isNotified = true
        return .show
    }

    mutating func noticeClosed() {
        isShown = false
    }
}
