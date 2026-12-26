import CoreLocation
import XCTest

/// Hedefler ve tahmini rota (R1, 2.9): aramadan bir yer seçilince arama kapanır ve Hedefler içerik yüksekliğinde
/// açılır, haritada tahmini rota çizilir. "Durak ekle" aramayı seçim kipinde açar; seçilen durak hedeften önceye
/// girer ve rota oradan geçer. Satır tutamaçtan sürüklenerek sıralanır, plan ters çevrilir, durak X ile kaldırılır,
/// geri ile Hedefler kapanır ve rota haritadan kalkar. Ayrıca istasyon detayındaki "Yol tarifi al" Hedefler'i açar.
/// Alternatif tahmini rotaya dokununca seçim değişir. Her adımda ekran görüntüsü eklenir.
///
/// Konum Antalya, Muratpaşa'dadır; rota fixture'daki hazır geometrilerden gelir (Antalya → Gaziantep kıyı yolu,
/// Antalya → Karaman → Gaziantep). Dokunma noktaları 440×956 pt ekran içindir (iPhone 16/17 Pro Max).
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`);
/// test `-parallel-testing-enabled NO` ile koşulur.
final class RouteDestinationsPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let placeholder = "Nereye gitmek istiyorsun?"

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        // Tahmini rota ve yer araması fixture'tan (yer araması fixture backend'de): test internete bağlı kalmaz.
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture", "-onsarjRouteEstimator",
            "fixture",
        ]
        // Karşılama seçimi yapılmış sayılır (K-30); Plan ve Hesap kayıtlı oturum ister.
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
    }

    @MainActor
    func testSearchStopReorderReverseRemoveAndBack() {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        let homeSearch = app.buttons[placeholder]
        XCTAssertTrue(homeSearch.waitForExistence(timeout: 15))
        pause(3)

        homeSearch.tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5))
        app.textFields[placeholder].tap()
        app.typeText("Gaziantep")
        let gaziantep = app.buttons["Gaziantep, Türkiye"]
        XCTAssertTrue(gaziantep.waitForExistence(timeout: 5))
        gaziantep.tap()

        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        XCTAssertTrue(row("Hedef: Gaziantep").waitForExistence(timeout: 5))
        XCTAssertTrue(row("Başlangıç: Benim konumum").exists)
        XCTAssertFalse(app.buttons["Durağı kaldır"].exists, "İki noktada X görünmemeli")
        XCTAssertTrue(app.buttons["Plan"].isEnabled)
        pause(3)
        attachScreenshot("1-hedefler")

        app.buttons["Durak ekle"].tap()
        let pickField = app.textFields[placeholder]
        XCTAssertTrue(pickField.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Durak ekle"].exists)
        pause(1)
        attachScreenshot("2-durak-ekle-arama")
        app.typeText("Karaman")
        let karaman = app.buttons["Karaman, Türkiye"]
        XCTAssertTrue(karaman.waitForExistence(timeout: 5))
        karaman.tap()

        XCTAssertTrue(row("Durak: Karaman").waitForExistence(timeout: 10))
        XCTAssertTrue(row("Hedef: Gaziantep").exists)
        XCTAssertEqual(app.buttons.matching(identifier: "Durağı kaldır").count, 3)
        pause(3)
        attachScreenshot("3-karamandan-gecer")

        // Karaman'ın tutamacı Gaziantep'in altına sürüklenir: Karaman hedef olur.
        let handles = app.descendants(matching: .any).matching(identifier: "Sıralamak için sürükle")
        XCTAssertEqual(handles.count, 3)
        let handle = handles.element(boundBy: 1)
        let below = handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .withOffset(CGVector(dx: 0, dy: 90))
        handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.3, thenDragTo: below, withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertTrue(row("Hedef: Karaman").waitForExistence(timeout: 5))
        XCTAssertTrue(row("Durak: Gaziantep").exists)
        pause(3)
        attachScreenshot("4-siralandi")

        app.buttons["Planı ters çevir"].tap()
        XCTAssertTrue(row("Başlangıç: Karaman").waitForExistence(timeout: 5))
        XCTAssertTrue(row("Hedef: Benim konumum").exists)
        pause(3)
        attachScreenshot("5-ters")

        // Ortadaki durak (Gaziantep) kaldırılır; iki nokta kalınca X'ler gizlenir.
        app.buttons.matching(identifier: "Durağı kaldır").element(boundBy: 1).tap()
        XCTAssertTrue(row("Durak: Gaziantep").waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Durağı kaldır"].exists)
        pause(3)
        attachScreenshot("6-kaldirildi")

        app.buttons["Geri"].tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForNonExistence(timeout: 5))
        pause(2)
        attachScreenshot("7-geri")
    }

    /// Pinden açılan istasyon detayında "Yol tarifi al": detay kapanır, Hedefler "Benim konumum → istasyon" ile
    /// açılır. `dense` senaryosunun ZES 0745 istasyonu kullanılır (`StationDetailPresentationTests` ile aynı yer).
    /// Alternatif tahmini rotalar: fixture her isteğe iki alternatif verir. Haritada fark balonlu iki alternatif
    /// görünür (VoiceOver düğmesi çizginin ortasındadır); birine dokununca seçim değişir, Hedefler'deki özet satırı
    /// yeni rotanın süresini ve mesafesini gösterir, önceki seçili rota alternatif olur.
    @MainActor
    func testEstimateAlternatives() {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        let homeSearch = app.buttons[placeholder]
        XCTAssertTrue(homeSearch.waitForExistence(timeout: 15))
        pause(3)
        homeSearch.tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5))
        app.textFields[placeholder].tap()
        app.typeText("Gaziantep")
        let gaziantep = app.buttons["Gaziantep, Türkiye"]
        XCTAssertTrue(gaziantep.waitForExistence(timeout: 5))
        gaziantep.tap()

        let summary = app.staticTexts["routePlanning.estimateSummary"]
        XCTAssertTrue(summary.waitForExistence(timeout: 10))
        let alternatives = app.buttons.matching(identifier: "onsarj.map.routeAlternative")
        XCTAssertTrue(alternatives.firstMatch.waitForExistence(timeout: 10))
        pause(3)
        XCTAssertEqual(alternatives.count, 2)
        let before = summary.label
        let target = alternatives.element(boundBy: 0)
        XCTAssertTrue(target.label.hasPrefix("Alternatif rota, "))
        attachScreenshot("1-alternatifler")

        target.tap()
        let changed = NSPredicate(format: "label != %@", before)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation(for: changed, evaluatedWith: summary)], timeout: 5), .completed)
        XCTAssertEqual(alternatives.count, 2, "Önceki seçili rota alternatif olur")
        pause(2)
        attachScreenshot("2-alternatif-secildi")
    }

    @MainActor
    func testDirectionsFromStationDetail() {
        XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: 37.0345, longitude: 30.6104))
        app.launchArguments += ["-onsarjStationScenario", "dense"]
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        pause(5)

        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 234, dy: 171)).tap()
        let directions = app.buttons["Yol tarifi al"]
        XCTAssertTrue(directions.waitForExistence(timeout: 10))
        pause(2)
        attachScreenshot("1-detay")

        directions.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        XCTAssertTrue(directions.waitForNonExistence(timeout: 5))
        let destination = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hedef: '")).firstMatch
        XCTAssertTrue(destination.waitForExistence(timeout: 5))
        XCTContext.runActivity(named: "Hedef satırı: \(destination.label)") { _ in }
        pause(3)
        attachScreenshot("2-hedefler")

        app.buttons["Geri"].tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForNonExistence(timeout: 5))
        pause(2)
        attachScreenshot("3-geri")
    }

    /// Hedefler satırı; VoiceOver etiketi rol ve addır ("Hedef: Gaziantep").
    @MainActor
    private func row(_ label: String) -> XCUIElement {
        app.buttons[label]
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
