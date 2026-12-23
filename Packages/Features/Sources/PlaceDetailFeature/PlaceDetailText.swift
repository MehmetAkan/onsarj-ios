import Foundation
import Localization
import OnsarjDomain

/// Yer kartındaki metinler ve biçimler.
enum PlaceDetailText {
    static func localized(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), bundle: .onsarj)
    }

    static func format(_ key: String, _ arguments: any CVarArg...) -> String {
        String(format: localized(key), locale: .current, arguments: arguments)
    }

    /// "4,9"
    static func rating(_ value: Double, locale: Locale) -> String {
        value.formatted(.number.precision(.fractionLength(1)).locale(locale))
    }

    /// "Şu an açık", "Şu an kapalı", "24 saat açık"; sunucu bilmiyorsa `nil`.
    static func status(_ hours: PlaceHours) -> String? {
        if hours.isAlwaysOpen { return localized("placeDetail.hours.alwaysOpen") }
        guard let isOpen = hours.isOpenNow else { return nil }
        return localized(isOpen ? "placeDetail.hours.openNow" : "placeDetail.hours.closedNow")
    }

    /// Günün adı, yerel ayarın dilinde: "Pazartesi".
    static func dayName(_ day: Weekday, locale: Locale) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        let order: [Weekday] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
        let index = order.firstIndex(of: day) ?? 0
        return calendar.standaloneWeekdaySymbols[index]
    }

    /// "09:00–17:00, 19:00–23:00" ya da "Kapalı".
    static func intervals(_ spans: [OpeningSpan], locale: Locale) -> String {
        guard !spans.isEmpty else { return localized("placeDetail.hours.closed") }
        return spans.map { "\(time($0.opens, locale: locale))–\(time($0.closes, locale: locale))" }
            .joined(separator: ", ")
    }

    /// Saat, yerel ayarın biçiminde ("09:00", "9:00 AM"). Saat dilimi uygulanmaz: değer yerin kendi saatidir.
    static func time(_ time: TimeOfDay, locale: Locale) -> String {
        var calendar = Calendar(identifier: .gregorian)
        let utc = TimeZone(identifier: "UTC") ?? .gmt
        calendar.timeZone = utc
        let components = DateComponents(year: 2026, month: 1, day: 5, hour: time.hour % 24, minute: time.minute)
        guard let date = calendar.date(from: components) else { return "" }
        var style = Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, calendar: calendar)
        style.timeZone = utc
        return date.formatted(style)
    }

    /// Web sitesinin kullanıcıya gösterilen hali: "anitkabir.tsk.tr".
    static func host(of url: URL) -> String {
        let host = url.host() ?? url.absoluteString
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }
}
