import DesignSystem
import Localization
import SwiftUI

/// Hakkında: logo, uygulamanın adı, sürüm ve derleme numarası; kullanım koşulları, açık kaynak lisansları ve Mapbox'ın
/// koşulları.
///
/// Kullanım koşullarının adresi tanımlı değilse o satır gösterilmez (`SettingsLinks`). Web sayfaları uygulama içinde
/// Safari görünümüyle açılır.
struct AboutPage: View {
    let termsURL: URL?
    let onOpenLicenses: () -> Void
    let onBack: () -> Void
    let onClose: () -> Void

    /// Mapbox SDK'larının lisansı bu koşullara bağlıdır (bkz. lisans metinleri).
    private static let mapboxTermsURL = URL(string: "https://www.mapbox.com/legal/tos")

    @Environment(\.openURL) private var openURL
    private let info = AppInfo(bundle: .main)

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                identity
                SettingsCard {
                    if let termsURL {
                        SettingsRow(
                            title: Text("privacy.terms", bundle: .onsarj),
                            accessory: .external(hint: "settings.externalLink.hint"),
                            action: { openURL(termsURL) }
                        )
                        InsetDivider()
                    }
                    SettingsRow(title: Text("settings.licenses", bundle: .onsarj), action: onOpenLicenses)
                    InsetDivider()
                    SettingsRow(
                        title: Text("settings.mapboxTerms", bundle: .onsarj),
                        accessory: .external(hint: "settings.externalLink.hint"),
                        action: openMapboxTerms
                    )
                }
            }
            .settingsContent()
        }
        .settingsPage(Text("settings.about", bundle: .onsarj), onBack: onBack, onClose: onClose)
    }

    private var identity: some View {
        VStack(spacing: Spacing.sm) {
            BrandAsset.logo
                .resizable()
                .scaledToFit()
                .frame(height: BrandAsset.logoHeight)
                .accessibilityHidden(true)
                .padding(.bottom, Spacing.sm)
            Text(verbatim: info.name)
                .font(Typography.headline)
                .foregroundStyle(Theme.textPrimary)
            Text(verbatim: info.versionText)
                .font(Typography.secondary)
                .monospacedDigit()
                .foregroundStyle(Theme.textSecondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.lg)
        .accessibilityElement(children: .combine)
    }

    private func openMapboxTerms() {
        guard let url = Self.mapboxTermsURL else { return }
        openURL(url)
    }
}
