import DesignSystem
import Localization
import SwiftUI

/// Ayarlar kartındaki satır: solda isteğe bağlı çizgi simge, ad, isteğe bağlı değer ve sağda ok ya da dış bağlantı
/// simgesi. Satırın tamamı dokunulabilir.
///
/// Büyük yazıda değer adın altına iner; taşmaz. VoiceOver adı etiket, değeri değer olarak okur; dış bağlantı satırı
/// uygulamadan çıkıldığını ipucuyla söyler.
struct SettingsRow: View {
    enum Accessory {
        /// Ayarlar'ın içinde bir sayfa açar.
        case disclosure
        /// Uygulamadan çıkar (tarayıcı, iOS Ayarlar).
        case external(hint: LocalizedStringKey)
    }

    let title: Text
    var icon: AppIcon?
    var value: Text?
    var accessory = Accessory.disclosure
    let action: () -> Void

    /// Simge sütununun genişliği; simgeler farklı genişlikte olsa da adlar aynı hizadan başlar. Simge yazıyla
    /// büyüdüğü için sütun da büyür (CLAUDE.md 6.7, `@ScaledMetric` istisnası).
    @ScaledMetric(relativeTo: .body) private var iconWidth = Spacing.xl

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.md) {
                if let icon {
                    icon.frame(width: iconWidth)
                }
                label
                accessoryIcon
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            .font(Typography.body)
            .foregroundStyle(Theme.textPrimary)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
            .frame(minHeight: Spacing.minTapTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(value ?? Text(verbatim: ""))
        .accessibilityHint(hint)
    }

    @ViewBuilder private var label: some View {
        if let value {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.sm) {
                    title
                    Spacer(minLength: Spacing.sm)
                    value.foregroundStyle(Theme.textSecondary).lineLimit(1)
                }
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    title
                    value.foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            title.frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private var accessoryIcon: some View {
        switch accessory {
        case .disclosure: AppIcon.disclosure
        case .external: AppIcon.externalLink
        }
    }

    private var hint: Text {
        switch accessory {
        case .disclosure: Text(verbatim: "")
        case .external(let hint): Text(hint, bundle: .onsarj)
        }
    }
}

/// Ayarlar'ın kartı: satırlar kart zemininde, aralarında `InsetDivider`.
struct SettingsCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            content()
        }
        .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card))
    }
}
