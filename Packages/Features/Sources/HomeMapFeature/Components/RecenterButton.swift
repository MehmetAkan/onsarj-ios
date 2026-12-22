import DesignSystem
import Localization
import SwiftUI

/// "Konumuma dön" butonu.
///
/// Kamera konumu izlerken simgenin sivri ucu yukarı, kullanıcı haritayı kaydırıp izlemeyi bozunca sağ üste bakar.
struct RecenterButton: View {
    let isFollowing: Bool
    let action: () -> Void

    var body: some View {
        FloatingMapButton(
            icon: .recenter,
            accessibilityLabel: "home.map.accessibility.recenter",
            bundle: .onsarj,
            iconRotation: FloatingMapButton.recenterRotation(isFollowing: isFollowing),
            action: action
        )
    }
}
