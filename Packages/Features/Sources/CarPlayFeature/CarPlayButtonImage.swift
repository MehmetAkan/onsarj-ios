import DesignSystem
import SwiftUI
import UIKit

/// `CPMapButton` simgesi: `AppIcon`'un açık ve koyu tema sürümü tek görselde (`UIImageAsset`). Araç ekranı kendi
/// temasına uyanı seçer. Görsel, aracın ekran ölçeğinde çizilir (`CPInterfaceController.carTraitCollection`).
@MainActor
enum CarPlayButtonImage {
    static func make(_ icon: AppIcon, scale: CGFloat) -> UIImage {
        let asset = UIImageAsset()
        for style in [UIUserInterfaceStyle.light, .dark] {
            let renderer = ImageRenderer(
                content:
                    icon
                    .font(Typography.button)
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
