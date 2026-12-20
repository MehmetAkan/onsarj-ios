import DesignSystem
import Localization
import OnsarjCore
import OnsarjDomain
import SwiftUI

/// Ayarlar listesinin en üstündeki profil kartı: baş harf rozeti, ad ve "Profili görüntüle" (Hesap sayfasını açar);
/// altında "Profili düzenle" (ad ve soyad sayfası).
///
/// Hesap henüz okunmadıysa ya da okunamadıysa ad yerine "Hesap" yazar, rozette hesap simgesi durur ve "Profili
/// düzenle" görünmez; satır yine Hesap sayfasını açar (sayfa kendi yükleme ve hata durumunu gösterir).
struct SettingsProfileCard: View {
    let account: UserAccount?
    let onView: () -> Void
    let onEdit: () -> Void

    @Environment(\.locale) private var locale
    /// Rozet yazıyla büyür (CLAUDE.md 6.7, `@ScaledMetric` istisnası).
    @ScaledMetric(relativeTo: .body) private var badgeSize = Spacing.xxl + Spacing.lg

    var body: some View {
        SettingsCard {
            viewRow
            if account != nil {
                InsetDivider()
                SettingsRow(title: Text("settings.profile.edit", bundle: .onsarj), action: onEdit)
            }
        }
    }

    /// Rozet, ad ve "Profili görüntüle"; Hesap sayfasını açar.
    private var viewRow: some View {
        Button(action: onView) {
            HStack(spacing: Spacing.md) {
                badge
                VStack(alignment: .leading, spacing: Spacing.xs / 2) {
                    title
                        .font(Typography.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("settings.profile.view", bundle: .onsarj)
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                AppIcon.disclosure
                    .font(Typography.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("settings.profile")
    }

    private var title: Text {
        if let name = account?.fullName, !name.isEmpty {
            Text(verbatim: name)
        } else {
            Text("settings.account", bundle: .onsarj)
        }
    }

    @ViewBuilder private var badge: some View {
        let initials = NameInitials.initials(of: account?.fullName ?? "", locale: locale)
        Group {
            if initials.isEmpty {
                AppIcon.settingsAccount.font(Typography.headline)
            } else {
                Text(verbatim: initials).font(Typography.headline)
            }
        }
        .foregroundStyle(Theme.onActionPrimary)
        .frame(width: badgeSize, height: badgeSize)
        .background(Theme.actionPrimary, in: Circle())
        .accessibilityHidden(true)
    }
}
