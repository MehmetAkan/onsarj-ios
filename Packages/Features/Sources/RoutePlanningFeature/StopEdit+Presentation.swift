import DesignSystem
import Foundation
import Localization
import OnsarjDomain
import SwiftUI

/// "Durağı düzenle" sayfasının ve plan şeridinin metinleri. Süre, yüzde ve güç plan ekranlarıyla aynı biçimdedir
/// (`PlanFormat`, `PlanTimelineText`).
enum StopEditText {
    /// Süzgeç düğmesinin metni.
    static func title(of filter: StopEditModel.Filter) -> LocalizedStringKey {
        switch filter {
        case .food: "routePlanning.editStop.filter.food"
        case .cafe: "routePlanning.editStop.filter.cafe"
        case .restroom: "routePlanning.editStop.filter.restroom"
        case .fast: "routePlanning.editStop.filter.fast"
        case .sameSide: "routePlanning.editStop.filter.sameSide"
        }
    }

    /// UI testlerinin süzgeç kimliği.
    static func identifier(of filter: StopEditModel.Filter) -> String {
        let name =
            switch filter {
            case .food: "food"
            case .cafe: "cafe"
            case .restroom: "restroom"
            case .fast: "fast"
            case .sameSide: "sameSide"
            }
        return "routePlanning.editStop.filter.\(name)"
    }

    /// "2 dk sapma"
    static func detour(_ minutes: Int, locale: Locale) -> String {
        PlanTimelineText.format(
            "routePlanning.editStop.detour", locale: locale, PlanFormat.duration(minutes: minutes, locale: locale))
    }

    /// "Yol yönünde" / "Karşı yönde · U dönüşü"; yön bilinmiyorsa `nil`.
    static func side(_ side: StopAlternative.RoadSide, locale: Locale) -> String? {
        switch side {
        case .sameSide: PlanTimelineText.localized("routePlanning.editStop.side.same", locale: locale)
        case .oppositeSide: PlanTimelineText.localized("routePlanning.editStop.side.opposite", locale: locale)
        case .unknown: nil
        }
    }

    /// VoiceOver için yolculuğa etkisi: "yolculuğa 4 dk. ekler", "yolculuğu 6 dk. kısaltır", "yolculuk süresi
    /// değişmez".
    static func tripEffect(_ minutes: Int, locale: Locale) -> String {
        let duration = PlanFormat.duration(minutes: abs(minutes), locale: locale)
        if minutes > 0 { return PlanTimelineText.format("routePlanning.editStop.delta.adds", locale: locale, duration) }
        if minutes < 0 {
            return PlanTimelineText.format("routePlanning.editStop.delta.saves", locale: locale, duration)
        }
        return PlanTimelineText.localized("routePlanning.editStop.delta.none", locale: locale)
    }

    /// "Daha erken" / "Daha geç"; aynı yerdeyse `nil`.
    static func position(_ hint: StopAlternative.PositionHint, locale: Locale) -> String? {
        switch hint {
        case .earlier: PlanTimelineText.localized("routePlanning.editStop.position.earlier", locale: locale)
        case .later: PlanTimelineText.localized("routePlanning.editStop.position.later", locale: locale)
        case .same: nil
        }
    }

    /// "1/3" ya da canlı veri yoksa "–/3".
    static func ratio(available: Int?, total: Int, locale: Locale) -> String {
        guard let available else {
            return PlanTimelineText.format("routePlanning.editStop.availability.unknownRatio", locale: locale, total)
        }
        return PlanTimelineText.format("routePlanning.editStop.availability.ratio", locale: locale, available, total)
    }

    /// "3 soketin 1 tanesi müsait"
    static func ratioAccessibility(available: Int?, total: Int, locale: Locale) -> String {
        guard let available else {
            return PlanTimelineText.format(
                "routePlanning.editStop.availability.unknownAccessibility", locale: locale, total)
        }
        return PlanTimelineText.format(
            "routePlanning.editStop.availability.accessibility", locale: locale, available, total)
    }

    /// Şeridin metni: "ZES yerine Trugo · +4 dk · varış %19 → %22", "Kaçınıldı: ZES Manavgat · +6 dk" ya da plan
    /// alınamadıysa açıklama.
    static func banner(_ change: PlanChange, locale: Locale) -> String {
        let delta = PlanFormat.delta(minutes: change.deltaMinutes, locale: locale)
        let percent = { (value: Int?) in value.map { PlanFormat.percent($0, locale: locale) } ?? "–" }
        switch change.kind {
        case .replaced(let from, let to, let before, let after):
            return PlanTimelineText.format(
                "routePlanning.editStop.banner.replaced", locale: locale, name(of: from, comparedTo: to),
                name(of: to, comparedTo: from), delta, percent(before), percent(after))
        case .avoided(let station):
            return PlanTimelineText.format("routePlanning.editStop.banner.avoided", locale: locale, station.name, delta)
        case .failed:
            return PlanTimelineText.localized("routePlanning.editStop.banner.failed", locale: locale)
        }
    }

    /// Şeritte istasyonun kısa adı: ağlar farklıysa ağın adı ("ZES yerine Trugo"); aynıysa ya da ağ bilinmiyorsa
    /// istasyonun adı.
    private static func name(of station: Station, comparedTo other: Station) -> String {
        guard let network = station.network, network.id != other.network?.id else { return station.name }
        return network.name
    }
}

/// "Durağı düzenle" kartlarının ortak parçaları: üstteki küçük etiket ("Mevcut durak", "Alternatif 2") ve ortak
/// istasyon özet satırı.
enum StopEditCardParts {
    static func label(_ text: String) -> some View {
        Text(verbatim: text)
            .font(Typography.caption.weight(.semibold))
            .foregroundStyle(Theme.textSecondary)
    }

    /// Güç, müsaitlik ("1/3") ve en çok `StopAlternativeCard.amenityLimit` olanak simgesi.
    static func summary(
        powerKw: Double, available: Int?, total: Int, amenities: [Amenity], locale: Locale
    ) -> some View {
        let availability = StationAvailability(available: available, total: total)
        let speed = ChargingSpeed(powerKw: powerKw)
        return StationSummaryRow(
            power: ChargingPowerLabel(
                boltCount: speed.boltCount, power: PlanTimelineText.power(powerKw, locale: locale),
                speedLabel: PlanTimelineText.localized(speed.timelineKey, locale: locale)),
            availability: AvailabilityLabel(
                color: availability.editStopColor,
                text: StopEditText.ratio(available: available, total: total, locale: locale),
                accessibilityText: StopEditText.ratioAccessibility(available: available, total: total, locale: locale)),
            amenities: AmenityIcons(amenities.prefix(StopAlternativeCard.amenityLimit).map(\.timelineIcon)))
    }
}

extension View {
    /// Kart şeridindeki kartın zemini: kart rengi, yuvarlatılmış köşe, iç boşluk; içerik üste ve sola yaslı.
    func stopEditCard() -> some View {
        padding(Spacing.md)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.backgroundCard, in: RoundedRectangle(cornerRadius: Radius.card))
    }
}

extension StationAvailability {
    /// Müsaitlik noktasının rengi; istasyon detayıyla aynı kural.
    var editStopColor: Color {
        switch self {
        case .available: Theme.availabilityAvailable
        case .partial: Theme.availabilityPartial
        case .unavailable: Theme.availabilityUnavailable
        case .unknown: Theme.availabilityUnknown
        }
    }
}
