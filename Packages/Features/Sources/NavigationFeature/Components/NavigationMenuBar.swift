import DesignSystem
import Localization
import SwiftUI

/// Navigasyonun alt menüsü: alt şeridin altında, seçenekleri eşit aralıkla dizen tek satırlık kart.
///
/// Harita düğmeleriyle birlikte görünür ve kaybolur (`NavigationScreen`). Her simge en az `Spacing.minTapTarget`
/// dokunma alanındadır; yalnızca görsel olduğu için VoiceOver etiketi vardır.
struct NavigationMenuBar: View {
    let items: [NavigationMenuItem]
    let onSelect: (NavigationMenuItem) -> Void

    var body: some View {
        HStack(spacing: Spacing.sm) {
            ForEach(items) { item in
                Button {
                    onSelect(item)
                } label: {
                    item.icon
                        .font(Typography.sectionTitle)
                        .foregroundStyle(Theme.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.floatingMap)
                .accessibilityLabel(Text(item.labelKey, bundle: .onsarj))
                .accessibilityIdentifier(item.accessibilityIdentifier)
            }
        }
        .padding(Spacing.sm)
        .background(Theme.backgroundSheet, in: RoundedRectangle(cornerRadius: Radius.card))
    }
}
