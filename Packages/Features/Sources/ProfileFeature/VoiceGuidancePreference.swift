import SwiftUI

/// Navigasyonun sesli yönlendirme tercihi: açık mı ve ses düzeyi.
///
/// Cihazda (`UserDefaults`) saklanan yerel bir arayüz tercihidir; sunucu verisi değildir, K-26 kapsamına girmez.
/// `MapPreference` ile aynı yaklaşım: navigasyon ayarları ve uygulama katmanı değeri aynı anahtarlardan `@AppStorage`
/// ile okur; uygulama katmanı seçimi navigasyon oturumuna anında verir.
public struct VoiceGuidancePreference: Equatable, Sendable {
    /// Sesli yönlendirmenin ses düzeyi.
    public enum Volume: String, CaseIterable, Sendable {
        case low
        case medium
        case high

        /// SDK'ya verilen düzey (0…1).
        public var level: Float {
            switch self {
            case .low: 0.4
            case .medium: 0.7
            case .high: 1
            }
        }

        var titleKey: LocalizedStringKey {
            switch self {
            case .low: "settings.navigation.volume.low"
            case .medium: "settings.navigation.volume.medium"
            case .high: "settings.navigation.volume.high"
            }
        }
    }

    /// `UserDefaults` anahtarları. Noktasız: `@AppStorage` değişikliği başka bir okuyucuya da bildirir.
    public static let enabledStorageKey = "navigationVoiceEnabled"
    public static let volumeStorageKey = "navigationVoiceVolume"

    public let isEnabled: Bool
    public let volume: Volume

    public init(isEnabled: Bool, volume: Volume) {
        self.isEnabled = isEnabled
        self.volume = volume
    }

    /// Saklanan değerlerden okur; tanınmayan düzey `.high` sayılır.
    public init(storedEnabled: Bool, storedVolume: String?) {
        isEnabled = storedEnabled
        volume = storedVolume.flatMap(Volume.init(rawValue:)) ?? .high
    }
}
