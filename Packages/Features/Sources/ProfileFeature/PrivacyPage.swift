import DesignSystem
import Localization
import SwiftUI

/// Gizlilik ve veri: iOS Ayarlar'daki uygulama sayfası (altında konum izninin durumu), gizlilik politikası, kullanım
/// koşulları ve (yapılandırmada belgesi varsa) pazarlama izni.
///
/// Politika ve koşullar uygulama içinde Safari görünümüyle açılır; adresi tanımlı olmayan satır gösterilmez
/// (`SettingsLinks`).
struct PrivacyPage: View {
    let links: SettingsLinks
    let locationAccess: LocationAccess
    let marketing: MarketingConsentModel
    let onBack: () -> Void
    let onClose: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                generalSection
                if marketing.document != nil {
                    marketingSection
                }
            }
            .settingsContent()
        }
        .settingsPage(Text("settings.privacy", bundle: .onsarj), onBack: onBack, onClose: onClose)
        .task { await marketing.load() }
        .statusToast(
            marketing.failure.map {
                StatusToast(.error, message: String(localized: "common.saveFailed", bundle: .onsarj), id: $0)
            },
            placement: .modalHeader(leadingButton: true),
            closeLabel: Text("common.close", bundle: .onsarj),
            onDismiss: marketing.dismissFailure
        )
    }

    private var generalSection: some View {
        SettingsSection("privacy.section") {
            SettingsCard {
                SettingsRow(
                    title: Text("privacy.settings", bundle: .onsarj),
                    subtitle: Text(locationAccess.titleKey, bundle: .onsarj),
                    accessory: .external(hint: "settings.appSettings.hint"),
                    action: { openURL.openAppSettings() }
                )
                if let url = links.privacyPolicy {
                    InsetDivider()
                    webRow("privacy.policy", url: url)
                }
                if let url = links.termsOfUse {
                    InsetDivider()
                    webRow("privacy.terms", url: url)
                }
            }
        }
    }

    private var marketingSection: some View {
        SettingsSection("privacy.section.communication") {
            SettingsCard {
                SettingsToggleRow(
                    title: Text("consent.marketing.title", bundle: .onsarj),
                    note: Text("consent.marketing.settingsNote", bundle: .onsarj),
                    isOn: Binding(get: { marketing.isOn }, set: { value in Task { await marketing.set(value) } }),
                    isEnabled: !marketing.isSaving
                )
                .accessibilityIdentifier("privacy.marketing")
            }
        }
    }

    private func webRow(_ titleKey: LocalizedStringKey, url: URL) -> some View {
        SettingsRow(
            title: Text(titleKey, bundle: .onsarj),
            accessory: .external(hint: "settings.externalLink.hint"),
            action: { openURL(url) }
        )
    }
}
