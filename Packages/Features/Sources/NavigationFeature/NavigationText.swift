import Foundation
import Localization
import OnsarjCore

/// Navigasyon ekranının metinleri ve sayı biçimleri.
enum NavigationText {
    static func localized(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), bundle: .onsarj)
    }

    static func format(_ key: String, _ arguments: any CVarArg...) -> String {
        String(format: localized(key), locale: .current, arguments: arguments)
    }

    /// Manevraya kalan mesafe: yol biçiminde, kısa birimle ("350 m", "1,2 km").
    static func maneuverDistance(meters: Double, locale: Locale = .current) -> String {
        Measurement(value: max(0, meters), unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road).locale(locale))
    }

    /// Kalan mesafe, tam kilometre ("412 km").
    static func remainingDistance(meters: Double, locale: Locale = .current) -> String {
        TravelFormat.distance(km: meters / 1000, locale: locale)
    }

    /// Varış saati ("18:40").
    static func clock(_ date: Date, locale: Locale = .current) -> String {
        date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale))
    }
}
