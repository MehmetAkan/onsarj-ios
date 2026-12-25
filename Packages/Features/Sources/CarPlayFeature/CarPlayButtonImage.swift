import DesignSystem
import SwiftUI
import UIKit

/// Araç ekranı simgesi (`CPMapButton`, manevra kartı): `AppIcon`'un açık ve koyu tema sürümü tek görselde
/// (`UIImageAsset`). Araç ekranı kendi
/// temasına uyanı seçer. Görsel, aracın ekran ölçeğinde çizilir (`CPInterfaceController.carTraitCollection`).
@MainActor
enum CarPlayButtonImage {
    /// - Parameter font: Simgenin boyutu; düğmelerde `Typography.button`, manevra kartında daha büyük.
    static func make(_ icon: AppIcon, scale: CGFloat, font: Font = Typography.button) -> UIImage {
        let asset = UIImageAsset()
        for style in [UIUserInterfaceStyle.light, .dark] {
            let renderer = ImageRenderer(
                content:
                    icon
                    .font(font)
                    .foregroundStyle(Theme.textPrimary)
                    .environment(\.colorScheme, style == .dark ? .dark : .light)
            )
            renderer.scale = scale
            guard let image = renderer.uiImage else { continue }
            let traits = UITraitCollection { traits in
                traits.userInterfaceStyle = style
                traits.displayScale = scale
            }
            asset.register(image, with: traits)
        }
        return asset.image(with: UITraitCollection(displayScale: scale))
    }
}
