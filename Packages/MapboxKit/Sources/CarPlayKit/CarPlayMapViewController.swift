import SwiftUI
import UIKit

/// Araç ekranının ve gösterge panelinin taban görünümü (CarPlay "base view"). Apple'ın kuralı gereği yalnızca harita
/// çizer; düğme, kart ve yazılar `CPMapTemplate` ya da panelde Apple üzerinden gelir.
///
/// Açık/koyu tema telefondan değil aracın kendi ayarından gelir: araç ekranında
/// `CPTemplateApplicationScene.contentStyle` (ayar değişince `contentStyle` yeniden verilir), panelde pencerenin
/// kendi teması (`contentStyle` `.unspecified` kalır).
@MainActor
public final class CarPlayMapViewController: UIViewController {
    private let content: AnyView

    /// Aracın açık/koyu teması; `.unspecified` pencerenin temasını izler.
    public var contentStyle: UIUserInterfaceStyle {
        didSet { overrideUserInterfaceStyle = contentStyle }
    }

    /// Araç ekranının haritası.
    public convenience init(model: CarPlayMapModel, contentStyle: UIUserInterfaceStyle) {
        self.init(content: AnyView(CarPlayMapView(model: model)), contentStyle: contentStyle)
    }

    /// Gösterge panelinin küçük haritası.
    public convenience init(dashboard model: CarPlayDashboardMapModel) {
        self.init(content: AnyView(CarPlayDashboardMapView(model: model)), contentStyle: .unspecified)
    }

    private init(content: AnyView, contentStyle: UIUserInterfaceStyle) {
        self.content = content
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
        let host = UIHostingController(rootView: content)
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }
}
