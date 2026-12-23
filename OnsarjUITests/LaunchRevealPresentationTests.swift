import CoreLocation
import XCTest

/// Açılış efekti (`LaunchReveal`): uygulama sıfırdan açılınca efekt oynar, ana sayfa arkada yüklenir ve efekt bitince
/// kullanılabilir. Efekt dokunuş almaz; bitince ana sayfadaki menü açılır. Efektin üç anında ekran görüntüsü eklenir.
///
/// Diğer UI testlerinde efekt kapalıdır (`-onsarjBackend fixture`); burada `-onsarjLaunchReveal YES` ile açılır.
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`).
final class LaunchRevealPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let location = CLLocation(latitude: 36.8849, longitude: 30.7046)

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture"]
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
        app.launchArguments += ["-onsarjLaunchReveal", "YES"]
    }

    @MainActor
    func testRevealEndsAtUsableHome() {
        XCUIDevice.shared.location = XCUILocation(location: location)
        app.launch()
        attachScreenshot("1-parilti")
        pause(0.5)
        attachScreenshot("2-pencere")

        let menu = app.buttons["Menü"]
        XCTAssertTrue(menu.waitForExistence(timeout: 15))
        pause(2)
        attachScreenshot("3-ana-sayfa")

        menu.tap()
        XCTAssertTrue(app.staticTexts["Ayarlar"].waitForExistence(timeout: 5), "Efektten sonra menü açılmalı")
    }

    private func pause(_ seconds: TimeInterval) {
        let expectation = expectation(description: "bekleme")
        expectation.isInverted = true
        wait(for: [expectation], timeout: seconds)
    }

    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
