/// Gösterge panelinde basılan düğmeyi araç ekranına taşır. Panel ve araç ekranı ayrı sahnelerdir; düğmeye basılınca
/// CarPlay uygulamayı araç ekranında öne getirir. Araç ekranı henüz bağlanmadıysa istek bekler ve bağlanınca uygulanır.
@MainActor
public final class CarPlayShortcutRelay {
    private var pending: CarPlayDashboardShortcut?

    /// Araç ekranının isteği uygulayan işlevi; araç ekranı ayrılınca `nil`.
    var onRequest: ((CarPlayDashboardShortcut) -> Void)? {
        didSet { deliver() }
    }

    public init() {}

    /// Panelde düğmeye basıldı. Bekleyen eski istek yenisiyle değişir.
    func request(_ shortcut: CarPlayDashboardShortcut) {
        pending = shortcut
        deliver()
    }

    private func deliver() {
        guard let onRequest, let shortcut = pending else { return }
        pending = nil
        onRequest(shortcut)
    }
}
