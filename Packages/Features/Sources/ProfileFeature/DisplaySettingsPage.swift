import DesignSystem
import Localization
import SwiftUI
import UIKit

/// Ekran ve görünüm: tema ve dil.
///
/// - **Tema:** Sistem / Açık / Koyu, `SegmentedControl` ile (plan seçeneklerindeki şarj duraklamalarıyla aynı
///   denetim). Seçim cihazda saklanır (`AppearancePreference`) ve uygulama kökü onu anında uygular.
/// - **Dil:** uygulamanın dili; dokununca iOS Ayarlar'daki uygulama sayfası açılır. Uygulama içinde dil seçici yoktur.
struct DisplaySettingsPage: View {
    let onBack: () -> Void
    let onClose: () -> Void

    @AppStorage(AppearancePreference.storageKey) private var storedAppearance = AppearancePreference.system.rawValue
    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                section("settings.theme") {
                    SegmentedControl(
                        selection: appearance,
                        segments: AppearancePreference.allCases.map { .init($0, title: $0.titleKey) },
                        bundle: .onsarj
                    )
                }
                SettingsCard {
                    SettingsRow(
                        title: Text("settings.language", bundle: .onsarj),
                        value: Text(verbatim: languageName),
                        accessory: .external(hint: "settings.language.hint"),
                        action: openAppSettings
                    )
                }
            }
            .settingsContent()
        }
        .settingsPage(Text("settings.display", bundle: .onsarj), onBack: onBack, onClose: onClose)
    }

    private var appearance: Binding<AppearancePreference> {
        Binding(
            get: { AppearancePreference(storedValue: storedAppearance) },
            set: { storedAppearance = $0.rawValue }
        )
    }

    /// Uygulamanın şu anki dili, kendi dilinde (ör. "Türkçe").
    private var languageName: String {
        let code = Bundle.main.preferredLocalizations.first ?? locale.identifier
        return locale.localizedString(forLanguageCode: code)?.capitalized(with: locale) ?? code
    }

    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }

    private func section(_ titleKey: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text(titleKey, bundle: .onsarj)
                .font(Typography.headline)
                .foregroundStyle(Theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }
}
