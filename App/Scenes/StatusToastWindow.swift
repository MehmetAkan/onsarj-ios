import DesignSystem
import SwiftUI
import UIKit

/// Bildirimlerin (`StatusToastHost`) çizildiği, uygulama penceresinin üstündeki saydam pencere.
///
/// Modal ve alt sayfalar uygulama penceresinin içinde açıldığı için, bu pencerede çizilen bildirim hepsinin üstünde
/// kalır. Pencere dokunuşları yalnızca görünen bildirimin alanında alır; geri kalan her dokunuş alttaki pencereye
/// geçer. Görünüm tercihi (açık/koyu) uygulama penceresinden kopyalanır; sonraki değişiklikleri `RootView` sahnedeki
/// tüm pencerelere uygular.
final class StatusToastWindow: UIWindow {
    private let toastCenter: StatusToastCenter

    init(scene: UIWindowScene, center: StatusToastCenter) {
        toastCenter = center
        super.init(windowScene: scene)
        let host = UIHostingController(rootView: StatusToastHost(center: center).onsarjDynamicTypeRange())
        host.view.backgroundColor = .clear
        rootViewController = host
        backgroundColor = .clear
        windowLevel = UIWindow.Level(rawValue: UIWindow.Level.normal.rawValue + 1)
        overrideUserInterfaceStyle = scene.windows.first?.overrideUserInterfaceStyle ?? .unspecified
        isHidden = false
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        toastCenter.containsToast(at: point)
    }

    /// Uygulamanın etkin telefon sahnesine pencereyi kurar; sahne henüz yoksa `nil`.
    static func install(center: StatusToastCenter) -> StatusToastWindow? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.session.role == .windowApplication }
        return scene.map { StatusToastWindow(scene: $0, center: center) }
    }
}
