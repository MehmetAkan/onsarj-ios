import CarPlay
import CarPlayKit
import UIKit

/// Araç ekranındaki arayüzün kökü: CarPlay bağlandığında uygulama katmanı bir kez kurar, bağlantı kesilince bırakır.
///
/// Navigasyon uygulamasının yapısı (CarPlay App Programming Guide): pencerenin kökünde haritayı çizen taban görünüm,
/// şablon yığınının kökünde harita şablonu (`CPMapTemplate`). Harita düğmeleri ve navigasyon panelleri bu şablona
/// eklenir.
@MainActor
public final class CarPlayInterface {
    private let interfaceController: CPInterfaceController
    private let window: CPWindow
    private let mapTemplate = CPMapTemplate()

    public init(interfaceController: CPInterfaceController, window: CPWindow) {
        self.interfaceController = interfaceController
        self.window = window
        window.rootViewController = CarPlayMapViewController()
        interfaceController.setRootTemplate(mapTemplate, animated: false, completion: nil)
    }
}
