import CoreLocation
import XCTest

/// Kayıt/giriş (K-30), fixture backend'le (`-onsarjBackend fixture`; kod her zaman 123456):
/// - İlk açılış → karşılama → telefon → "Misafir olarak devam et" → harita; yeniden açılış doğrudan haritaya gelir.
/// - Misafir Hedefler'de "Plan" → modal (X var, misafir düğmesi yok, gerekçe metni) → numara → 123456 → ad → plan
///   sonucu kendiliğinden açılır.
/// - Kayıtlı oturum: Ayarlar → Hesap → Çıkış yap → karşılama.
///
/// Her adımda ekran görüntüsü eklenir.
final class SignInPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let placeholder = "Nereye gitmek istiyorsun?"
    private let guestButton = "Misafir olarak devam et"
    private let welcomeButton = "Telefon ile Devam Et"

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        // Tahmini rota, yer araması ve plan fixture'dan: test internete bağlı kalmaz.
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture",
            "-onsarjRouteEstimator", "fixture", "-onsarjPlaceSearch", "fixture",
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
    func testGuestPlanOpensSignInAndStartsPlan() {
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "newUser"]
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        openDestinations()

        app.buttons["Plan"].tap()
        XCTAssertTrue(app.staticTexts["Telefon numaran nedir?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Rota planlamak için telefon numaranla giriş yap."].exists)
        XCTAssertTrue(app.buttons["Kapat"].firstMatch.exists, "Modalda X olmalı")
        XCTAssertFalse(app.buttons[guestButton].exists, "Modalda misafir düğmesi olmamalı")
        XCTAssertFalse(app.staticTexts["Önerilen"].exists, "Misafirde plan istenmemeli")
        attachScreenshot("1-kayit-modali")

        app.typeText("5321234567")
        app.buttons["Devam"].tap()
        XCTAssertTrue(app.staticTexts["Kodunu gir"].waitForExistence(timeout: 5))
        attachScreenshot("2-kod")

        app.typeText("123456")
        XCTAssertTrue(app.staticTexts["Adın nedir?"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Kapat"].exists, "Ad adımında X olmamalı")
        XCTAssertFalse(app.buttons["Geri"].exists, "Ad adımından geri dönülmemeli")
        attachScreenshot("3-ad")

        app.typeText("Ayşe")
        app.textFields["Soyad"].tap()
        app.typeText("Kaya")
        app.buttons["Devam"].tap()

        XCTAssertTrue(app.staticTexts["Önerilen"].waitForExistence(timeout: 10), "Plan kaldığı yerden başlamalı")
        XCTAssertFalse(app.staticTexts["Adın nedir?"].exists)
        attachScreenshot("4-plan-sonucu")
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

    /// Arama → Gaziantep; Hedefler açılır.
    @MainActor
    private func openDestinations() {
        app.buttons[placeholder].tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5))
        app.typeText("Gaziantep")
        let gaziantep = app.buttons["Gaziantep, Türkiye"]
        XCTAssertTrue(gaziantep.waitForExistence(timeout: 5))
        gaziantep.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Plan"].waitForExistence(timeout: 10))
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
