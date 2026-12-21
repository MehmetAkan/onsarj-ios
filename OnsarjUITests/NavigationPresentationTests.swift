import CoreLocation
import XCTest

/// Navigasyon ekranı (API-8b): plan sonucunda "Sürüş" Hedefler'i kapatır, plandan yolculuk oluşturur ve navigasyonu
/// tam ekran açar. Rota Mapbox'tan hesaplanır (simülatörün internet bağlantısı gerekir); konum simülasyonla rota
/// boyunca ilerler (`-onsarjNavigation simulated`). Rota hesaplanınca manevra bandı ve alt şerit görünür; "Bitir" onay
/// ister, onaylanınca ana haritaya dönülür. Rota alınamazsa hata kartının "Kapat"ı aynı yere döner. Her adımda ekran
/// görüntüsü eklenir.
///
/// Harita düğmeleri (`testMapControls`): başta gizli; haritaya dokununca "+", "−" ve konuma dönüş görünür, 5 sn sonra
/// kaybolur. İki parmakla yakınlaştırma takibi bozmaz (konuma dönüş düğmesi kalıcı çıkmaz); kaydırma bozar (düğme
/// kalır) ve konuma dönüş takibe döndürür.
///
/// Konum Antalya, Muratpaşa'dadır; plan fixture'dan gelir (Antalya → Gaziantep, şarj duraklı).
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`).
final class NavigationPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let placeholder = "Nereye gitmek istiyorsun?"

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
    func testDriveOpensNavigationAndEnds() {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        openPlanResult()

        app.buttons["Sürüş"].tap()
        let end = app.buttons["navigation.end"]
        let failure = app.buttons["navigation.close"]
        let opened = NSPredicate { _, _ in end.exists || failure.exists }
        wait(for: [expectation(for: opened, evaluatedWith: nil)], timeout: 30)
        XCTAssertFalse(app.staticTexts["Hedefler"].exists, "Hedefler kapanmalı")
        pause(3)
        attachScreenshot("1-navigasyon")

        if end.exists {
            end.tap()
            let alert = app.alerts["Navigasyon bitirilsin mi?"]
            XCTAssertTrue(alert.waitForExistence(timeout: 5))
            attachScreenshot("2-bitirme-onayi")
            alert.buttons["Bitir"].tap()
        } else {
            app.buttons["navigation.close"].tap()
        }
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 10), "Ana haritaya dönülmeli")
        pause(1)
        attachScreenshot("3-ana-harita")
    }

    @MainActor
    func testMapControls() throws {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        openPlanResult()
        app.buttons["Sürüş"].tap()
        let end = app.buttons["navigation.end"]
        guard end.waitForExistence(timeout: 30) else {
            throw XCTSkip("Rota alınamadı (simülatörün internet bağlantısı gerekir)")
        }
        let map = app.otherElements["onsarj.navigationMap"]
        let zoomIn = app.buttons["navigation.zoomIn"]
        let recenter = app.buttons["navigation.recenter"]
        pause(3)
        XCTAssertFalse(zoomIn.exists, "Düğmeler başta gizli olmalı")
        attachScreenshot("1-dugmeler-gizli")

        map.tap()
        XCTAssertTrue(zoomIn.waitForExistence(timeout: 3), "Dokununca düğmeler görünmeli")
        XCTAssertTrue(app.buttons["navigation.zoomOut"].exists)
        XCTAssertTrue(recenter.exists)
        attachScreenshot("2-dugmeler-gorunur")
        zoomIn.tap()
        pause(1)
        attachScreenshot("3-yakinlastirildi")
        waitForDisappearance(of: zoomIn, timeout: 8, "5 sn sonra düğmeler kaybolmalı")
        XCTAssertFalse(recenter.exists, "Takipteyken konuma dönüş de kaybolmalı")

        map.pinch(withScale: 1.8, velocity: 1)
        waitForDisappearance(of: zoomIn, timeout: 8, "Yakınlaştırmadan sonra düğmeler kaybolmalı")
        XCTAssertFalse(recenter.exists, "İki parmakla yakınlaştırma takibi bozmamalı")
        attachScreenshot("4-parmakla-yakinlastirma-takip-suruyor")

        map.swipeLeft()
        waitForDisappearance(of: zoomIn, timeout: 8, "Kaydırmadan sonra yakınlık düğmeleri kaybolmalı")
        XCTAssertTrue(recenter.exists, "Kaydırılmış haritada konuma dönüş kalıcı görünmeli")
        attachScreenshot("5-kaydirildi")

        recenter.tap()
        pause(2)
        attachScreenshot("6-konuma-donuldu")
        waitForDisappearance(of: recenter, timeout: 8, "Takibe dönünce konuma dönüş kaybolmalı")
    }

    @MainActor
    private func waitForDisappearance(of element: XCUIElement, timeout: TimeInterval, _ message: String) {
        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: element)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: timeout), .completed, message)
    }

    /// Arama → Gaziantep → "Plan"; plan sonucu açılana kadar bekler.
    @MainActor
    private func openPlanResult() {
        app.buttons[placeholder].tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5))
        app.typeText("Gaziantep")
        let gaziantep = app.buttons["Gaziantep, Türkiye"]
        XCTAssertTrue(gaziantep.waitForExistence(timeout: 5))
        gaziantep.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        app.buttons["Plan"].tap()
        XCTAssertTrue(app.staticTexts["Önerilen"].waitForExistence(timeout: 10))
        pause(1)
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
