import DesignSystem
import Localization
import SwiftUI

/// Ayarlar kartındaki satır: solda isteğe bağlı renkli simge karosu (`IconTile`), ad, adın altında isteğe bağlı
/// açıklama, isteğe bağlı değer ve sağda ok ya da dış bağlantı simgesi. Satırın tamamı dokunulabilir.
///
/// Büyük yazıda değer adın altına iner; taşmaz. VoiceOver adı etiket, değeri değer olarak okur; dış bağlantı satırı
/// uygulamadan çıkıldığını ipucuyla söyler.
struct SettingsRow: View {
    enum Accessory {
        /// Ayarlar'ın içinde bir sayfa açar.
        case disclosure
        /// Uygulamadan çıkar (tarayıcı, iOS Ayarlar).
        case external(hint: LocalizedStringKey)
        /// Sayfa açmayan eylem (ör. "Hesabı sil" onayı); sağda simge yok.
        case none
    }

    let title: Text
    var icon: AppIcon?
    /// Simge karosunun rengi; `icon` yoksa kullanılmaz.
    var iconTone = IconTile.Tone.gray
    /// Adın altındaki ikincil satır (ör. konum izninin durumu).
    var subtitle: Text?
    var value: Text?
    var accessory = Accessory.disclosure
    /// Geri alınamayan eylem (ör. "Hesabı sil"); ad hata rengindedir.
    var isDestructive = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.md) {
                if let icon {
                    IconTile(icon, tone: iconTone)
                }
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    label
                    if let subtitle {
                        subtitle
                            .font(Typography.secondary)
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                accessoryIcon
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            .font(Typography.body)
            .foregroundStyle(isDestructive ? Theme.textError : Theme.textPrimary)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
            .frame(minHeight: Spacing.minTapTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(value ?? subtitle ?? Text(verbatim: ""))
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
        case .none: EmptyView()
        }
    }

    private var hint: Text {
        switch accessory {
        case .disclosure, .none: Text(verbatim: "")
        case .external(let hint): Text(hint, bundle: .onsarj)
        }
    }
}

/// Ayarlar kartındaki salt okunur satır: ad, değer ve altında isteğe bağlı not. Dokunulamaz, ok taşımaz.
struct SettingsInfoRow: View {
    let title: Text
    let value: Text
    var note: Text?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.sm) {
                    title.foregroundStyle(Theme.textPrimary)
                    Spacer(minLength: Spacing.sm)
                    value.foregroundStyle(Theme.textSecondary).lineLimit(1)
                }
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    title.foregroundStyle(Theme.textPrimary)
                    value.foregroundStyle(Theme.textSecondary)
                }
            }
            .font(Typography.body)
            if let note {
                note
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, minHeight: Spacing.minTapTarget, alignment: .leading)
        .padding(.horizontal, Spacing.lg)
        .padding(.vertical, Spacing.md)
        .accessibilityElement(children: .combine)
    }
}

/// Ayarlar'ın kartı: satırlar kart zemininde, aralarında `InsetDivider`.
struct SettingsCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            content()
        }
        .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}
