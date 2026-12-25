#if DEBUG
import SwiftUI
import UIKit

/// Araç ekranı önizlemesinin penceresi; yalnızca Debug'da. Önizleme telefondaki her sayfanın, tam ekran navigasyon
/// dahil, üstünde kalsın diye ayrı bir pencerede durur. Panelin dışındaki dokunuşlar alttaki uygulamaya geçer.
final class CarPlayPreviewWindow: UIWindow {
    /// Panelin pencere içindeki yeri; SwiftUI bildirir (`CarPlayPreview`).
    final class PanelFrame {
        var rect: CGRect = .zero
    }

    private static var shared: CarPlayPreviewWindow?
    private let panel = PanelFrame()

    /// Önizleme istendiyse (`CarPlayPreview.isRequested`) etkin sahneye bir kez kurulur.
    static func installIfRequested(dependencies: AppDependencies) {
        guard CarPlayPreview.isRequested, shared == nil,
            let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.session.role == .windowApplication })
        else { return }
        let window = CarPlayPreviewWindow(windowScene: scene)
        window.windowLevel = .normal + 1
        let host = UIHostingController(rootView: CarPlayPreview(dependencies: dependencies, panel: window.panel))
        host.view.backgroundColor = .clear
        window.rootViewController = host
        window.isHidden = false
        shared = window
    }

    /// Panelin dışına düşen dokunuş alttaki pencereye bırakılır. SwiftUI içeriğe düşen dokunuşta da barındırıcı
    /// görünümü döndürdüğü için karar panelin yerine göre verilir. Panelden açılan onay penceresi dururken tüm
    /// dokunuşlar ona gider.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let isPresenting = rootViewController?.presentedViewController != nil
        guard isPresenting || panel.rect.contains(point) else { return nil }
        return super.hitTest(point, with: event)
    }
}
#endif
