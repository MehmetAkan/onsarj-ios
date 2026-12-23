import CoreLocation
import XCTest

/// İstasyon detayında favori düğmesi ve oylar sayfası (API-7a): istasyon yakındaki istasyonlar listesinden açılır;
/// favoriye eklenip çıkarılır; "Oyları göster" ile oylar sayfası detayın içinde açılır, oy verilir, oy silinir ve geri
/// ile detaya dönülür. Kayıtlı oturumla (`registered`) koşar; misafirin kayıt modalı ayrı akıştır (K-30). Her adımda
/// ekran görüntüsü eklenir.
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`);
/// test `-parallel-testing-enabled NO` ile koşulur.
final class StationRatingsPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let location = CLLocation(latitude: 37.0345, longitude: 30.6104)

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture", "-onsarjStationScenario",
            "dense", "-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered",
        ]
    }

    @MainActor
    func testFavoriteAndRating() {
        XCUIDevice.shared.location = XCUILocation(location: location)
        app.launch()
        let nearby = app.buttons["Yakındaki şarj istasyonları"]
        XCTAssertTrue(nearby.waitForExistence(timeout: 15))
        pause(3)
        nearby.tap()
        open("ZES 0745")
        XCTAssertTrue(app.staticTexts["ZES 0745"].waitForExistence(timeout: 10))

        // Favori: boş kalp → dolu kalp → boş kalp.
        let favorite = app.buttons["stationDetail.favorite"]
        XCTAssertTrue(favorite.waitForExistence(timeout: 10))
        XCTAssertEqual(favorite.label, "Favorilere ekle")
        favorite.tap()
        XCTAssertTrue(waitForLabel(favorite, "Favorilerden çıkar"))
        pause(1)
        attachScreenshot("1-favoride")
        favorite.tap()
        XCTAssertTrue(waitForLabel(favorite, "Favorilere ekle"))

        // Oylar sayfası detayın içinde açılır.
        let showReviews = app.buttons["Oyları göster"].firstMatch
        XCTAssertTrue(showReviews.waitForExistence(timeout: 5))
        // Alt çubuk ("Yol tarifi al") içeriğin üstünde sabit durur; düğme çubuğun üstüne çıkana kadar kaydırılır.
        let directions = app.buttons["Yol tarifi al"].firstMatch
        var swipes = 0
        while (!showReviews.isHittable || showReviews.frame.maxY > directions.frame.minY) && swipes < 6 {
            app.swipeUp()
            swipes += 1
        }
        showReviews.tap()
        XCTAssertTrue(app.staticTexts["Oylar"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Oyunuz"].waitForExistence(timeout: 10))
        pause(1)
        attachScreenshot("2-oylar")

        app.buttons["stationRatings.star.4"].tap()
        XCTAssertTrue(app.staticTexts["Oyunuz kaydedildi"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["stationRatings.remove"].waitForExistence(timeout: 5))
        pause(1)
        attachScreenshot("3-oy-verildi")

        app.buttons["stationRatings.remove"].tap()
        XCTAssertTrue(app.staticTexts["Oyunuz silindi"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["stationRatings.remove"].waitForNonExistence(timeout: 5))
        pause(1)
        attachScreenshot("4-oy-silindi")

        app.buttons["Geri"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Oylar"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["ZES 0745"].waitForExistence(timeout: 5))
        pause(1)
        attachScreenshot("5-detaya-donus")
    }

    /// Listedeki, adı verilen istasyonun kartına dokunur; kart görünmüyorsa listeyi kaydırır.
    @MainActor
    private func open(_ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", ", \(name),")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "\(name) listede yok")
        scrollUntilHittable(card)
        card.tap()
    }

    @MainActor
    private func scrollUntilHittable(_ element: XCUIElement) {
        var swipes = 0
        while !element.isHittable && swipes < 6 {
            app.swipeUp()
            swipes += 1
        }
    }

    @MainActor
    private func waitForLabel(_ element: XCUIElement, _ label: String) -> Bool {
        let predicate = NSPredicate(format: "label == %@", label)
        return XCTWaiter.wait(
            for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: 5) == .completed
    }

    /// Animasyon ve yükleme için bekler; beklenen bir öğe olmadığı için ters beklenti kullanılır.
    @MainActor
    private func pause(_ seconds: TimeInterval) {
        let idle = expectation(description: "bekle")
        idle.isInverted = true
        wait(for: [idle], timeout: seconds)
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
