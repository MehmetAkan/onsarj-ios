import DesignSystem
import SwiftUI
import UIKit

/// Manevra kartının zemini. `CPMapTemplate.guidanceBackgroundColor` atanmazsa CarPlay kendi rengini seçer (araçta
/// kırmızı göründü). Belgede rengin araç temasına göre çözüleceği yazmadığı için dinamik renk verilmez; aracın o anki
/// temasına çözülmüş sabit renk verilir ve tema değişince yeniden atanır. Değer `Theme.carGuidanceSurface`'tan gelir.
enum CarPlayGuidanceBackground {
    static func color(for contentStyle: UIUserInterfaceStyle) -> UIColor {
        let style: UIUserInterfaceStyle = contentStyle == .dark ? .dark : .light
        return UIColor(Theme.carGuidanceSurface).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
    }
}
