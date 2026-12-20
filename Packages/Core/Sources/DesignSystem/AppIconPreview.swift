#if DEBUG
import SwiftUI

/// Tüm simgeler, gövde metni boyutunda: setin tutarlılığını (çizgi kalınlığı, boyut, hiza) tek bakışta denetlemek için.
#Preview("AppIcon") {
    ScrollView {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: Spacing.minTapTarget))], spacing: Spacing.md) {
            ForEach(AppIcon.allCases, id: \.self) { icon in
                icon.frame(minWidth: Spacing.minTapTarget, minHeight: Spacing.minTapTarget)
            }
        }
        .padding(Spacing.xl)
    }
    .font(Typography.body)
    .foregroundStyle(Theme.textPrimary)
    .background(Theme.backgroundSheet)
}
#endif
