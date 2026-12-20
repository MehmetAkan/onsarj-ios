import XCTest

/// Araç ayarları: Menü → Ayarlar → Araç ile açılır (karttaki düğme artık plan seçeneklerini açar). Profil
/// değiştirince kartın alt başlığı ve menzili değişir; konnektör satırı salt okunurdur; değer modalı geçersiz değerde
/// Kaydet'i pasif tutar; aracı silince Ayarlar listesine dönülür, modal kapanınca kart "Araç ekle" gösterir. Fixture
/// değişiklikleri bellektedir; her açılışta fixture'a döner.
final class VehicleSettingsPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture"]
        // Karşılama seçimi yapılmış sayılır (K-30).
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
        app.launch()
    }

    @MainActor
    func testProfileChangeUpdatesCard() {
        XCTAssertTrue(element(containing: "Standart").waitForExistence(timeout: 15))
        XCTAssertTrue(element(containing: "97 km").exists, "Menzil fixture ile 97 km olmalı")

        openSettings()
        attachScreenshot("1-ayarlar")
        XCTAssertTrue(element(containing: "Konnektör türleri").exists)
        XCTAssertFalse(element(containing: "Konnektör türleri", type: .button).exists, "Konnektör satırı salt okunur")
        app.buttons["Otoyol"].tap()
        XCTAssertTrue(app.buttons["Otoyol"].waitForSelection())
        XCTAssertTrue(element(containing: "20,5 kWh/100 km").waitForExistence(timeout: 3))

        app.buttons["Kapat"].tap()
        XCTAssertTrue(element(containing: "Otoyol").waitForExistence(timeout: 5))
        XCTAssertTrue(element(containing: "84 km").waitForExistence(timeout: 3), "Otoyol profiliyle menzil 84 km")
        attachScreenshot("2-kart-otoyol")
    }

    @MainActor
    func testValueSheetAndDeleteVehicle() {
        openSettings()
        element(containing: "Ref. tüketim", type: .button).tap()
        let save = app.buttons["Kaydet"]
        XCTAssertTrue(save.waitForExistence(timeout: 3))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "Klavye açılmadı")
        XCTAssertFalse(save.isEnabled, "Değişmemiş değerde Kaydet pasif")
        attachScreenshot("1-deger-modali")

        app.typeText("60")
        XCTAssertTrue(element(containing: "5 ile 50 arasında").waitForExistence(timeout: 3))
        XCTAssertFalse(save.isEnabled, "Geçersiz değerde Kaydet pasif")
        attachScreenshot("2-deger-gecersiz")

        app.typeText(XCUIKeyboardKey.delete.rawValue + XCUIKeyboardKey.delete.rawValue + "18,5")
        XCTAssertTrue(save.isEnabled)
        save.tap()
        XCTAssertTrue(element(containing: "18,5 kWh/100 km").waitForExistence(timeout: 3))

        let delete = app.buttons["Aracı sil"]
        app.swipeUp()
        delete.tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 3))
        attachScreenshot("3-silme-onayi")
        app.alerts.firstMatch.buttons["Sil"].tap()
        XCTAssertTrue(app.buttons["Rotalama"].waitForExistence(timeout: 5), "Silince Ayarlar listesine dönülmeli")
        app.buttons["Kapat"].tap()
        XCTAssertTrue(app.buttons["Araç ekle"].waitForExistence(timeout: 5))
        attachScreenshot("4-arac-ekle")
    }

    @MainActor
    private func openSettings() {
        let menu = app.buttons["Menü"]
        XCTAssertTrue(menu.waitForExistence(timeout: 15))
        menu.tap()
        let vehicleRow = app.buttons["Araç"]
        XCTAssertTrue(vehicleRow.waitForExistence(timeout: 5))
        vehicleRow.tap()
        XCTAssertTrue(app.staticTexts["BYD Dolphin"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Standart"].waitForExistence(timeout: 5))
    }

    private func element(containing text: String, type: XCUIElement.ElementType = .any) -> XCUIElement {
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

extension XCUIElement {
    /// Öğe kısa süre içinde seçili hale gelir mi.
    fileprivate func waitForSelection(timeout: TimeInterval = 3) -> Bool {
        let predicate = NSPredicate(format: "isSelected == true")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }
}
