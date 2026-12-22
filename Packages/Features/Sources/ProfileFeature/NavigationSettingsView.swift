import DesignSystem
import Localization
import SwiftUI

/// Navigasyon sürerken açılan kısa ayarlar sayfası (navigasyonun alt menüsündeki Ayarlar).
///
/// - **Sesli yönlendirme:** anahtar. Kapalıyken ses düzeyi gizlenir.
/// - **Ses düzeyi:** Düşük / Orta / Yüksek, `SegmentedControl` ile. Bağlantı yokken cihazın kendi sesi kullanıldığı
///   için açıklama bunu söyler.
/// - **Tema:** Ekran ve görünüm'deki seçimin aynısı (`AppearancePreference`).
///
/// Seçimler cihazda saklanır (`VoiceGuidancePreference`, `AppearancePreference`); uygulama katmanı onları navigasyon
/// oturumuna ve pencereye anında uygular. Sayfa yığınsızdır, yalnızca X ile kapanır.
public struct NavigationSettingsView: View {
    private let onClose: () -> Void

    @AppStorage(VoiceGuidancePreference.enabledStorageKey) private var storedVoiceEnabled = true
    @AppStorage(VoiceGuidancePreference.volumeStorageKey) private var storedVolume =
        VoiceGuidancePreference.Volume.high.rawValue
    @AppStorage(AppearancePreference.storageKey) private var storedAppearance = AppearancePreference.system.rawValue

    public init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                SettingsCard {
                    SettingsToggleRow(
                        title: Text("settings.navigation.voice", bundle: .onsarj),
                        note: Text("settings.navigation.voice.note", bundle: .onsarj),
                        isOn: $storedVoiceEnabled
                    )
                }
                if storedVoiceEnabled {
                    SettingsSection("settings.navigation.volume") {
                        SegmentedControl(
                            selection: volume,
                            segments: VoiceGuidancePreference.Volume.allCases.map { .init($0, title: $0.titleKey) },
                            bundle: .onsarj
                        )
                        Text("settings.navigation.volume.note", bundle: .onsarj)
                            .font(Typography.secondary)
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.horizontal, Spacing.lg)
                    }
                }
                SettingsSection("settings.theme") {
                    SegmentedControl(
                        selection: appearance,
                        segments: AppearancePreference.allCases.map { .init($0, title: $0.titleKey) },
                        bundle: .onsarj
                    )
                }
            }
            .settingsContent()
        }
        .settingsPage(Text("settings.navigation.title", bundle: .onsarj), onBack: nil, onClose: onClose)
    }

    private var volume: Binding<VoiceGuidancePreference.Volume> {
        Binding(
            get: { VoiceGuidancePreference(storedEnabled: storedVoiceEnabled, storedVolume: storedVolume).volume },
            set: { storedVolume = $0.rawValue }
        )
    }

    private var appearance: Binding<AppearancePreference> {
        Binding(
            get: { AppearancePreference(storedValue: storedAppearance) },
            set: { storedAppearance = $0.rawValue }
        )
    }
}
