import DesignSystem
import Localization
import SwiftUI

/// Gizlilik ve veri: iOS Ayarlar'daki uygulama sayfası (altında konum izninin durumu), gizlilik politikası ve kullanım
/// koşulları.
///
/// Politika ve koşullar uygulama içinde Safari görünümüyle açılır; adresi tanımlı olmayan satır gösterilmez
/// (`SettingsLinks`).
struct PrivacyPage: View {
    let links: SettingsLinks
    let locationAccess: LocationAccess
    let onBack: () -> Void
    let onClose: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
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
            .settingsContent()
        }
        .settingsPage(Text("settings.privacy", bundle: .onsarj), onBack: onBack, onClose: onClose)
    }

    private func webRow(_ titleKey: LocalizedStringKey, url: URL) -> some View {
        SettingsRow(
            title: Text(titleKey, bundle: .onsarj),
            accessory: .external(hint: "settings.externalLink.hint"),
            action: { openURL(url) }
        )
    }
}
