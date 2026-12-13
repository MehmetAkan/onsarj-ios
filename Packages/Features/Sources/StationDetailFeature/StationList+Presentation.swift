import DesignSystem
import Foundation
import OnsarjDomain
import SwiftUI

/// Yakındaki istasyonlar listesindeki metinler ve biçimler.
enum StationListText {
    /// Metrenin yuvarlandığı basamak (850 m).
    static let meterRounding: Double = 10
    /// Bu uzaklığın altında kilometre bir ondalıkla, üstünde tam sayıyla yazılır.
    static let wholeKilometerThreshold: Double = 10

    /// "850 m", "1,2 km", "14 km"; `width: .wide` VoiceOver için ("1 kilometre"). Birim yerel ayarla değişmez.
    static func distance(
        _ kilometers: Double, width: Measurement<UnitLength>.FormatStyle.UnitWidth, locale: Locale
    )
        -> String
    {
        let meters = (kilometers * 1_000 / meterRounding).rounded() * meterRounding
        if meters < 1_000 {
            return Measurement(value: max(meters, meterRounding), unit: UnitLength.meters)
                .formatted(.measurement(width: width, usage: .asProvided).locale(locale))
        }
        let fraction = kilometers < wholeKilometerThreshold ? 0...1 : 0...0
        return Measurement(value: kilometers, unit: UnitLength.kilometers)
            .formatted(
                .measurement(
                    width: width, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(fraction))
                )
                .locale(locale))
    }

    /// Kartın VoiceOver etiketi: "Trugo, Kepez Moda Düğün Salonu, 1 kilometre, çok hızlı 160 kilovat, 4 ünite,
    /// müsait". Ağ, uzaklık ve güç bilinmiyorsa atlanır.
    static func cardAccessibility(_ item: StationListItem, locale: Locale) -> String {
        let speedPower = item.maxPowerKw.map { kilowatts in
            let power = Measurement(value: kilowatts, unit: UnitPower.kilowatts)
                .formatted(.measurement(width: .wide, usage: .asProvided).locale(locale))
            return StationDetailText.format(
                "stationList.card.speedPower.accessibility",
                StationDetailText.localized(ChargingSpeed(powerKw: kilowatts).nameKey).lowercased(with: locale), power)
        }
        let units = StationDetailText.format(
            "stationList.card.units.accessibility", item.unitCount, StationDetailText.status(item.availability))
        let distance = item.distanceMeters.map { distance($0 / 1_000, width: .wide, locale: locale) }
        return [item.station.network?.name, item.station.name, distance, speedPower, units]
            .compactMap { $0 }
            .joined(separator: StationDetailText.localized("stationList.card.separator"))
    }

    /// Çipin başlığı: varsayılanda adı ("Sırala"), değilse adı ve değeri ("Sırala: Güç").
    static func chipTitle(nameKey: String, selectedKey: String, value: String?) -> String {
        guard let value else { return StationDetailText.localized(nameKey) }
        return StationDetailText.format(selectedKey, value)
    }

    static func speedOption(_ speed: ChargingSpeed?) -> String {
        switch speed {
        case nil: StationDetailText.localized("common.all")
        case .normal?: StationDetailText.localized("stationDetail.speed.normal")
        case .fast?: StationDetailText.localized("stationList.speed.fastAndAbove")
        case .ultraFast?: StationDetailText.localized("stationList.speed.ultraFastOnly")
        }
    }

    static func unitOption(_ units: Int?) -> String {
        guard let units else { return StationDetailText.localized("common.all") }
        return StationDetailText.format("stationList.units.minimum", units)
    }
}

extension StationSort {
    var nameKey: String { "stationList.sort.\(rawValue)" }
}
