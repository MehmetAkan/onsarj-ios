import DesignSystem
import SwiftUI

/// Kart şeridindeki bir kartın köşesindeki simge düğme: sayfa zemini renginde daire içinde simge, dokunma alanı
/// `Spacing.minTapTarget`. Metni yoktur; `label` VoiceOver'da okunur.
struct CardIconButton: View {
    let icon: AppIcon
    let color: Color
    let label: Text
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            icon
                .font(Typography.buttonSmall)
                .foregroundStyle(color)
                .frame(width: Spacing.xxl, height: Spacing.xxl)
                .background(Theme.backgroundSheet, in: Circle())
                .frame(width: Spacing.minTapTarget, height: Spacing.minTapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
