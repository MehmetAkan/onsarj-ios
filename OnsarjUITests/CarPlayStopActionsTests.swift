import CoreLocation
import XCTest

/// Araç ekranından şarj durağı kararları (CarPlay 4. adım, Adım 147): araçta verilen karar telefondaki navigasyonu
/// aynı anda değiştirir. Araç ekranı Debug'daki önizleme panelidir (`-onsarjCarPlayPreview YES`); uyarının içeriği ve
/// düğmelerin işi gerçek koddur, yalnızca çizim Apple'ın uyarısının taklididir. Apple'ın şablonları (CPNavigationAlert,
/// CPListTemplate) UI testinden sürülemez; onlar simülatörün CarPlay penceresinde elle denenir.
///
/// Yolculuk açılışta fixture'la hazırlanır (`-onsarjJourneyScenario atCharger`: Antalya → Gaziantep, ilk şarj
/// durağına varılmış). Açılışta sorulan "Yarım kalan navigasyon"da "Devam et" seçilir; rota Mapbox'tan hesaplanır
/// (simülatörün internet bağlantısı gerekir).
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`).
final class CarPlayStopActionsTests: XCTestCase {
    private var app: XCUIApplication!

    /// İlk şarj durağı (fixture: ZES Alanya Kestel).
    private let charger = CLLocation(latitude: 36.5440, longitude: 31.9990)

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture", "-onsarjRouteEstimator",
            "fixture", "-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered", "-onsarjNavigation",
            "simulated", "-onsarjJourneyScenario", "atCharger", "-onsarjCarPlayPreview", "YES",
        ]
    }

    /// Araçta "Şarja başla": telefondaki kart "Şarj bitti"ye döner, araçtaki uyarı da şarj uyarısına geçer.
    @MainActor
    func testStartChargingFromCar() {
        let carPrimary = launchAndWaitForCarAlert()
        XCTAssertEqual(carPrimary.label, "Şarja başla")
        carPrimary.tap()
        let phonePrimary = app.buttons["navigation.stop.primary"]
        let charging = NSPredicate { _, _ in phonePrimary.exists && phonePrimary.label == "Şarj bitti" }
        wait(for: [expectation(for: charging, evaluatedWith: nil)], timeout: 5)
        XCTAssertEqual(app.buttons["carplay.preview.alert.primary"].label, "Şarj bitti")
        XCTAssertFalse(app.buttons["carplay.preview.alert.secondary"].exists, "Şarj sürerken ikinci düğme olmamalı")
        attachScreenshot("2-aracta-sarja-basla")
    }

    /// Araçta "Şarj bitti": batarya listesi açılır, önerilen değer ilk satırdır; seçim durağı kapatır.
    @MainActor
    func testFinishChargingFromCar() {
        launchAndWaitForCarAlert().tap()
        let carPrimary = app.buttons["carplay.preview.alert.primary"]
        let charging = NSPredicate { _, _ in carPrimary.exists && carPrimary.label == "Şarj bitti" }
        wait(for: [expectation(for: charging, evaluatedWith: nil)], timeout: 5)
        carPrimary.tap()
        let choice = app.buttons["carplay.preview.battery.90"]
        XCTAssertTrue(choice.waitForExistence(timeout: 3), "Batarya listesi açılmalı")
        attachScreenshot("2-batarya-listesi")
        choice.tap()
        let phonePrimary = app.buttons["navigation.stop.primary"]
        let finished = NSPredicate { _, _ in !phonePrimary.exists || phonePrimary.label != "Şarj bitti" }
        wait(for: [expectation(for: finished, evaluatedWith: nil)], timeout: 5)
        attachScreenshot("3-sarj-bitti")
    }

    /// Araçta "Durağı atla": telefondaki durak kartı kapanır.
    @MainActor
    func testSkipStopFromCar() {
        launchAndWaitForCarAlert()
        let skip = app.buttons["carplay.preview.alert.secondary"]
        XCTAssertEqual(skip.label, "Durağı atla")
        skip.tap()
        let phonePrimary = app.buttons["navigation.stop.primary"]
        let closed = NSPredicate { _, _ in !phonePrimary.exists }
        wait(for: [expectation(for: closed, evaluatedWith: nil)], timeout: 5)
        attachScreenshot("2-durak-atlandi")
    }

    /// Uygulamayı açar, yarım kalan yolculuğa devam eder; araç ekranında durak uyarısı çıkana kadar bekler.
    @discardableResult
    @MainActor
    private func launchAndWaitForCarAlert() -> XCUIElement {
        XCUIDevice.shared.location = XCUILocation(location: charger)
        app.launch()
        let resume = app.alerts["Yarım kalan navigasyon"]
        XCTAssertTrue(resume.waitForExistence(timeout: 20), "Yarım kalan navigasyon sorulmalı")
        resume.buttons["Devam et"].tap()
        let carPrimary = app.buttons["carplay.preview.alert.primary"]
        XCTAssertTrue(carPrimary.waitForExistence(timeout: 30), "Araç ekranında durak uyarısı çıkmalı")
        XCTAssertTrue(app.buttons["navigation.stop.primary"].exists, "Telefonda aynı durak kartı olmalı")
        attachScreenshot("1-durak-uyarisi")
        return carPrimary
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
