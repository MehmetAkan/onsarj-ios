import Foundation
import Localization
import OnsarjDomain

/// Plan sonucundaki sayıların yerelleştirilmiş biçimleri: süre ("14 sa. 21 dk."), yüzde ("%10"), mesafe ("954 km"),
/// enerji ("170 kWh") ve önerilen plana göre fark ("−14 dk."). Biçimler cihazın diliyle üretilir; birimler
/// koda yazılmaz, `Foundation` biçimleyicilerinden gelir.
enum PlanFormat {
    static func duration(minutes: Int, locale: Locale = .current) -> String {
        Duration.seconds(minutes * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated).locale(locale))
    }

    static func percent(_ value: Int, locale: Locale = .current) -> String {
        value.formatted(.percent.locale(locale))
    }

    static func distance(km: Double, locale: Locale = .current) -> String {
        Measurement(value: km.rounded(), unit: UnitLength.kilometers).formatted(wholeUnits(locale))
    }

    static func energy(kwh: Double, locale: Locale = .current) -> String {
        Measurement(value: kwh.rounded(), unit: UnitEnergy.kilowattHours).formatted(wholeUnits(locale))
    }

    /// Kısa birimli, ondalıksız ölçü biçimi ("954 km", "170 kWh").
    private static func wholeUnits<UnitType: Dimension>(_ locale: Locale) -> Measurement<UnitType>.FormatStyle {
        .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0)))
            .locale(locale)
    }

    /// Önerilen plana göre fark: kısa ise "−14 dk.", uzun ise "+38 dk.", eşitse "±0 dk.".
    static func delta(minutes: Int, locale: Locale = .current) -> String {
        signed(minutes, magnitude: duration(minutes: abs(minutes), locale: locale), locale: locale)
    }

    /// Mesafe farkı: "+12 km", "−4 km", "±0 km".
    static func delta(km: Int, locale: Locale = .current) -> String {
        signed(km, magnitude: distance(km: Double(abs(km)), locale: locale), locale: locale)
    }

    private static func signed(_ value: Int, magnitude: String, locale: Locale) -> String {
        let key: String.LocalizationValue =
            value < 0
            ? "routePlanning.delta.shorter \(magnitude)"
            : value > 0 ? "routePlanning.delta.longer \(magnitude)" : "routePlanning.delta.same \(magnitude)"
        return String(localized: key, bundle: .onsarj, locale: locale)
    }

    static func advantage(_ advantage: PlanAdvantage, locale: Locale = .current) -> String {
        switch advantage {
        case .energySaving: String(localized: "routePlanning.advantage.energySaving", bundle: .onsarj, locale: locale)
        case .fewerStops: String(localized: "routePlanning.advantage.fewerStops", bundle: .onsarj, locale: locale)
        case .faster: String(localized: "routePlanning.advantage.faster", bundle: .onsarj, locale: locale)
        }
    }
}
