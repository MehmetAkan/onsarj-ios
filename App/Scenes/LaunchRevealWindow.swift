import DesignSystem
import SwiftUI
import UIKit

/// Açılış efektinin (`LaunchReveal`) çizildiği, uygulama penceresinin ve bildirim penceresinin üstündeki pencere.
///
/// Efekt ayrı pencerede oynar: uygulama altta yüklenmeye devam eder ve açılışta sunulan her şey (karşılama, yarım
/// kalan yolculuk sorusu, modallar) efektin altında kalıp onunla birlikte ortaya çıkar. Pencere dokunuş almaz ve
/// erişilebilirlikten gizlidir. Görünüm tercihi uygulanmaz: zemin, sistemin açılış ekranı gibi sistemin temasını izler.
final class LaunchRevealWindow: UIWindow {
    init(scene: UIWindowScene, onReveal: @escaping (Animation?) -> Void, onFinished: @escaping () -> Void) {
        super.init(windowScene: scene)
        let host = UIHostingController(rootView: LaunchReveal(onReveal: onReveal, onFinished: onFinished))
        host.view.backgroundColor = .clear
        rootViewController = host
        backgroundColor = .clear
        windowLevel = UIWindow.Level(rawValue: UIWindow.Level.normal.rawValue + 2)
        accessibilityElementsHidden = true
        isHidden = false
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        false
    }

    /// Efekt bu açılışta oynamalı mı. UI testleri (`-onsarjBackend fixture`) efekti yalnızca
    /// `-onsarjLaunchReveal YES` ile görür; böylece diğer testler beklemez.
    static var shouldPlay: Bool {
        #if DEBUG
        if BackendDependencies.isFixtureRequested {
            return UserDefaults.standard.bool(forKey: "onsarjLaunchReveal")
        }
        #endif
        return true
    }

    /// Uygulamanın etkin telefon sahnesine pencereyi kurar; sahne henüz yoksa `nil`.
    static func install(
        onReveal: @escaping (Animation?) -> Void,
        onFinished: @escaping () -> Void
    ) -> LaunchRevealWindow? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.session.role == .windowApplication }
        return scene.map { LaunchRevealWindow(scene: $0, onReveal: onReveal, onFinished: onFinished) }
    }
}
