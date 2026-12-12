import DesignSystem
import OnsarjDomain
import SwiftUI

extension StationSummaryRow {
    /// Detay sayfasında başlığın altındaki özet.
    init(detail: StationDetail, locale: Locale) {
        self.init(
            maxPowerKw: detail.maxPowerKw, availableCount: detail.availableCount, totalCount: detail.totalCount,
            amenities: detail.amenities, locale: locale)
    }

    /// Yakındaki istasyonlar listesindeki kartın özeti.
    init(item: StationListItem, locale: Locale) {
        self.init(
            maxPowerKw: item.maxPowerKw, availableCount: item.availableCount, totalCount: item.totalCount,
            amenities: item.amenities, locale: locale)
    }

    /// En yüksek güç (varsa), müsaitlik ve en çok `StationDetailMetrics.summaryAmenityLimit` olanak.
    private init(maxPowerKw: Double?, availableCount: Int?, totalCount: Int, amenities: [Amenity], locale: Locale) {
        let availability = StationAvailability(available: availableCount, total: totalCount)
        self.init(
            power: maxPowerKw.map { power in
                let speed = ChargingSpeed(powerKw: power)
                return ChargingPowerLabel(
                    boltCount: speed.boltCount, power: StationDetailText.power(power, locale: locale),
                    speedLabel: StationDetailText.format(
                        "stationDetail.speed.accessibility", StationDetailText.localized(speed.nameKey)))
            },
            availability: AvailabilityLabel(
                color: availability.color,
                text: StationDetailText.ratio(available: availableCount, total: totalCount),
                accessibilityText: StationDetailText.ratioAccessibility(available: availableCount, total: totalCount)),
            amenities: AmenityIcons(amenities.prefix(StationDetailMetrics.summaryAmenityLimit).map(\.icon)))
    }
}
