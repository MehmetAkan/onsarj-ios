import SwiftUI
import UIKit

/// Uygulamanın görünüm tercihi: sistemi izler ya da açık veya koyu temada kalır.
///
/// Cihazda (`UserDefaults`, `storageKey`) saklanan yerel bir arayüz tercihidir; sunucu verisi değildir, K-26
/// kapsamına girmez. Ayarlar ve uygulama kökü değeri aynı anahtardan `@AppStorage` ile okur; kök seçimi anında
/// pencereye uygular (`userInterfaceStyle`).
public enum AppearancePreference: String, CaseIterable, Sendable {
    case system
    case light
    case dark

    /// `UserDefaults` anahtarı. Noktasız: `@AppStorage` değişikliği başka bir okuyucuya da bildirir.
    public static let storageKey = "appearancePreference"

    /// Saklanan değerden okur; değer yoksa veya tanınmıyorsa `.system`.
    public init(storedValue: String?) {
        self = storedValue.flatMap(Self.init(rawValue:)) ?? .system
    }

    /// Uygulama penceresinin arayüz stili; `.unspecified` sistemi izler.
    ///
    /// Kök, tercihi pencereye bununla uygular; açık modallar ve harita stili pencereyle birlikte geçer. SwiftUI'nin
    /// `preferredColorScheme(nil)`'ı kullanılmaz: koyudan Sistem'e dönüşü uygulamıyor (iOS 27, UI testiyle görüldü).
    public var userInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }

    var titleKey: LocalizedStringKey {
        switch self {
        case .system: "settings.theme.system"
        case .light: "settings.theme.light"
        case .dark: "settings.theme.dark"
        }
    }
}
