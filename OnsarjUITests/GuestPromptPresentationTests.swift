import CoreLocation
import XCTest

/// Misafir yalnızca haritayı görür (K-30 ek notu), fixture backend'le (`-onsarjBackend fixture`; kod her zaman 123456):
/// - Aramaya dokununca küçük modal açılır ("Giriş yap" / "Kaydol"); arama açılmaz. X modalı kapatır.
/// - "Kaydol" telefon sayfasını sayfa geçişiyle açar ("Hesap oluştur", geri oku var, X ve misafir düğmesi yok); geri
///   okuyla haritaya dönülür.
/// - Menü → "Giriş yap" → "Giriş yap" başlıklı telefon sayfası → numara → 123456 → ad → "Hesabı oluştur" (altında şartlar notu) → harita;
///   artık menü Ayarlar'ı açar.
/// - Kayıtlı numara (`existingUser`): arama → "Giriş yap" → numara → 123456 → harita (ad sorulmaz); artık arama açılır.
///
/// Her adımda ekran görüntüsü eklenir.
final class GuestPromptPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let placeholder = "Nereye gitmek istiyorsun?"
    private let signInButton = "Giriş yap"
    private let signUpButton = "Kaydol"

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture",
            "-onsarjRouteEstimator", "fixture", "-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "newUser",
        ]
        XCUIDevice.shared.location = XCUILocation(location: antalya)
    }

    @MainActor
    func testGuestActionOpensPromptAndSignUpPage() {
        app.launch()
        let search = app.buttons[placeholder]
        XCTAssertTrue(search.waitForExistence(timeout: 15))

        search.tap()
        XCTAssertTrue(app.buttons[signUpButton].waitForExistence(timeout: 5), "Küçük modal açılmalı")
        XCTAssertTrue(app.buttons[signInButton].exists)
        XCTAssertFalse(app.textFields[placeholder].exists, "Misafirde arama açılmamalı")
        attachScreenshot("1-kucuk-modal")

        app.buttons["Kapat"].firstMatch.tap()
        XCTAssertTrue(app.buttons[signUpButton].waitForNonExistence(timeout: 5))

        search.tap()
        XCTAssertTrue(app.buttons[signUpButton].waitForExistence(timeout: 5))
        app.buttons[signUpButton].tap()
        XCTAssertTrue(app.staticTexts["Telefon numaran nedir?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Hesap oluştur"].exists)
        XCTAssertTrue(app.buttons["Geri"].exists, "Sayfa geçişi: geri oku olmalı")
        XCTAssertFalse(app.buttons["Kapat"].exists, "Modal değil: X olmamalı")
        XCTAssertFalse(app.buttons["Misafir olarak devam et"].exists)
        attachScreenshot("2-kayit-sayfasi")

        app.buttons["Geri"].tap()
        XCTAssertTrue(search.waitForExistence(timeout: 5), "Geri okuyla haritaya dönülmeli")
        XCTAssertFalse(app.staticTexts["Telefon numaran nedir?"].exists)
        attachScreenshot("3-harita")
    }

    @MainActor
    func testGuestSignsInFromMenuAndGetsAccess() {
        app.launch()
        let menu = app.buttons["Menü"]
        XCTAssertTrue(menu.waitForExistence(timeout: 15))

        menu.tap()
        XCTAssertTrue(app.buttons[signInButton].waitForExistence(timeout: 5), "Misafirde Ayarlar yerine küçük modal")
        XCTAssertFalse(app.buttons["settings.profile"].exists)
        app.buttons[signInButton].tap()

        XCTAssertTrue(app.staticTexts["Telefon numaran nedir?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts[signInButton].exists, "Başlık: Giriş yap")
        attachScreenshot("1-giris-sayfasi")

        app.typeText("5321234567")
        app.buttons["Devam"].tap()
        XCTAssertTrue(app.staticTexts["Kodunu gir"].waitForExistence(timeout: 5))
        attachScreenshot("2-kod")

        app.typeText("123456")
        XCTAssertTrue(app.staticTexts["Adın nedir?"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Geri"].exists, "Ad adımından geri dönülmemeli")
        attachScreenshot("3-ad")

        app.typeText("Ayşe")
        app.textFields["Soyad"].tap()
        app.typeText("Kaya\n")
        let next = app.buttons["Hesabı oluştur"]
        XCTAssertTrue(next.isEnabled, "Onay kutusu yok; ad girilince hesap oluşturulur")
        XCTAssertTrue(app.staticTexts["consent.notice"].waitForExistence(timeout: 5), "Şartlar notu düğmenin altında")
        XCTAssertFalse(app.switches.firstMatch.exists, "Pazarlama izni kayıtta sorulmaz")
        attachScreenshot("3b-onay")
        next.tap()

        XCTAssertTrue(menu.waitForExistence(timeout: 10), "Kayıttan sonra haritaya dönülmeli")
        attachScreenshot("4-harita")
        menu.tap()
        XCTAssertTrue(app.buttons["settings.profile"].waitForExistence(timeout: 5), "Kayıtlı kullanıcı Ayarlar'ı açar")
        XCTAssertFalse(app.buttons[signUpButton].exists)
        attachScreenshot("4-ayarlar")
    }

    @MainActor
    func testExistingUserSignsInFromSearchAndGetsAccess() {
        app.launchArguments[app.launchArguments.count - 1] = "existingUser"
        app.launch()
        let search = app.buttons[placeholder]
        XCTAssertTrue(search.waitForExistence(timeout: 15))

        search.tap()
        XCTAssertTrue(app.buttons[signInButton].waitForExistence(timeout: 5), "Misafirde arama yerine küçük modal")
        app.buttons[signInButton].tap()

        XCTAssertTrue(app.staticTexts["Telefon numaran nedir?"].waitForExistence(timeout: 5))
        app.typeText("5321234567")
        app.buttons["Devam"].tap()
        XCTAssertTrue(app.staticTexts["Kodunu gir"].waitForExistence(timeout: 5))
        app.typeText("123456")

        XCTAssertTrue(search.waitForExistence(timeout: 10), "Girişten sonra haritaya dönülmeli")
        XCTAssertFalse(app.staticTexts["Adın nedir?"].exists, "Kayıtlı hesapta ad istenmemeli")
        attachScreenshot("1-harita")

        search.tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5), "Kayıtlı kullanıcıda arama açılır")
        attachScreenshot("2-arama")
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
