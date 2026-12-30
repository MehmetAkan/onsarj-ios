import CoreLocation
import XCTest

/// Şarjdan sonra "Cihaz sorunsuz çalıştı mı?" (API 1.7.0, Adım 164): telefonda "Şarja başla" ve "Şarj bitti"den sonra
/// alt şeritte kart çıkar; "Sorun vardı" sorun türlerini gösterir, bir türe dokunmak yanıtı gönderir ve kartı kapatır.
/// Fixture'da `features.charge_feedback` açıktır. Her adımda ekran görüntüsü eklenir.
///
/// Yolculuk açılışta fixture'la hazırlanır (`-onsarjJourneyScenario atCharger`: Antalya → Gaziantep, ilk şarj
/// durağına varılmış). "Yarım kalan navigasyon"da "Devam et" seçilir; rota Mapbox'tan hesaplanır (simülatörün internet
/// bağlantısı gerekir).
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`).
final class ChargeFeedbackPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    /// İlk şarj durağı (fixture: ZES Alanya Kestel).
    private let charger = CLLocation(latitude: 36.5440, longitude: 31.9990)

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture", "-onsarjRouteEstimator",
            "fixture", "-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered", "-onsarjNavigation",
            "simulated", "-onsarjJourneyScenario", "atCharger",
        ]
    }

    @MainActor
    func testAskedAfterChargingAndReportsProblem() {
        XCUIDevice.shared.location = XCUILocation(location: charger)
        app.launch()
        let resume = app.alerts["Yarım kalan navigasyon"]
        XCTAssertTrue(resume.waitForExistence(timeout: 20), "Yarım kalan navigasyon sorulmalı")
        resume.buttons["Devam et"].tap()

        let primary = app.buttons["navigation.stop.primary"]
        XCTAssertTrue(primary.waitForExistence(timeout: 30), "Durak kartı çıkmalı")
        XCTAssertEqual(primary.label, "Şarja başla")
        primary.tap()
        let charging = NSPredicate { _, _ in primary.exists && primary.label == "Şarj bitti" }
        wait(for: [expectation(for: charging, evaluatedWith: nil)], timeout: 5)
        primary.tap()

        let card = app.otherElements["navigation.chargeFeedback"]
        XCTAssertTrue(card.waitForExistence(timeout: 5), "Şarj sonucu sorulmalı")
        XCTAssertTrue(app.staticTexts["Cihaz sorunsuz çalıştı mı?"].exists)
        attachScreenshot("1-soru")

        app.buttons["navigation.chargeFeedback.problem"].tap()
        let kind = app.buttons["navigation.chargeFeedback.kind.out_of_service"]
        XCTAssertTrue(kind.waitForExistence(timeout: 3), "Sorun türleri gösterilmeli")
        XCTAssertTrue(app.staticTexts["Ne sorun vardı?"].exists)
        attachScreenshot("2-sorun-turleri")

        kind.tap()
        XCTAssertTrue(card.waitForNonExistence(timeout: 3), "Yanıttan sonra kart kapanmalı")
        attachScreenshot("3-gonderildi")
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
