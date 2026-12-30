import DesignSystem
import Foundation
import Localization
import OnsarjDomain
import SwiftUI

/// İstasyon detayındaki metinler ve biçimler. Sayılar, saatler ve fiyatlar verilen yerel ayarla biçimlenir.
enum StationDetailText {
    static func localized(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), bundle: .onsarj)
    }

    static func format(_ key: String, _ arguments: any CVarArg...) -> String {
        String(format: localized(key), locale: .current, arguments: arguments)
    }

    /// "160 kW"
    static func power(_ kilowatts: Double, locale: Locale) -> String {
        format("stationDetail.power", kilowatts.formatted(.number.precision(.fractionLength(0...1)).locale(locale)))
    }

    /// "Çok hızlı (160 kW)"; güç bilinmiyorsa `nil` (satırda yalnızca konnektör türü kalır).
    static func speedAndPower(_ group: ConnectorGroup, locale: Locale) -> String? {
        guard let kilowatts = group.maxPowerKw, let speed = group.speed else { return nil }
        return format("stationDetail.connector.speedPower", localized(speed.nameKey), power(kilowatts, locale: locale))
    }

    /// "2/4" ya da ünitelerin durumu bilinmiyorsa yalnızca toplam: "4".
    static func ratio(available: Int?, total: Int) -> String {
        guard let available else { return format("stationDetail.availability.total", total) }
        return format("stationDetail.availability.ratio", available, total)
    }

    /// "4 ünitenin 2 tanesi müsait" ya da "4 ünite, müsaitlik bilgisi yok"
    static func ratioAccessibility(available: Int?, total: Int) -> String {
        guard let available else { return format("stationDetail.availability.unknownAccessibility", total) }
        return format("stationDetail.availability.accessibility", available, total)
    }

    /// "4 ünite"
    static func units(_ count: Int) -> String {
        format("stationDetail.units", count)
    }

    /// Durumun VoiceOver metni: "müsait", "müsait değil", "durum bilinmiyor".
    static func status(_ availability: StationAvailability) -> String {
        switch availability {
        case .available, .partial: localized("stationDetail.status.available")
        case .unavailable: localized("stationDetail.status.unavailable")
        case .unknown: localized("stationDetail.status.unknown")
        }
    }

    /// "₺14,98/kWh"
    static func price(_ amount: Decimal, currencyCode: String, perKey key: String, locale: Locale) -> String {
        format(key, amount.formatted(.currency(code: currencyCode).locale(locale)))
    }

    /// "24 saat açık", "Açık · Kapanış 22:00", "Kapalı · Açılış 08:00" ya da başka bir günse "Kapalı · Açılış
    /// Pzt 08:00". Saat istasyonun saat diliminde gösterilir.
    static func openingStatus(_ status: OpeningStatus, in hours: OpeningHours, now: Date, locale: Locale) -> String {
        switch status {
        case .alwaysOpen:
            return localized("stationDetail.hours.alwaysOpen")
        case .open(let closesAt):
            return format("stationDetail.hours.open", time(closesAt, hours: hours, now: now, locale: locale))
        case .closed(let opensAt?):
            return format("stationDetail.hours.closedOpens", time(opensAt, hours: hours, now: now, locale: locale))
        case .closed(nil):
            return localized("stationDetail.hours.closed")
        }
    }

    private static func time(_ date: Date, hours: OpeningHours, now: Date, locale: Locale) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = hours.timeZone
        var style = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, calendar: calendar)
        style.timeZone = hours.timeZone
        if calendar.isDate(date, inSameDayAs: now) || date.timeIntervalSince(now) < 12 * 3_600 {
            return date.formatted(style)
        }
        return date.formatted(style.weekday(.abbreviated))
    }

    /// Saat başına yuvarlanmış zaman (`last_charged_at`, `last_successful_charge_at`, son bildirim); dakika söylenmez:
    /// olay son bir saat içindeyse "son 1 saatte", bugünse "bugün", dünse "dün", daha eskiyse "12 Ara". Backend saati
    /// aşağı yuvarlar; olay `date` ile bir saat sonrası arasındadır.
    static func coarse(_ date: Date, now: Date, locale: Locale, calendar: Calendar = .current) -> String {
        if now.timeIntervalSince(date) < 3_600 { return localized("stationDetail.time.lastHour") }
        if calendar.isDate(date, inSameDayAs: now) { return localized("stationDetail.time.today") }
        if calendar.isDateInYesterday(date, relativeTo: now) { return localized("stationDetail.time.yesterday") }
        return date.formatted(.dateTime.day().month(.abbreviated).locale(locale))
    }

    /// Sorun türünün adı ("Cihaz çalışmıyor"); anahtar türün ham değerinden gelir (`stationReport.kind.<tür>`).
    static func reportKind(_ kind: StationReportKind) -> String {
        localized("stationReport.kind.\(kind.rawValue)")
    }
}

extension Calendar {
    /// `date`, `now`'dan bir önceki takvim gününde mi.
    fileprivate func isDateInYesterday(_ date: Date, relativeTo now: Date) -> Bool {
        guard let yesterday = self.date(byAdding: .day, value: -1, to: now) else { return false }
        return isDate(date, inSameDayAs: yesterday)
    }
}

extension ChargingSpeed {
    var nameKey: String {
        switch self {
        case .normal: "stationDetail.speed.normal"
        case .fast: "stationDetail.speed.fast"
        case .ultraFast: "stationDetail.speed.ultraFast"
        }
    }
}

extension StationAvailability {
    /// Haritadaki pinle aynı renk.
    var color: Color {
        switch self {
        case .available: Theme.availabilityAvailable
        case .partial: Theme.availabilityPartial
        case .unavailable: Theme.availabilityUnavailable
        case .unknown: Theme.availabilityUnknown
        }
    }
}

extension ConnectorType {
    /// Kısa ad ("CCS2", "Type 2"); çevrilmez.
    var nameKey: String { "common.connector.\(rawValue)" }

    var icon: AppIcon {
        switch self {
        case .type1: .connectorType1
        case .type2: .connectorType2
        case .ccs1: .connectorCCS1
        case .ccs2: .connectorCCS2
        case .chademo: .connectorCHAdeMO
        case .nacs: .connectorNACS
        }
    }
}

extension Amenity {
    var nameKey: String { "stationDetail.amenity.\(rawValue)" }

    var icon: AppIcon {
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

extension PaymentMethod {
    var nameKey: String { "stationDetail.payment.\(rawValue)" }

    var icon: AppIcon {
        switch self {
        case .contactless: .paymentContactless
        case .card: .paymentCard
        case .app: .paymentApp
        case .rfid: .paymentRFID
        }
    }
}
