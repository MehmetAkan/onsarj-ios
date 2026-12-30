import Foundation
import OnsarjDomain
import Testing

@testable import StationDetailFeature

/// İstasyon detayında son şarj ve son bildirim zamanları: saat başına yuvarlı, dakika yazılmaz.
@Suite("İstasyon detayı: yuvarlı zaman ve son şarj satırları")
struct StationActivityTextTests {
    private let locale = Locale(identifier: "tr_TR")
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul") ?? .gmt
        return calendar
    }

    private func date(_ day: Int, _ hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: 0)) ?? .distantPast
    }

    @Test("Son bir saat, bugün, dün ve daha eskisi ayrı metinlerdir; hiçbiri dakika içermez")
    func coarse() {
        let now = date(30, 14).addingTimeInterval(40 * 60)
        let lastHour = StationDetailText.coarse(date(30, 14), now: now, locale: locale, calendar: calendar)
        let today = StationDetailText.coarse(date(30, 9), now: now, locale: locale, calendar: calendar)
        let yesterday = StationDetailText.coarse(date(29, 22), now: now, locale: locale, calendar: calendar)
        let older = StationDetailText.coarse(date(12, 10), now: now, locale: locale, calendar: calendar)
        #expect(Set([lastHour, today, yesterday, older]).count == 4)
        #expect(older.contains("12"))
        #expect(!today.contains("40"))
    }

    private func detail(charged: Date?, successful: Date?) -> StationDetail {
        StationDetail(
            station: Station(
                id: Station.ID("st"), name: "Örnek", network: nil,
                coordinate: GeoCoordinate(latitude: 36.9, longitude: 30.7), availability: .unknown),
            address: nil, city: nil, access: .unknown, operatorName: nil, greenEnergy: nil, maxPowerKw: nil, units: [],
            rating: nil, myRating: nil, isFavorite: false, attribution: nil, lastVerifiedAt: nil,
            lastSuccessfulChargeAt: successful, lastChargedAt: charged)
    }

    @Test("'Son şarj' yalnızca başarılı şarjdan yeniyse ya da başarılı şarj bilinmiyorsa gösterilir")
    func shownLastCharged() {
        #expect(StationInfoCard.shownLastCharged(detail(charged: date(30, 9), successful: nil)) == date(30, 9))
        #expect(StationInfoCard.shownLastCharged(detail(charged: date(30, 9), successful: date(29, 9))) == date(30, 9))
        #expect(StationInfoCard.shownLastCharged(detail(charged: date(30, 9), successful: date(30, 9))) == nil)
        #expect(StationInfoCard.shownLastCharged(detail(charged: nil, successful: date(30, 9))) == nil)
        #expect(StationInfoCard.hasContent(detail(charged: date(30, 9), successful: nil)))
    }
}
