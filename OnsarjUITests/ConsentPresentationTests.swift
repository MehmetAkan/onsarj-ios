import CoreLocation
import XCTest

/// Rızalar (API-7d), fixture backend'le (`-onsarjBackend fixture`):
/// - Şartları eski sürümde kabul etmiş kayıtlı kullanıcı (`-onsarjConsentScenario outdated`) açılışta "Şartlarımız
///   güncellendi" onayını görür; ekran aşağı çekilerek kapanmaz, "Kabul ediyorum" ile kapanır ve haritaya dönülür.
///   Bir sonraki denetimde yeniden açılmaz.
/// - Ayarlar → Gizlilik ve veri'de pazarlama izni anahtarı görünür ve değiştirilebilir.
///
/// Her adımda ekran görüntüsü eklenir.
final class ConsentPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture",
            "-onsarjRouteEstimator", "fixture", "-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered",
        ]
        XCUIDevice.shared.location = XCUILocation(location: antalya)
    }

    @MainActor
    func testOutdatedTermsAskForAcceptanceOnce() {
        app.launchArguments += ["-onsarjConsentScenario", "outdated"]
        app.launch()
        let title = app.staticTexts["Şartlarımız güncellendi"]
        XCTAssertTrue(title.waitForExistence(timeout: 15), "Eski sürümde onay ekranı açılmalı")
        XCTAssertTrue(app.buttons["Kullanım şartları"].exists)
        XCTAssertTrue(app.buttons["Aydınlatma metni"].exists)
        XCTAssertTrue(app.buttons["Çıkış yap"].exists)
        attachScreenshot("1-sartlar-guncellendi")

        app.swipeDown()
        XCTAssertTrue(title.exists, "Onay ekranı aşağı çekilerek kapanmamalı")

        app.buttons["Kabul ediyorum"].tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Menü"].waitForExistence(timeout: 5))
        attachScreenshot("2-harita")
    }

    @MainActor
    func testCurrentTermsShowNoPromptAndMarketingToggles() {
        app.launch()
        let menu = app.buttons["Menü"]
        XCTAssertTrue(menu.waitForExistence(timeout: 15))
        XCTAssertFalse(app.staticTexts["Şartlarımız güncellendi"].waitForExistence(timeout: 2))

        menu.tap()
        let privacy = app.buttons["Gizlilik ve veri"]
        XCTAssertTrue(privacy.waitForExistence(timeout: 5))
        privacy.tap()
        let marketing = app.switches["privacy.marketing"]
        XCTAssertTrue(marketing.waitForExistence(timeout: 5), "Pazarlama izni anahtarı görünmeli")
        XCTAssertEqual(marketing.value as? String, "0", "Kayıt yoksa kapalı")
        attachScreenshot("1-gizlilik")
        // Satırın sağındaki anahtara dokunulur; metne dokunmak anahtarı değiştirmez.
        marketing.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        let turnedOn = NSPredicate(format: "value == '1'")
        expectation(for: turnedOn, evaluatedWith: marketing)
        waitForExpectations(timeout: 5)
        attachScreenshot("2-pazarlama-acik")
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
