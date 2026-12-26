import CoreLocation
import XCTest

/// Plan sonucu (R2): Hedefler'de "Plan" plan sonucunu aynı modalın yığınına iter. Özet kartında toplam süre ve
/// "Önerilen" rozeti görünür; kart sola kaydırılınca ikinci alternatif seçilir (haritada koyu maviye geçer). Geri
/// oku Hedefler'e döner ve taslak kalır. Ayrıca yükleniyor hali (`slow` senaryosu) ve "ulaşılamıyor" hali
/// (`unreachable` senaryosu). Durak listesi (R3): sayfa yukarı çekilince solda zaman çizgisi, sağda durakların
/// başlıca bilgileri, gün yazısı yok; şarj durağına dokununca istasyon detayı, geri dönünce liste, aşağı çekince
/// orta kademe (`evening` senaryosu: kalkış 18:00, plan testin saatinden bağımsız gece yarısını geçer). Her adımda ekran görüntüsü eklenir.
///
/// Konum Antalya, Muratpaşa'dadır; plan fixture'dan gelir (Antalya → Karaman → Gaziantep). Alternatif sayısı ana
/// sayfadaki araç kartının yüzdesine göre iki veya üçtür.
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`);
/// test `-parallel-testing-enabled NO` ile koşulur.
final class RoutePlanPresentationTests: XCTestCase {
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
    func testPlanAlternativesAndBack() {
        launch()
        openDestinations(withStop: true)

        app.buttons["Plan"].tap()
        XCTAssertTrue(app.staticTexts["Önerilen"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Sürüş"].exists)
        XCTAssertTrue(cards.firstMatch.exists)
        pause(3)
        attachScreenshot("1-plan-sonucu")

        cards.firstMatch.swipeLeft()
        // İkinci alternatifin rozeti: başlangıç yüzdesine göre "En hızlı" veya "En az durak".
        let secondLabel = app.staticTexts.matching(NSPredicate(format: "label IN {'En hızlı', 'En az durak'}"))
        XCTAssertTrue(secondLabel.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(secondLabel.firstMatch.isHittable)
        pause(3)
        attachScreenshot("2-ikinci-alternatif")

        app.buttons["Geri"].tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Durak: Karaman"].exists, "Taslak korunmalı")
        XCTAssertTrue(app.buttons["Hedef: Gaziantep"].exists)
        pause(2)
        attachScreenshot("3-hedeflere-donus")
    }

    @MainActor
    func testStopTimeline() {
        app.launchArguments += ["-onsarjRouteScenario", "evening"]
        launch()
        openDestinations(withStop: true)

        app.buttons["Plan"].tap()
        let badge = app.staticTexts["Önerilen"]
        XCTAssertTrue(badge.waitForExistence(timeout: 10))
        XCTAssertFalse(stopCards("origin").firstMatch.exists, "Orta kademede durak listesi yok")
        pause(2)

        drag(from: header, toY: 0.04)
        XCTAssertTrue(stopCards("origin").firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Sürüş"].isHittable, "Sürüş büyük kademede altta sabit")
        pause(2)
        attachScreenshot("4-durak-listesi")

        XCTAssertFalse(app.staticTexts["Gün 2"].exists, "Gün yazısı yok")
        let destination = stopCards("destination").firstMatch
        scroll(until: destination)
        XCTAssertTrue(destination.isHittable)
        XCTAssertTrue(app.buttons["Sürüş"].isHittable)
        pause(1)
        attachScreenshot("5-liste-sonu")

        let charge = stopCards("charge").allElementsBoundByIndex.first { $0.isHittable }
        XCTAssertNotNil(charge)
        attachScreenshot("6-sarj-duragi", of: charge)
        charge?.tap()
        XCTAssertTrue(app.staticTexts["Soketler"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Yol tarifi al"].exists, "Plan içinden açılan detayda yol tarifi yok")
        XCTAssertEqual(app.buttons.matching(identifier: "Geri").count, 1, "Sistem çubuğunun geri oku çizilmez")
        pause(2)
        attachScreenshot("7-istasyon-detayi")

        app.buttons["Geri"].firstMatch.tap()
        XCTAssertTrue(stopCards("charge").firstMatch.waitForExistence(timeout: 5), "Geri: büyük kademe, liste")
        pause(2)
        attachScreenshot("8-listeye-donus")

        drag(from: header, toY: 0.6)
        XCTAssertTrue(stopCards("origin").firstMatch.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Önerilen"].exists)
        XCTAssertTrue(app.buttons["Sürüş"].isHittable)
        pause(2)
        attachScreenshot("9-orta-kademe")

        // Ara durak kartı: sayfa orta kademeye iner, harita Karaman'a gider.
        drag(from: header, toY: 0.04)
        let waypoint = stopCards("waypoint").firstMatch
        scroll(until: waypoint)
        waypoint.tap()
        XCTAssertTrue(stopCards("origin").firstMatch.waitForNonExistence(timeout: 5))
        pause(2)
        attachScreenshot("10-ara-durak-odak")
    }

    @MainActor
    func testLoadingState() {
        app.launchArguments += ["-onsarjRouteScenario", "slow"]
        launch()
        openDestinations(withStop: false)

        app.buttons["Plan"].tap()
        // Fixture "slow" senaryosunda aşamalar 1,5 sn arayla gelir; adımlar sırayla "Sürüyor" olur.
        XCTAssertTrue(stage("Rota hesaplanıyor", value: "Sürüyor").waitForExistence(timeout: 5))
        attachScreenshot("1-rota-hesaplaniyor")
        XCTAssertTrue(stage("Duraklar seçiliyor", value: "Sürüyor").waitForExistence(timeout: 5))
        XCTAssertTrue(stage("Rota hesaplanıyor", value: "Tamamlandı").exists)
        attachScreenshot("2-duraklar-seciliyor")
        XCTAssertTrue(app.staticTexts["Önerilen"].waitForExistence(timeout: 10))
    }

    /// Plan bekleme adımı; etiket adımın adı, değer durumu ("Sürüyor", "Tamamlandı").
    private func stage(_ title: String, value: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@ AND value == %@", title, value)).firstMatch
    }

    @MainActor
    func testUnreachable() {
        app.launchArguments += ["-onsarjRouteScenario", "unreachable"]
        launch()
        openDestinations(withStop: false)

        app.buttons["Plan"].tap()
        XCTAssertTrue(app.staticTexts["Bu hedefe mevcut şarj durumuyla ulaşılamıyor"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Sürüş"].exists)
        pause(2)
        attachScreenshot("1-ulasilamiyor")

        app.buttons.matching(identifier: "Plan seçenekleri").element(boundBy: 0).tap()
        XCTAssertTrue(app.staticTexts["Şarj duraklamaları"].waitForExistence(timeout: 5))
        pause(1)
        attachScreenshot("2-plan-secenekleri")
    }

    private func stopCards(_ kind: String) -> XCUIElementQuery {
        app.buttons.matching(identifier: "routePlanning.timeline.\(kind)")
    }

    /// Ekrandaki bir noktadan başlayıp ekranın `y` oranındaki noktaya yavaşça sürükler (sayfa kademesi).
    @MainActor
    private func drag(from start: XCUICoordinate, toY y: CGFloat) {
        start.press(
            forDuration: 0.2,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y)),
            withVelocity: .slow,
            thenHoldForDuration: 0.3
        )
    }

    /// Sayfanın başlık şeridi: geri okunun sağı (düğme değil, sürükleme sayfayı taşır).
    private var header: XCUICoordinate {
        app.buttons["Geri"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 2.5, dy: 0.5))
    }

    /// Durak listesini öğe dokunulabilir olana kadar yukarı kaydırır (ekranın alt yarısından yukarı).
    @MainActor
    private func scroll(until element: XCUIElement) {
        for _ in 0..<8 where !(element.exists && element.isHittable) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
                .press(
                    forDuration: 0.05,
                    thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)))
            pause(1)
        }
    }

    private var cards: XCUIElementQuery {
        app.otherElements.matching(identifier: "routePlanning.planCard")
    }

    @MainActor
    private func launch() {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        pause(2)
    }

    /// Arama → Gaziantep; istenirse "Durak ekle" → Karaman.
    @MainActor
    private func openDestinations(withStop: Bool) {
        app.buttons[placeholder].tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5))
        app.textFields[placeholder].tap()
        app.typeText("Gaziantep")
        let gaziantep = app.buttons["Gaziantep, Türkiye"]
        XCTAssertTrue(gaziantep.waitForExistence(timeout: 5))
        gaziantep.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        guard withStop else { return }
        app.buttons["Durak ekle"].tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5))
        app.textFields[placeholder].tap()
        app.typeText("Karaman")
        let karaman = app.buttons["Karaman, Türkiye"]
        XCTAssertTrue(karaman.waitForExistence(timeout: 5))
        karaman.tap()
        XCTAssertTrue(app.buttons["Durak: Karaman"].waitForExistence(timeout: 10))
        pause(1)
    }

    /// Animasyon ve yükleme için bekler; beklenen bir öğe olmadığı için ters beklenti kullanılır.
    @MainActor
    private func pause(_ seconds: TimeInterval) {
        let idle = expectation(description: "bekle")
        idle.isInverted = true
        wait(for: [idle], timeout: seconds)
    }

    /// Yalnızca öğenin görüntüsü (yakın çekim); öğe yoksa ekranın tamamı.
    @MainActor
    private func attachScreenshot(_ name: String, of element: XCUIElement?) {
        let attachment = XCTAttachment(screenshot: element?.screenshot() ?? XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

// MARK: - Plan alınamadığında ve uyarılar (API-6f)

extension RoutePlanPresentationTests {
    /// Plan isteği sınıra takılınca kendi mesajı ve "Tekrar dene" görünür.
    @MainActor
    func testRateLimited() {
        app.launchArguments += ["-onsarjRouteScenario", "rateLimited"]
        launch()
        openDestinations(withStop: false)

        app.buttons["Plan"].tap()
        let message = app.staticTexts["Çok fazla istek gönderildi. Biraz sonra tekrar deneyin."]
        XCTAssertTrue(message.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Tekrar dene"].exists)
        pause(1)
        attachScreenshot("istek-siniri")
    }

    /// Karayolu yoksa kendi mesajı; "Hedefleri düzenle" Hedefler'e döner.
    @MainActor
    func testNoRoute() {
        app.launchArguments += ["-onsarjRouteScenario", "noRoute"]
        launch()
        openDestinations(withStop: false)

        app.buttons["Plan"].tap()
        XCTAssertTrue(app.staticTexts["Bu rota için plan bulunamadı"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Sürüş"].exists)
        pause(1)
        attachScreenshot("karayolu-yok")
        app.buttons["Hedefleri düzenle"].tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 5))
    }

    /// Bağlantı yoksa kendi mesajı ve "Tekrar dene" görünür.
    @MainActor
    func testOffline() {
        app.launchArguments += ["-onsarjRouteScenario", "offline"]
        launch()
        openDestinations(withStop: false)

        app.buttons["Plan"].tap()
        let message = app.staticTexts["İnternet bağlantısı yok. Bağlanınca tekrar deneyin."]
        XCTAssertTrue(message.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Tekrar dene"].exists)
        pause(1)
        attachScreenshot("baglanti-yok")
    }

    /// Önerilen planda yavaş şarj cihazı varsa turuncu uyarı bildirimi bir kez görünür; hava durumu uyarısı
    /// gösterilmez.
    @MainActor
    func testPlanWarning() {
        app.launchArguments += ["-onsarjRouteScenario", "warnings"]
        launch()
        openDestinations(withStop: false)

        app.buttons["Plan"].tap()
        XCTAssertTrue(app.staticTexts["Rotada yavaş şarj cihazı var"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Şarj molaları daha uzun sürebilir."].exists)
        attachScreenshot("plan-uyarisi")
        app.buttons["statusToast.close"].tap()
        XCTAssertTrue(app.staticTexts["Rotada yavaş şarj cihazı var"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Önerilen"].exists)
    }
}
