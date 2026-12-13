import DesignSystem
import OnsarjDomain
import SwiftUI

extension StationSummaryRow {
    /// Detay sayfasında başlığın altındaki özet: güç, ünitelerden sayılan müsaitlik ("2/4"; durum bilinmiyorsa gri
    /// "4 ünite") ve varsa olanaklar.
    init(detail: StationDetail, locale: Locale) {
        let available = detail.availableUnitCount
        let total = detail.unitCount
        self.init(
            power: Self.power(detail.maxPowerKw, locale: locale),
            availability: AvailabilityLabel(
                color: detail.availability.color,
                text: available == nil
                    ? StationDetailText.units(total) : StationDetailText.ratio(available: available, total: total),
                accessibilityText: StationDetailText.ratioAccessibility(available: available, total: total)),
            amenities: Self.amenities(detail.amenities))
    }

    /// Yakındaki istasyonlar listesindeki kartın özeti: güç, durum rengiyle ünite sayısı ("4 ünite") ve varsa
    /// olanaklar.
    init(item: StationListItem, locale: Locale) {
        self.init(
            power: Self.power(item.maxPowerKw, locale: locale),
            availability: AvailabilityLabel(
                color: item.availability.color, text: StationDetailText.units(item.unitCount),
                accessibilityText: StationDetailText.format(
                    "stationList.card.units.accessibility", item.unitCount,
                    StationDetailText.status(item.availability))),
            amenities: Self.amenities(item.amenities))
    }

    /// En yüksek güç; bilinmiyorsa çizilmez.
    private static func power(_ kilowatts: Double?, locale: Locale) -> ChargingPowerLabel? {
        kilowatts.map { power in
            let speed = ChargingSpeed(powerKw: power)
            return ChargingPowerLabel(
                boltCount: speed.boltCount, power: StationDetailText.power(power, locale: locale),
                speedLabel: StationDetailText.format(
                    "stationDetail.speed.accessibility", StationDetailText.localized(speed.nameKey)))
        }
    }

    /// En çok `StationDetailMetrics.summaryAmenityLimit` olanak; backend vermiyorsa hiç.
    private static func amenities(_ amenities: [Amenity]?) -> AmenityIcons {
        AmenityIcons((amenities ?? []).prefix(StationDetailMetrics.summaryAmenityLimit).map(\.icon))
    }
}
