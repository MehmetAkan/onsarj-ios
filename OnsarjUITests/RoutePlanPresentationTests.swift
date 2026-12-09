import CoreLocation
import XCTest

/// Plan sonucu (R2): Hedefler'de "Plan" plan sonucunu aynı modalın yığınına iter. Özet kartında toplam süre ve
/// "Önerilen" rozeti görünür; kart sola kaydırılınca ikinci alternatif seçilir (haritada koyu maviye geçer). Geri
/// oku Hedefler'e döner ve taslak kalır. Ayrıca yükleniyor hali (`slow` senaryosu) ve "ulaşılamıyor" hali
/// (`unreachable` senaryosu). Her adımda ekran görüntüsü eklenir.
///
/// Konum Antalya, Muratpaşa'dadır; plan fixture'dan gelir (Antalya → Karaman → Gaziantep). Alternatif sayısı ana
/// sayfadaki araç kartının yüzdesine göre iki veya üçtür.
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`);
/// test `-parallel-testing-enabled NO` ile koşulur.
final class RoutePlanPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let placeholder = "Nereye gitmek istiyorsun?"

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        // Tahmini rota fixture'tan: test internete bağlı kalmaz.
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjRouteEstimator", "fixture",
        ]
    }

    @MainActor
    func testPlanAlternativesAndBack() {
        launch()
        openDestinations(withStop: true)

        app.buttons["Plan"].tap()
        XCTAssertTrue(app.staticTexts["Önerilen"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Sürüş"].exists)
        XCTAssertTrue(cards.firstMatch.exists)
        pause(3)
        attachScreenshot("1-plan-sonucu")

        cards.firstMatch.swipeLeft()
        // İkinci alternatifin rozeti: başlangıç yüzdesine göre "En hızlı" veya "En az durak".
        let secondLabel = app.staticTexts.matching(NSPredicate(format: "label IN {'En hızlı', 'En az durak'}"))
        XCTAssertTrue(secondLabel.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(secondLabel.firstMatch.isHittable)
        pause(3)
        attachScreenshot("2-ikinci-alternatif")

        app.buttons["Geri"].tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Durak: Karaman"].exists, "Taslak korunmalı")
        XCTAssertTrue(app.buttons["Hedef: Gaziantep"].exists)
        pause(2)
        attachScreenshot("3-hedeflere-donus")
    }

    @MainActor
    func testLoadingState() {
        app.launchArguments += ["-onsarjRouteScenario", "slow"]
        launch()
        openDestinations(withStop: false)

        app.buttons["Plan"].tap()
        XCTAssertTrue(app.staticTexts["Rota planlanıyor…"].waitForExistence(timeout: 5))
        pause(1)
        attachScreenshot("1-yukleniyor")
        XCTAssertTrue(app.staticTexts["Önerilen"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testUnreachable() {
        app.launchArguments += ["-onsarjRouteScenario", "unreachable"]
        launch()
        openDestinations(withStop: false)

        app.buttons["Plan"].tap()
        XCTAssertTrue(app.staticTexts["Bu hedefe mevcut şarj durumuyla ulaşılamıyor"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Sürüş"].exists)
        pause(2)
        attachScreenshot("1-ulasilamiyor")

        app.buttons.matching(identifier: "Plan seçenekleri").element(boundBy: 0).tap()
        XCTAssertTrue(app.staticTexts["Şarj duraklamaları"].waitForExistence(timeout: 5))
        pause(1)
        attachScreenshot("2-plan-secenekleri")
    }

    private var cards: XCUIElementQuery {
        app.otherElements.matching(identifier: "routePlanning.planCard")
    }

    @MainActor
    private func launch() {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        pause(2)
    }

    /// Arama → Gaziantep; istenirse "Durak ekle" → Karaman.
    @MainActor
    private func openDestinations(withStop: Bool) {
        app.buttons[placeholder].tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5))
        app.typeText("Gaziantep")
        let gaziantep = app.buttons["Gaziantep Şehir Merkezi"]
        XCTAssertTrue(gaziantep.waitForExistence(timeout: 5))
        gaziantep.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        guard withStop else { return }
        app.buttons["Durak ekle"].tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5))
        app.typeText("Karaman")
        let karaman = app.buttons["Karaman, Türkiye"]
        XCTAssertTrue(karaman.waitForExistence(timeout: 5))
        karaman.tap()
        XCTAssertTrue(app.buttons["Durak: Karaman"].waitForExistence(timeout: 10))
        pause(1)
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
