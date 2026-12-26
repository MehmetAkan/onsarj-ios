import CoreLocation
import XCTest

/// Araçtan başlatma (CarPlay 5. adım, Adım 148): navigasyon yokken araçta açılış listesi açılır (yarım kalan yolculuk
/// en üstte, Son planlar, Kayıtlı planlar). Plan seçilince telefondaki gibi güncel verilerle yeniden hesaplanır,
/// batarya eskiyse sorulur, özet ve "Başlat" gelir; başlayan navigasyon telefonda da açılır. Araç ekranı Debug'daki
/// önizleme panelidir (`-onsarjCarPlayPreview YES`): akış ve metinler gerçek koddur, yalnızca çizim Apple'ın
/// şablonlarının (CPListTemplate, yolculuk önizlemesi) taklididir. Apple'ın şablonları UI testinden sürülemez.
///
/// Yolculuk açılışta fixture'la hazırlanır (`-onsarjJourneyScenario unfinished`: Antalya → Gaziantep, başlatılmış);
/// plan Son planlar'a girer. Rota Mapbox'tan hesaplanır (simülatörün internet bağlantısı gerekir).
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`).
final class CarPlayLaunchPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture", "-onsarjRouteEstimator",
            "fixture", "-onsarjSkipOnboarding", "YES", "-onsarjNavigation", "simulated", "-onsarjCarPlayPreview",
            "YES",
        ]
    }

    /// Son plan araçtan başlatılır: batarya sorulursa seçilir, özette "Başlat"; telefonda navigasyon açılır ve
    /// yarım kalan yolculuk sorusu kapanır.
    @MainActor
    func testStartRecentPlanFromCar() {
        launch(auth: "registered", journey: "unfinished")
        let recent = launchRow(prefix: "carplay.preview.launch.recent-")
        XCTAssertTrue(recent.waitForExistence(timeout: 20), "Son plan listede olmalı")
        XCTAssertTrue(app.buttons["carplay.preview.launch.resume"].exists, "Yarım kalan yolculuk en üstte olmalı")
        attachScreenshot("1-acilis-listesi")
        recent.tap()

        let battery = app.buttons["carplay.preview.launch.battery.80"]
        let start = app.buttons["carplay.preview.launch.start"]
        let ready = NSPredicate { _, _ in battery.exists || start.exists }
        wait(for: [expectation(for: ready, evaluatedWith: nil)], timeout: 20)
        if battery.exists {
            attachScreenshot("2-batarya")
            battery.tap()
        }
        XCTAssertTrue(start.waitForExistence(timeout: 20), "Özet ve Başlat gelmeli")
        attachScreenshot("3-ozet-baslat")
        start.tap()

        XCTAssertTrue(app.buttons["navigation.end"].waitForExistence(timeout: 30), "Telefonda navigasyon açılmalı")
        XCTAssertFalse(app.alerts["Yarım kalan navigasyon"].exists, "Yarım kalan yolculuk sorusu kapanmalı")
        XCTAssertFalse(app.otherElements["carplay.preview.launch"].exists, "Araçtaki liste kapanmalı")
        attachScreenshot("4-navigasyon-basladi")
    }

    /// Yarım kalan yolculuk araçta tek dokunuşla sürer; telefondaki soru kapanır.
    @MainActor
    func testResumeFromCar() {
        launch(auth: "registered", journey: "unfinished")
        let resume = app.buttons["carplay.preview.launch.resume"]
        XCTAssertTrue(resume.waitForExistence(timeout: 20), "Yarım kalan yolculuk listede olmalı")
        resume.tap()
        XCTAssertTrue(app.buttons["navigation.end"].waitForExistence(timeout: 30), "Telefonda navigasyon açılmalı")
        XCTAssertFalse(app.alerts["Yarım kalan navigasyon"].exists, "Soru kapanmalı")
        attachScreenshot("1-aracta-devam")
    }

    /// Telefonda yarım kalan yolculuk sorusu "Vazgeç"le kapatılınca araçta liste yeniden açılsa da soru aynı açılışta
    /// telefonda yeniden çıkmaz; araçtaki "Devam et" satırı yine durur.
    @MainActor
    func testPostponedPromptStaysClosed() {
        launch(auth: "registered", journey: "unfinished")
        let prompt = app.alerts["Yarım kalan navigasyon"]
        XCTAssertTrue(prompt.waitForExistence(timeout: 20), "Yarım kalan navigasyon sorulmalı")
        prompt.buttons["Vazgeç"].tap()
        XCTAssertTrue(app.buttons["carplay.preview.launch.resume"].waitForExistence(timeout: 20))
        app.buttons["carplay.preview.launch.back"].tap()
        let open = app.buttons["carplay.preview.launch.open"]
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        open.tap()
        let resume = app.buttons["carplay.preview.launch.resume"]
        XCTAssertTrue(resume.waitForExistence(timeout: 20), "Araçta Devam et satırı durmalı")
        XCTAssertFalse(prompt.waitForExistence(timeout: 3), "Soru telefonda yeniden çıkmamalı")
        attachScreenshot("1-vazgec-sonrasi")
    }

    /// Liste ve özet koyu temada ve geniş ekranda (1920×720): satırlar ve "Başlat" kesilmeden görünür.
    @MainActor
    func testDarkWidescreen() {
        launch(auth: "registered", journey: "unfinished")
        let recent = launchRow(prefix: "carplay.preview.launch.recent-")
        XCTAssertTrue(recent.waitForExistence(timeout: 20))
        app.buttons["Açık"].tap()
        app.buttons["Standart 800×480"].tap()
        XCTAssertTrue(recent.isHittable, "Satır geniş ekranda görünmeli")
        attachScreenshot("1-koyu-genis-liste")
        recent.tap()
        let battery = app.buttons["carplay.preview.launch.battery.80"]
        let start = app.buttons["carplay.preview.launch.start"]
        let ready = NSPredicate { _, _ in battery.exists || start.exists }
        wait(for: [expectation(for: ready, evaluatedWith: nil)], timeout: 20)
        if battery.exists { battery.tap() }
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        XCTAssertTrue(start.isHittable, "Başlat geniş ekranda görünmeli")
        attachScreenshot("2-koyu-genis-ozet")
    }

    /// Plan yokken liste ne yapılacağını söyler; Vazgeç ile kapanan liste "Planlar" ile yeniden açılır.
    @MainActor
    func testEmptyList() {
        launch(auth: "registered", journey: nil)
        let empty = app.descendants(matching: .any).matching(identifier: "carplay.preview.launch.empty").firstMatch
        XCTAssertTrue(empty.waitForExistence(timeout: 20))
        XCTAssertTrue(empty.label.contains("Plan yok"), "Boş liste metni: \(empty.label)")
        attachScreenshot("1-bos-liste")
        app.buttons["carplay.preview.launch.back"].tap()
        let open = app.buttons["carplay.preview.launch.open"]
        XCTAssertTrue(open.waitForExistence(timeout: 5), "Kapanan liste Planlar düğmesiyle açılmalı")
        attachScreenshot("2-planlar-dugmesi")
    }

    /// Misafir araçtan plan başlatamaz; metin telefona yönlendirmez.
    @MainActor
    func testGuestSeesSignInRequired() {
        launch(auth: "newUser", journey: nil)
        let empty = app.descendants(matching: .any).matching(identifier: "carplay.preview.launch.empty").firstMatch
        XCTAssertTrue(empty.waitForExistence(timeout: 20))
        XCTAssertTrue(empty.label.contains("Rota planlamak için giriş gerekli"), "Misafir metni: \(empty.label)")
        XCTAssertFalse(empty.label.localizedCaseInsensitiveContains("telefon"), "Metin telefona yönlendirmemeli")
        attachScreenshot("1-misafir")
    }

    /// 5b: Ev tek dokunuşla plan ister ve özete gelir; İş kayıtlı değilse satırı yok; diğer yerler "Kayıtlı yerler"
    /// satırının açtığı listededir.
    @MainActor
    func testHomeAndSavedPlacesFromCar() {
        app.launchArguments += ["-onsarjSavedPlacesScenario", "home"]
        launch(auth: "registered", journey: nil)
        let home = launchRow(prefix: "carplay.preview.launch.shortcut-")
        XCTAssertTrue(home.waitForExistence(timeout: 20), "Ev satırı olmalı")
        XCTAssertEqual(
            app.buttons
                .matching(
                    NSPredicate(
                        format: "identifier BEGINSWITH %@",
                        "carplay.preview.launch.shortcut-")
                )
                .count, 1, "Kayıtlı olmayan İş çıkmamalı")
        XCTAssertFalse(launchRow(prefix: "carplay.preview.launch.place-").exists, "Diğer yerler ayrı listede olmalı")
        attachScreenshot("1-ev-ve-kayitli-yerler")

        app.buttons["carplay.preview.launch.places"].tap()
        let other = launchRow(prefix: "carplay.preview.launch.place-")
        XCTAssertTrue(other.waitForExistence(timeout: 5))
        attachScreenshot("2-kayitli-yerler")
        app.buttons["carplay.preview.launch.back"].tap()

        XCTAssertTrue(home.waitForExistence(timeout: 5))
        home.tap()
        let battery = app.buttons["carplay.preview.launch.battery.80"]
        let start = app.buttons["carplay.preview.launch.start"]
        let ready = NSPredicate { _, _ in battery.exists || start.exists }
        wait(for: [expectation(for: ready, evaluatedWith: nil)], timeout: 20)
        if battery.exists { battery.tap() }
        XCTAssertTrue(start.waitForExistence(timeout: 20), "Ev için özet gelmeli")
        attachScreenshot("3-ev-ozet")
        start.tap()
        XCTAssertTrue(app.buttons["navigation.end"].waitForExistence(timeout: 30), "Telefonda navigasyon açılmalı")
    }

    @MainActor
    private func launch(auth: String, journey: String?) {
        app.launchArguments += ["-onsarjAuthScenario", auth]
        if let journey { app.launchArguments += ["-onsarjJourneyScenario", journey] }
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
    }

    private func launchRow(prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
