import DesignSystem
import Foundation
import Localization
import OnsarjDomain
import SwiftUI

/// Durak listesindeki metinler. Süre, mesafe ve yüzde `PlanFormat`'tan, saat verilen yerel ayar ve saat dilimiyle
/// (Türkçede 24 saat) gelir.
enum PlanTimelineText {
    static func localized(_ key: String, locale: Locale = .current) -> String {
        String(localized: String.LocalizationValue(key), bundle: .onsarj, locale: locale)
    }

    static func format(_ key: String, locale: Locale = .current, _ arguments: any CVarArg...) -> String {
        String(format: localized(key, locale: locale), locale: locale, arguments: arguments)
    }

    /// "1 sa 51 dk · 132 km"; bacak ertesi güne düşüyorsa sonuna "· Gün 2".
    static func leg(_ leg: PlanTimeline.Leg, locale: Locale = .current) -> String {
        let duration = PlanFormat.duration(minutes: leg.durationMinutes, locale: locale)
        let distance = PlanFormat.distance(km: leg.distanceKm, locale: locale)
        guard let day = leg.dayIndex, day > 0 else {
            return format("routePlanning.timeline.leg", locale: locale, duration, distance)
        }
        return format("routePlanning.timeline.legDay", locale: locale, duration, distance, day + 1)
    }

    /// "Gün 2"
    static func day(_ index: Int, locale: Locale = .current) -> String {
        format("routePlanning.timeline.day", locale: locale, index + 1)
    }

    /// "5 sa 53 dk (316 km) başlangıçtan" ya da "… Karaman konumundan".
    static func span(_ span: PlanTimeline.Span, locale: Locale = .current) -> String {
        let duration = PlanFormat.duration(minutes: span.minutes, locale: locale)
        let distance = PlanFormat.distance(km: span.distanceKm, locale: locale)
        switch span.reference {
        case .origin:
            return format("routePlanning.timeline.fromOrigin", locale: locale, duration, distance)
        case .waypoint(let point):
            return format("routePlanning.timeline.fromStop", locale: locale, duration, distance, name(of: point))
        }
    }

    /// Noktanın adı; konumsa "Benim konumum".
    static func name(of point: RoutePoint?, locale: Locale = .current) -> String {
        point?.displayName ?? localized("routePlanning.currentLocation", locale: locale)
    }

    /// Durak saati, plan ekranlarındaki tek saat biçimi: saat iki basamaklı ("00:30", "08:05 AM"). 12 veya 24 saat
    /// dilin kuralıdır; sistemin kısa biçimi Türkçede baştaki sıfırı atıyordu ("0:30").
    static func time(_ date: Date, locale: Locale, timeZone: TimeZone) -> String {
        date.formatted(
            Date.FormatStyle(locale: locale, timeZone: timeZone)
                .hour(.twoDigits(amPM: .abbreviated))
                .minute(.twoDigits))
    }

    /// "120 kW"
    static func power(_ kilowatts: Double, locale: Locale = .current) -> String {
        format(
            "routePlanning.timeline.power", locale: locale,
            kilowatts.formatted(.number.precision(.fractionLength(0...1)).locale(locale)))
    }

    /// "1/3" ya da canlı veri yoksa "3 soket".
    static func ratio(_ charging: RoutePlanCharging, locale: Locale = .current) -> String {
        guard let available = charging.availableCount else {
            return String(
                localized: "routePlanning.timeline.sockets \(charging.totalCount)", bundle: .onsarj, locale: locale)
        }
        return format("routePlanning.timeline.ratio", locale: locale, available, charging.totalCount)
    }

    static func ratioAccessibility(_ charging: RoutePlanCharging, locale: Locale = .current) -> String {
        guard let available = charging.availableCount else {
            return format("routePlanning.timeline.sockets.accessibility", locale: locale, charging.totalCount)
        }
        return format("routePlanning.timeline.ratio.accessibility", locale: locale, available, charging.totalCount)
    }

    /// "4,8"
    static func rating(_ rating: RatingSummary, locale: Locale = .current) -> String {
        rating.average.formatted(.number.precision(.fractionLength(1)).locale(locale))
    }

    /// Kartın VoiceOver metni: parçalar virgülle birleşir (VoiceOver her birinde kısa durur).
    static func joined(_ parts: [String?]) -> String {
        parts.compactMap { $0 }.joined(separator: ", ")
    }
}

extension ChargingSpeed {
    /// Şimşeklerin VoiceOver metni ("Hızlı şarj").
    var timelineKey: String {
        switch self {
        case .normal: "routePlanning.timeline.speed.normal"
        case .fast: "routePlanning.timeline.speed.fast"
        case .ultraFast: "routePlanning.timeline.speed.ultraFast"
        }
    }
}

extension StationAvailability {
    /// Haritadaki pinle ve istasyon detayındaki noktayla aynı renk.
    var timelineColor: Color {
        switch self {
        case .available: Theme.availabilityAvailable
        case .partial: Theme.availabilityPartial
        case .unavailable: Theme.availabilityUnavailable
        case .unknown: Theme.availabilityUnknown
        }
    }
}

extension Amenity {
    /// İstasyon detayındaki olanak simgesiyle aynı.
    var timelineIcon: AppIcon {
        switch self {
        case .food: .categoryRestaurant
        case .cafe: .categoryCafe
        case .restroom: .amenityRestroom
        case .wifi: .amenityWifi
        case .shopping: .categoryMarket
        case .parking: .amenityParking
        case .hotel: .categoryHotel
        case .playground: .amenityPlayground
        }
    }
}
