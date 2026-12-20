import Foundation

/// Yolculuk sayılarının yerelleştirilmiş biçimleri: süre ("14 sa. 21 dk.") ve mesafe ("954 km"). Biçimler cihazın
/// diliyle üretilir; birimler koda yazılmaz, `Foundation` biçimleyicilerinden gelir. Plan sonucu ve kayıtlı planlar
/// aynı biçimi kullanır.
public enum TravelFormat {
    public static func duration(minutes: Int, locale: Locale = .current) -> String {
        Duration.seconds(minutes * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated).locale(locale))
    }

    public static func distance(km: Double, locale: Locale = .current) -> String {
        Measurement(value: km.rounded(), unit: UnitLength.kilometers).formatted(wholeUnits(locale))
    }

    /// Kısa birimli, ondalıksız ölçü biçimi ("954 km", "170 kWh").
    public static func wholeUnits<UnitType: Dimension>(_ locale: Locale) -> Measurement<UnitType>.FormatStyle {
        .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0)))
            .locale(locale)
    }
}
