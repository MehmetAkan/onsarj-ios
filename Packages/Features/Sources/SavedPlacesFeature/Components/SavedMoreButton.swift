import DesignSystem
import Localization
import SwiftUI

/// Kartın sağ üstündeki üç nokta: kaydın seçenekler menüsünü açar.
struct SavedMoreButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            AppIcon.more
                .font(Typography.body)
                .foregroundStyle(Theme.textSecondary)
                .frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("saved.menu.more", bundle: .onsarj))
    }
}
