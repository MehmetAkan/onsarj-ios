import CoreLocation
import XCTest

/// Navigasyonun üst satırı: solda yön kartı, sağda hız göstergesi. Plan fixture'dan gelir (Antalya → Gaziantep), rota
/// Mapbox'tan hesaplanır ve konum simülasyonla ilerler (`-onsarjNavigation simulated`); simülasyon hız verdiği için
/// hız dairesi görünür. Yön kartı ekran kenar boşluğundan başlar ve en çok 240 pt genişler; gösterge sağ kenar
/// boşluğuna dayanır, ikisi üst kenardan hizalıdır ve üst üste binmez. Kart ve gösterge erişilebilirlik etiketinde
/// mesafeyi ve hızı okur.
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`).
final class NavigationTopBarPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let placeholder = "Nereye gitmek istiyorsun?"
    /// Ekran kenar boşluğu (`Spacing.screenMargin`) ve yön kartının azami genişliği.
    private let screenMargin: CGFloat = 20
    private let maxCardWidth: CGFloat = 240

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture", "-onsarjRouteEstimator",
            "fixture", "-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered", "-onsarjNavigation",
            "simulated",
        ]
    }

    @MainActor
    func testManeuverCardAndSpeedIndicator() throws {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        openPlanResult()
        app.buttons["Sürüş"].tap()
        guard app.buttons["navigation.end"].waitForExistence(timeout: 30) else {
            throw XCTSkip("Rota alınamadı (simülatörün internet bağlantısı gerekir)")
        }

        let card = app.otherElements["navigation.maneuver"]
        let speed = app.otherElements["navigation.speed"]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "Yön kartı görünmeli")
        XCTAssertTrue(speed.waitForExistence(timeout: 20), "Simülasyon hız verdiğinde hız göstergesi görünmeli")
        pause(2)
        attachScreenshot("1-yon-karti-ve-hiz")

        let screen = app.windows.firstMatch.frame
        XCTAssertEqual(card.frame.minX, screen.minX + screenMargin, accuracy: 1, "Kart kenar boşluğundan başlamalı")
        XCTAssertLessThanOrEqual(card.frame.width, maxCardWidth + 1, "Kart azami genişliği geçmemeli")
        XCTAssertEqual(speed.frame.maxX, screen.maxX - screenMargin, accuracy: 1, "Gösterge sağ kenara dayanmalı")
        XCTAssertEqual(card.frame.minY, speed.frame.minY, accuracy: 1, "Kart ve gösterge üstten hizalı olmalı")
        XCTAssertLessThan(card.frame.maxX, speed.frame.minX, "Kart göstergeye binmemeli")
        XCTAssertTrue(card.label.contains(" m") || card.label.contains(" km"), "Kart mesafeyi okumalı")
        XCTAssertTrue(speed.label.hasPrefix("Hız "), "Gösterge aracın hızını okumalı")
    }

    @MainActor
    private func openPlanResult() {
        app.buttons[placeholder].tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5))
        app.textFields[placeholder].tap()
        app.typeText("Gaziantep")
        let gaziantep = app.buttons["Gaziantep, Türkiye"]
        XCTAssertTrue(gaziantep.waitForExistence(timeout: 5))
        gaziantep.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        app.buttons["Plan"].tap()
        XCTAssertTrue(app.staticTexts["Önerilen"].waitForExistence(timeout: 10))
        pause(1)
    }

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
