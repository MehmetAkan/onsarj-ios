import CoreLocation
import XCTest

/// Ekranın en üstünde kenardan kenara beliren bildirim kartı (`StatusToast`), fixture backend'le
/// (`-onsarjBackend fixture`):
/// - Yanlış SMS kodu: kart sayfa başlığının üstünde, metin "Kod doğru değil…"; birkaç saniye sonra kaybolur.
/// - Ana sayfadan araç eklenince modal kapanır, haritada "Araç eklendi" görünür ve X kartı hemen kapatır.
///
/// Her adımda ekran görüntüsü eklenir.
final class StatusToastPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let wrongCodeMessage = "Kod doğru değil. Kontrol edip tekrar dene."

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture",
            "-onsarjRouteEstimator", "fixture", "-onsarjSkipOnboarding", "YES",
        ]
        XCUIDevice.shared.location = XCUILocation(location: antalya)
    }

    @MainActor
    func testWrongCodeShowsRedToastBesideBackButton() {
        app.launchArguments += ["-onsarjAuthScenario", "newUser"]
        app.launch()
        let search = app.buttons["Nereye gitmek istiyorsun?"]
        XCTAssertTrue(search.waitForExistence(timeout: 15))
        search.tap()
        XCTAssertTrue(app.buttons["Giriş yap"].waitForExistence(timeout: 5))
        app.buttons["Giriş yap"].tap()

        XCTAssertTrue(app.staticTexts["Telefon numaran nedir?"].waitForExistence(timeout: 5))
        app.typeText("5321234567")
        app.buttons["Devam"].tap()
        XCTAssertTrue(app.staticTexts["Kodunu gir"].waitForExistence(timeout: 5))
        app.typeText("111111")

        let toast = app.staticTexts[wrongCodeMessage]
        XCTAssertTrue(toast.waitForExistence(timeout: 5), "Yanlış kodda kırmızı bildirim görünmeli")
        XCTAssertTrue(app.buttons["statusToast.close"].exists, "Kartta her zaman kapatma düğmesi olmalı")
        XCTAssertLessThan(toast.frame.minY, app.staticTexts["Kodunu gir"].frame.minY, "Bildirim ekranın üstünde")
        attachScreenshot("1-yanlis-kod")

        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: toast)
        waitForExpectations(timeout: 8)
        attachScreenshot("2-bildirim-kayboldu")
    }

    @MainActor
    func testVehicleAddedShowsGreenToastOnMap() {
        app.launchArguments += ["-onsarjAuthScenario", "registered"]
        app.launch()
        let card = element(containing: "BYD Dolphin", type: .button)
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        card.tap()
        XCTAssertTrue(app.buttons["Yeni araç ekle"].waitForExistence(timeout: 5))
        app.buttons["Yeni araç ekle"].tap()

        XCTAssertTrue(element(containing: "Togg", type: .button).waitForExistence(timeout: 5))
        element(containing: "Togg", type: .button).tap()
        XCTAssertTrue(element(containing: "T10X", type: .button).waitForExistence(timeout: 5))
        element(containing: "T10X", type: .button).tap()
        XCTAssertTrue(element(containing: "V1 RWD", type: .button).waitForExistence(timeout: 5))
        element(containing: "V1 RWD", type: .button).tap()

        let toast = app.staticTexts["Araç eklendi"]
        XCTAssertTrue(toast.waitForExistence(timeout: 5), "Haritada başarı bildirimi görünmeli")
        attachScreenshot("1-arac-eklendi")
        app.buttons["statusToast.close"].tap()
        XCTAssertTrue(toast.waitForNonExistence(timeout: 2), "X bildirimi hemen kapatmalı")
        XCTAssertTrue(app.buttons["Menü"].isHittable, "Kart kapanınca menü düğmesi dokunulabilir")
    }

    private func element(containing text: String, type: XCUIElement.ElementType) -> XCUIElement {
        app.descendants(matching: type).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
