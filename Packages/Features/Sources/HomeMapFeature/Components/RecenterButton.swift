import DesignSystem
import Localization
import SwiftUI

/// "Konumuma dön" butonu.
///
/// Simge, kamera konumu izlerken de değişmez (harita düğmeleri durumla simge değiştirmez).
struct RecenterButton: View {
    let action: () -> Void

    var body: some View {
        FloatingMapButton(
            icon: .recenter,
            accessibilityLabel: "home.map.accessibility.recenter",
            bundle: .onsarj,
            action: action
        )
    }
}
