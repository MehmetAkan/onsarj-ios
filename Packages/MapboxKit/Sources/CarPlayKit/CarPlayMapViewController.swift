import SwiftUI
import UIKit

/// Araç ekranının taban görünümü (CarPlay "base view"). Apple'ın kuralı gereği yalnızca harita çizer; düğme, kart ve
/// yazılar `CPMapTemplate` üzerinden gelir.
///
/// Açık/koyu tema telefondan değil aracın kendi ayarından (`CPTemplateApplicationScene.contentStyle`) gelir; ayar
/// değişince `contentStyle` yeniden verilir.
@MainActor
public final class CarPlayMapViewController: UIViewController {
    private let model: CarPlayMapModel

    /// Aracın açık/koyu teması.
    public var contentStyle: UIUserInterfaceStyle {
        didSet { overrideUserInterfaceStyle = contentStyle }
    }

    public init(model: CarPlayMapModel, contentStyle: UIUserInterfaceStyle) {
        self.model = model
        self.contentStyle = contentStyle
        super.init(nibName: nil, bundle: nil)
        overrideUserInterfaceStyle = contentStyle
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    override public func viewDidLoad() {
        super.viewDidLoad()
        let host = UIHostingController(rootView: CarPlayMapView(model: model))
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }
}
