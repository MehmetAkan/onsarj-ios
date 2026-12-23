import DesignSystem
import SwiftUI
import UIKit

/// Araç ekranının taban görünümü (CarPlay "base view"). Apple'ın kuralı gereği yalnızca harita çizer; düğme, kart ve
/// yazılar `CPMapTemplate` üzerinden gelir. Zemin uygulamanın açılış tonudur (`Theme.backgroundPrimary`), araç
/// ekranının açık/koyu temasını izler.
@MainActor
public final class CarPlayMapViewController: UIViewController {
    override public func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(Theme.backgroundPrimary)
    }
}
