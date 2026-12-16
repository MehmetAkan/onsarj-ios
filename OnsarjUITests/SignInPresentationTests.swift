import CoreLocation
import XCTest

/// Kayıt/giriş (K-30), fixture backend'le (`-onsarjBackend fixture`; kod her zaman 123456):
/// - İlk açılış → karşılama → telefon → "Misafir olarak devam et" → harita; yeniden açılış doğrudan haritaya gelir.
/// - Misafirin ana haritadaki aksiyonları: `GuestPromptPresentationTests`.
/// - Kayıtlı oturum: Ayarlar → Hesap → Çıkış yap → karşılama.
///
/// Her adımda ekran görüntüsü eklenir.
final class SignInPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let guestButton = "Misafir olarak devam et"
    private let welcomeButton = "Telefon ile Devam Et"

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        // Backend ve tahmini rota fixture'dan: test internete bağlı kalmaz.
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture",
            "-onsarjRouteEstimator", "fixture",
        ]
        XCUIDevice.shared.location = XCUILocation(location: antalya)
    }

    @MainActor
    func testWelcomeContinueAsGuestAndRelaunch() {
        // İlk açılış: karşılama seçimi sıfırlanır.
        app.launchArguments += ["-onsarjResetOnboarding", "YES"]
        app.launch()
        let welcome = app.buttons[welcomeButton]
        XCTAssertTrue(welcome.waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["Menü"].exists, "Karşılama atlanamaz")
        attachScreenshot("1-karsilama")

        welcome.tap()
        let guest = app.buttons[guestButton]
        XCTAssertTrue(guest.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Telefon numaran nedir?"].exists)
        attachScreenshot("2-telefon-misafir-dugmesi")

        guest.tap()
        XCTAssertTrue(app.buttons["Menü"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Menü"].isHittable, "Açılış akışından haritaya geçişte yerleşim bozulmamalı")
        attachScreenshot("3-harita")

        // Yeniden açılış: seçim saklı, doğrudan harita.
        app.terminate()
        app.launchArguments.removeLast(2)
        app.launch()
        XCTAssertTrue(app.buttons["Menü"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons[welcomeButton].exists)
        attachScreenshot("4-yeniden-acilis-harita")
    }

    @MainActor
    func testSettingsSignOutReturnsToWelcome() {
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
        app.launch()
        let menu = app.buttons["Menü"]
        XCTAssertTrue(menu.waitForExistence(timeout: 15))
        menu.tap()
        let account = app.buttons["Hesap"]
        XCTAssertTrue(account.waitForExistence(timeout: 5))
        account.tap()
        let signOut = app.buttons["Çıkış yap"]
        XCTAssertTrue(signOut.waitForExistence(timeout: 5))
        attachScreenshot("1-hesap")

        signOut.tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 3))
        app.alerts.firstMatch.buttons["Çıkış yap"].tap()

        XCTAssertTrue(app.buttons[welcomeButton].waitForExistence(timeout: 10), "Çıkışta karşılamaya dönülmeli")
        XCTAssertFalse(app.buttons["Menü"].exists)
        attachScreenshot("2-karsilama")
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
