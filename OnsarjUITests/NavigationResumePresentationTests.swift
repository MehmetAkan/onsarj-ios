import CoreLocation
import XCTest

/// Yarım kalan navigasyon (API-8, Adım 98): açılışta bitmemiş yolculuk varsa "Yarım kalan navigasyon" sorulur.
/// "Devam et" navigasyonu açar; "Bitir" yolculuğu iptal eder ve ana haritada kalınır; sistemin eklediği "Vazgeç"
/// soruyu bir sonraki açılışa erteler. Her adımda ekran görüntüsü
/// eklenir.
///
/// Yolculuk açılışta fixture'la hazırlanır (`-onsarjJourneyScenario unfinished`: Antalya → Gaziantep, başlamış).
/// "Devam et"te rota Mapbox'tan hesaplanır (simülatörün internet bağlantısı gerekir); alınamazsa hata kartı çıkar.
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`).
final class NavigationResumePresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let placeholder = "Nereye gitmek istiyorsun?"
    private let title = "Yarım kalan navigasyon"

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture", "-onsarjRouteEstimator",
            "fixture", "-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered", "-onsarjNavigation",
            "simulated", "-onsarjJourneyScenario", "unfinished",
        ]
    }

    @MainActor
    func testContinueOpensNavigation() {
        let alert = launchAndWaitForPrompt()
        alert.buttons["Devam et"].tap()
        let end = app.buttons["navigation.end"]
        let failure = app.buttons["navigation.close"]
        let opened = NSPredicate { _, _ in end.exists || failure.exists }
        wait(for: [expectation(for: opened, evaluatedWith: nil)], timeout: 30)
        pause(3)
        attachScreenshot("2-surdurulen-navigasyon")
    }

    @MainActor
    func testEndStaysOnHome() {
        let alert = launchAndWaitForPrompt()
        alert.buttons["Bitir"].tap()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 5))
        XCTAssertFalse(app.alerts[title].exists, "Soru kapanmalı")
        XCTAssertFalse(app.buttons["navigation.end"].exists, "Navigasyon açılmamalı")
        attachScreenshot("2-bitirildi")
    }

    @MainActor
    func testCancelPostponesPrompt() {
        let alert = launchAndWaitForPrompt()
        alert.buttons["Vazgeç"].tap()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 5))
        pause(2)
        XCTAssertFalse(app.alerts[title].exists, "Soru bu açılışta yeniden çıkmamalı")
        XCTAssertFalse(app.buttons["navigation.end"].exists, "Navigasyon açılmamalı")
    }

    /// Uygulamayı açar; soru ve mesajında hedefin adı görünene kadar bekler.
    @MainActor
    private func launchAndWaitForPrompt() -> XCUIElement {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        let alert = app.alerts[title]
        XCTAssertTrue(alert.waitForExistence(timeout: 20), "Yarım kalan navigasyon sorulmalı")
        XCTAssertTrue(alert.staticTexts["Gaziantep yolculuğuna devam etmek ister misiniz?"].exists)
        attachScreenshot("1-soru")
        return alert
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
