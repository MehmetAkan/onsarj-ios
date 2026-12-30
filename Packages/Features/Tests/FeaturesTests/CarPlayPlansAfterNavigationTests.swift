import Testing

@testable import CarPlayFeature

/// Navigasyon bitince araçta Planlar listesi: varışta ve sürücünün "Bitir"inde (araçta ya da telefonda) bir kez açılır;
/// diğer kapanışlarda açılmaz.
@Suite("CarPlay: navigasyon sonrası Planlar listesi")
struct CarPlayPlansAfterNavigationTests {
    @Test("Hedefe varınca açılır")
    func opensOnArrival() {
        var rule = CarPlayPlansAfterNavigation()
        let opens = rule.navigationDidEnd(in: .arrived)
        #expect(opens)
    }

    @Test("Sürücü 'Bitir'i onaylayınca (araçta ya da telefonda) bir kez açılır")
    func opensOnceAfterDriverEnd() {
        var rule = CarPlayPlansAfterNavigation()
        rule.driverEnded()
        let first = rule.navigationDidEnd(in: .idle)
        let second = rule.navigationDidEnd(in: .idle)
        #expect(first)
        #expect(!second)
    }

    @Test("Rotası alınamayan ya da yeni rota için kapanan yolculukta açılmaz")
    func staysClosedWithoutDriverEnd() {
        var rule = CarPlayPlansAfterNavigation()
        let idle = rule.navigationDidEnd(in: .idle)
        let loading = rule.navigationDidEnd(in: .loading)
        #expect(!idle)
        #expect(!loading)
    }

    @Test("Araç kendi navigasyonunu başlatınca bekleyen 'Bitir' sayılmaz")
    func carCancellationClearsPendingEnd() {
        var rule = CarPlayPlansAfterNavigation()
        rule.driverEnded()
        rule.carCancelledNavigation()
        let opens = rule.navigationDidEnd(in: .idle)
        #expect(!opens)
    }

    @Test("Varıştan sonra onaylanan 'Bitir' sonraki yolculuğa taşınmaz")
    func endAfterArrivalDoesNotLeakIntoNextTrip() {
        var rule = CarPlayPlansAfterNavigation()
        let arrived = rule.navigationDidEnd(in: .arrived)
        rule.driverEnded()
        rule.navigationStarted()
        let nextFailed = rule.navigationDidEnd(in: .idle)
        #expect(arrived)
        #expect(!nextFailed)
    }
}
