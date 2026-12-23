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

    /// Yakındaki bir yerin uzaklığı (istasyon ve yer listeleri): "850 m", "1,2 km", "14 km". Metre 10'a yuvarlanır,
    /// en az "10 m"; 10 km'nin altında kilometre bir ondalıkla, üstünde tam sayıyla yazılır. `width: .wide`
    /// VoiceOver içindir ("1 kilometre"). Birim yerel ayarla değişmez.
    public static func nearbyDistance(
        km: Double, width: Measurement<UnitLength>.FormatStyle.UnitWidth = .abbreviated, locale: Locale = .current
    ) -> String {
        let meterRounding: Double = 10
        let meters = (km * 1_000 / meterRounding).rounded() * meterRounding
        if meters < 1_000 {
            return Measurement(value: max(meters, meterRounding), unit: UnitLength.meters)
                .formatted(.measurement(width: width, usage: .asProvided).locale(locale))
        }
        let fraction = km < 10 ? 0...1 : 0...0
        return Measurement(value: km, unit: UnitLength.kilometers)
            .formatted(
                .measurement(
                    width: width, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(fraction))
                )
                .locale(locale))
    }

    /// Kısa birimli, ondalıksız ölçü biçimi ("954 km", "170 kWh").
    public static func wholeUnits<UnitType: Dimension>(_ locale: Locale) -> Measurement<UnitType>.FormatStyle {
        .measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0)))
            .locale(locale)
    }
}
