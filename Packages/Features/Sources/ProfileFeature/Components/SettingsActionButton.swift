import DesignSystem
import Localization
import SwiftUI

/// Ayarlar sayfalarının tam genişlikte eylem düğmesi: kendi grubunda duran tek satır (kartlarla aynı zemin ve köşe),
/// ortada metin. Yıkıcı eylemde (hesabı silme) metin hata rengindedir.
struct SettingsActionButton: View {
    let titleKey: LocalizedStringKey
    var isDestructive = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(titleKey, bundle: .onsarj)
                .font(Typography.button)
                .foregroundStyle(isDestructive ? Theme.textError : Theme.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.md)
                .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget)
                .background(Theme.backgroundCard, in: shape)
                .contentShape(shape)
        }
        .buttonStyle(.plain)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
    }
}
