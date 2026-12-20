import DesignSystem
import Localization
import SwiftUI

/// Ekran ve görünüm: tema, harita ve dil.
///
/// - **Tema:** Sistem / Açık / Koyu, `SegmentedControl` ile (plan seçeneklerindeki şarj duraklamalarıyla aynı
///   denetim). Seçim cihazda saklanır (`AppearancePreference`) ve uygulama kökü onu anında uygular.
/// - **Harita:** harita türü (Standart / Uydu, Tema ile aynı denetim) ve sade gece haritası anahtarı. Sade gece
///   yalnızca koyu görünümde etkilidir, açıklaması bunu söyler; uydu seçiliyken anahtar pasif ve kapalı görünür,
///   açıklama nedenini söyler. Seçimler cihazda saklanır (`MapPreference`) ve uygulama kökü onları haritaya anında
///   verir.
/// - **Dil:** uygulamanın dili; dokununca iOS Ayarlar'daki uygulama sayfası açılır. Uygulama içinde dil seçici yoktur.
struct DisplaySettingsPage: View {
    let onBack: () -> Void
    let onClose: () -> Void

    @AppStorage(AppearancePreference.storageKey) private var storedAppearance = AppearancePreference.system.rawValue
    @AppStorage(MapPreference.kindStorageKey) private var storedMapKind = MapStyleKind.standard.rawValue
    @AppStorage(MapPreference.simplifiedNightStorageKey) private var storedSimplifiedNight = false
    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                SettingsSection("settings.theme") {
                    SegmentedControl(
                        selection: appearance,
                        segments: AppearancePreference.allCases.map { .init($0, title: $0.titleKey) },
                        bundle: .onsarj
                    )
                }
                mapSection
                SettingsCard {
                    SettingsRow(
                        title: Text("settings.language", bundle: .onsarj),
                        value: Text(verbatim: languageName),
                        accessory: .external(hint: "settings.appSettings.hint"),
                        action: { openURL.openAppSettings() }
                    )
                }
            }
            .settingsContent()
        }
        .settingsPage(Text("settings.display", bundle: .onsarj), onBack: onBack, onClose: onClose)
    }

    private var mapSection: some View {
        SettingsSection("settings.map") {
            Text("settings.map.type", bundle: .onsarj)
                .font(Typography.secondary)
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, Spacing.lg)
            SegmentedControl(
                selection: mapKind,
                segments: MapStyleKind.allCases.map { .init($0, title: $0.titleKey) },
                bundle: .onsarj
            )
            SettingsCard {
                SettingsToggleRow(
                    title: Text("settings.map.simplifiedNight", bundle: .onsarj),
                    note: Text(
                        mapPreference.isSimplifiedNightAvailable
                            ? "settings.map.simplifiedNight.note" : "settings.map.simplifiedNight.unavailable",
                        bundle: .onsarj
                    ),
                    isOn: simplifiedNight,
                    isEnabled: mapPreference.isSimplifiedNightAvailable
                )
            }
        }
    }

    private var mapPreference: MapPreference {
        MapPreference(storedKind: storedMapKind, simplifiedNight: storedSimplifiedNight)
    }

    private var mapKind: Binding<MapStyleKind> {
        Binding(
            get: { mapPreference.kind },
            set: { storedMapKind = $0.rawValue }
        )
    }

    /// Uydu seçiliyken anahtar kapalı görünür; saklanan seçim korunur.
    private var simplifiedNight: Binding<Bool> {
        Binding(
            get: { mapPreference.appliesSimplifiedNight },
            set: { storedSimplifiedNight = $0 }
        )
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
}
