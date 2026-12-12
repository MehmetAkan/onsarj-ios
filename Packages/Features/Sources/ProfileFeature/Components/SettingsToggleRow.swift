import DesignSystem
import SwiftUI

/// Ayarlar kartındaki anahtar satırı: ad, altında ikincil açıklama ve sağda anahtar.
///
/// Pasifken ad soluk yazılır ve açıklama nedenini söyler. VoiceOver adı etiket, açıklamayı ipucu olarak okur.
struct SettingsToggleRow: View {
    let title: Text
    let note: Text
    @Binding var isOn: Bool
    var isEnabled = true

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                title
                    .font(Typography.body)
                    .foregroundStyle(isEnabled ? Theme.textPrimary : Theme.textDisabled)
                note
                    .font(Typography.secondary)
                    .foregroundStyle(Theme.textSecondary)
            }
            .multilineTextAlignment(.leading)
        }
        .tint(Theme.brandPrimary)
        .disabled(!isEnabled)
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.md)
        .frame(minHeight: Spacing.minTapTarget)
        .accessibilityLabel(title)
        .accessibilityHint(note)
    }
}
