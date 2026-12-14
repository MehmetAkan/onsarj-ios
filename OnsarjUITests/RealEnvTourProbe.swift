import CoreLocation
import XCTest

/// GEÇİCİ: backend güncellemesi sonrası gerçek ortam turu (testapi). Görev sonunda silinir.
final class RealEnvTourProbe: XCTestCase {
    private var app: XCUIApplication!
    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let placeholder = "Nereye gitmek istiyorsun?"

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR"]
        XCUIDevice.shared.location = XCUILocation(location: antalya)
    }

    @MainActor
    func testTour() {
        app.launch()
        enterAsGuestIfNeeded()
        pause(8)
        shot("1-acilis-kart-pinler")

        let nearby = app.buttons["Yakındaki şarj istasyonları"]
        XCTAssertTrue(nearby.waitForExistence(timeout: 15))
        nearby.tap()
        XCTAssertTrue(app.staticTexts["Şarj istasyonları"].waitForExistence(timeout: 15))
        pause(4)
        shot("2-yakindakiler")
        let card = app.buttons.matching(NSPredicate(format: "label CONTAINS ' kW'")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        card.tap()
        XCTAssertTrue(app.buttons["Yol tarifi al"].firstMatch.waitForExistence(timeout: 15))
        pause(3)
        shot("3-istasyon-detay")
        app.buttons["Kapat"].firstMatch.tap()
        pause(2)

        let homeSearch = app.buttons[placeholder]
        XCTAssertTrue(homeSearch.waitForExistence(timeout: 15))
        homeSearch.tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5))
        app.typeText("İzmir")
        pause(4)
        shot("4-arama")
        XCTAssertTrue(app.cells.buttons.firstMatch.waitForExistence(timeout: 5))
        app.buttons["Kapat"].firstMatch.tap()
        pause(2)

        let options = app.buttons["Seçenekler"]
        XCTAssertTrue(options.waitForExistence(timeout: 20))
        options.tap()
        XCTAssertTrue(app.buttons["Optimal"].waitForExistence(timeout: 15))
        pause(2)
        shot("5-plan-secenekleri")
        app.buttons["Düzenle"].tap()
        pause(4)
        shot("6-sarj-aglari")
    }

    @MainActor
    private func enterAsGuestIfNeeded() {
        let welcome = app.buttons["Telefon ile Devam Et"]
        if welcome.waitForExistence(timeout: 10) {
            welcome.tap()
            let guest = app.buttons["Misafir olarak devam et"]
            XCTAssertTrue(guest.waitForExistence(timeout: 5))
            guest.tap()
        }
        XCTAssertTrue(app.buttons["Menü"].waitForExistence(timeout: 20))
    }

    @MainActor
    private func pause(_ seconds: TimeInterval) {
        let idle = expectation(description: "bekle")
        idle.isInverted = true
        wait(for: [idle], timeout: seconds)
    }

    @MainActor
    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
