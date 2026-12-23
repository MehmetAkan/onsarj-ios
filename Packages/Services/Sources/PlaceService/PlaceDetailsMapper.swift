import Foundation
import OnsarjDomain

/// `PlaceDetailsDTO` → `PlaceDetails`. Adı olmayan yanıt geçersizdir. Geçersiz adres (http/https olmayan web sitesi,
/// fotoğraf adresi) ve çözümlenemeyen saat aralığı atlanır; haftalık listede bilinmeyen gün varsa liste kullanılmaz
/// ve ham metin gösterilir.
enum PlaceDetailsMapper {
    static func details(from dto: PlaceDetailsDTO) -> PlaceDetails? {
        guard let name = nonEmpty(dto.name) else { return nil }
        return PlaceDetails(
            name: name, address: nonEmpty(dto.address), phone: nonEmpty(dto.phone), website: webURL(dto.website),
            hours: dto.openingHours.flatMap(hours(from:)),
            rating: dto.rating?.average.flatMap { (0...5).contains($0) ? $0 : nil },
            photos: (dto.photos ?? []).compactMap(photo(from:)),
            attributions: (dto.attributions ?? []).compactMap(attribution(from:)))
    }

    static func hours(from dto: OpeningHoursDTO) -> PlaceHours? {
        guard let text = nonEmpty(dto.text) else { return nil }
        return PlaceHours(
            isAlwaysOpen: dto.is247 ?? false, isOpenNow: dto.openNow, weekly: dto.weekly.flatMap(week(from:)),
            text: text, attribution: nonEmpty(dto.attribution))
    }

    /// Sözleşmedeki gün kısaltmaları (`mo`…`su`).
    static let days: [String: Weekday] = [
        "mo": .monday, "tu": .tuesday, "we": .wednesday, "th": .thursday, "fr": .friday, "sa": .saturday,
        "su": .sunday,
    ]

    private static func week(from days: [OpeningHoursDTO.DayDTO]) -> [PlaceDayHours]? {
        var result: [PlaceDayHours] = []
        for item in days {
            guard let day = item.day.flatMap({ Self.days[$0] }) else { return nil }
            result.append(PlaceDayHours(day: day, intervals: (item.intervals ?? []).compactMap(span(from:))))
        }
        return result.isEmpty ? nil : result
    }

    private static func span(from dto: OpeningHoursDTO.IntervalDTO) -> OpeningSpan? {
        guard let opens = dto.open.flatMap(time(from:)), let closes = dto.close.flatMap(time(from:)) else {
            return nil
        }
        return OpeningSpan(opens: opens, closes: closes)
    }

    /// "08:00" → 8.00; "24:00" geçerlidir.
    static func time(from text: String) -> TimeOfDay? {
        let parts = text.split(separator: ":")
        guard parts.count == 2, let hour = Int(parts[0]), let minute = Int(parts[1]) else { return nil }
        return TimeOfDay(hour: hour, minute: minute)
    }

    private static func photo(from dto: PlacePhotoDTO) -> PlacePhoto? {
        guard let url = webURL(dto.url, httpsOnly: true), let attribution = nonEmpty(dto.attribution) else {
            return nil
        }
        return PlacePhoto(url: url, attribution: attribution)
    }

    private static func attribution(from dto: PlaceAttributionDTO) -> PlaceAttribution? {
        guard let text = nonEmpty(dto.text) else { return nil }
        return PlaceAttribution(text: text, url: webURL(dto.url))
    }

    static func webURL(_ text: String?, httpsOnly: Bool = false) -> URL? {
        guard let text = nonEmpty(text), let url = URL(string: text), let scheme = url.scheme?.lowercased(),
            httpsOnly ? scheme == "https" : ["http", "https"].contains(scheme), url.host() != nil
        else { return nil }
        return url
    }

    private static func nonEmpty(_ text: String?) -> String? {
        guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        return text
    }
}
