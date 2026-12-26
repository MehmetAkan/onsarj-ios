import CoreLocation
import XCTest

/// Kaydedilenler (API-7b, 7c): plan sonucunda kartın yuvarlak kaydet düğmesi ad modalını açar; "Kaydet" planı
/// kaydeder, yer imi dolar ve yeşil bildirim çıkar. Ana sayfadaki yer imi "Kaydedilenler"i açar: plan kartı görünür,
/// üç nokta menüsünden yeniden adlandırılır ve onayla silinir; karta dokunmak Hedefler'i kaydın noktalarıyla açar ve
/// plan kendiliğinden hesaplanır. "Ev ekle" kartı aramayı kayıt kipinde açar; seçilen yer ev olarak kaydedilir ve
/// kartı Hedefler'i açar. Başlatılan plan "Son planlar"da görünür; karta dokunmak planı yeniden hesaplar, üç nokta
/// menüsünden listeden kaldırılır. Planlar iki sekmededir (Kayıtlı planlar, Son planlar). Her adımda ekran görüntüsü
/// eklenir.
///
/// Konum Antalya'dadır; plan ve kayıt fixture backend'den gelir (Antalya → Gaziantep).
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`);
/// test `-parallel-testing-enabled NO` ile koşulur.
final class SavedPlansPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let placeholder = "Nereye gitmek istiyorsun?"

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture", "-onsarjRouteEstimator",
            "fixture", "-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered",
        ]
    }

    @MainActor
    func testSaveRenameOpenAndDelete() {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))

        savePlan(named: "Doğu turu")
        closeDestinations()

        openSaved()
        let card = app.descendants(matching: .any).matching(identifier: "savedPlans.card").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("Doğu turu"))
        XCTAssertTrue(card.label.contains("Benim konumum"), "Başlangıç adı ad önerisiyle aynı")
        pause(1)
        attachScreenshot("3-kaydedilenler")

        rename(to: "Gaziantep yolu")

        card.tap()
        XCTAssertTrue(app.staticTexts["Önerilen"].waitForExistence(timeout: 15), "Plan kendiliğinden hesaplanır")
        XCTAssertTrue(app.buttons["Sürüş"].exists)
        pause(1)
        attachScreenshot("5-plan-yeniden-hesaplandi")
        closeDestinations()

        openSaved()
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        openMenu("savedPlans.more")
        app.buttons["savedPlans.menu.delete"].tap()
        XCTAssertTrue(app.staticTexts["Plan silinsin mi?"].waitForExistence(timeout: 5))
        attachScreenshot("6-silme-onayi")
        app.buttons.matching(identifier: "Sil").allElementsBoundByIndex.last?.tap()
        XCTAssertTrue(app.staticTexts["Kayıtlı plan yok"].waitForExistence(timeout: 5))
        pause(1)
        attachScreenshot("7-silindi")
    }

    @MainActor
    func testRecentPlanOpenAndRemove() {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))

        planToGaziantep()
        XCTAssertTrue(app.staticTexts["Önerilen"].waitForExistence(timeout: 15))
        closeDestinations()

        openSaved()
        openRecentTab()
        let card = app.descendants(matching: .any).matching(identifier: "recentPlans.card").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("Gaziantep"))
        XCTAssertTrue(card.label.contains("Benim konumum"))
        if !card.isHittable { app.swipeUp() }
        pause(1)
        attachScreenshot("r1-son-planlar")

        card.tap()
        XCTAssertTrue(app.staticTexts["Önerilen"].waitForExistence(timeout: 15), "Plan yeniden hesaplanır")
        pause(1)
        attachScreenshot("r2-son-plan-hesaplandi")
        closeDestinations()

        openSaved()
        openRecentTab()
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        if !card.isHittable { app.swipeUp() }
        XCTAssertEqual(
            app.descendants(matching: .any).matching(identifier: "recentPlans.card").count, 1,
            "Aynı noktalı plan tek satır")
        openMenu("recentPlans.more")
        attachScreenshot("r3-son-plan-menusu")
        app.buttons["recentPlans.menu.remove"].tap()
        XCTAssertTrue(app.staticTexts["Başlattığınız planlar burada görünür."].waitForExistence(timeout: 5))
        pause(1)
        attachScreenshot("r4-listeden-kaldirildi")
    }

    @MainActor
    func testAddHomeAndOpen() {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))

        openSaved()
        let home = app.buttons["savedPlaces.home"]
        XCTAssertTrue(home.waitForExistence(timeout: 5))
        XCTAssertTrue(home.label.contains("Ev ekle"))
        pause(1)
        attachScreenshot("p1-kaydedilenler-bos")
        home.tap()
        XCTAssertTrue(app.staticTexts["Ev konumunu seç"].waitForExistence(timeout: 5))
        app.typeText("Gaziantep")
        let gaziantep = app.buttons["Gaziantep, Türkiye"]
        XCTAssertTrue(gaziantep.waitForExistence(timeout: 5))
        attachScreenshot("p2-ev-secimi")
        gaziantep.tap()

        XCTAssertTrue(app.staticTexts["Yer kaydedildi."].waitForExistence(timeout: 10))
        XCTAssertTrue(home.waitForExistence(timeout: 5))
        XCTAssertTrue(home.label.contains("Gaziantep"))
        pause(1)
        attachScreenshot("p3-ev-kaydedildi")

        openMenu("savedPlaces.home.more")
        attachScreenshot("p4-yer-menusu")
        app.buttons["savedPlaces.menu.route"].tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10), "Ev kartı rota açar")
        pause(1)
        attachScreenshot("p5-eve-rota")
    }

    /// Kayıtlı yerler satırı ve plan sekmeleri: üç yer kaydedilince üçüncü kart yarım görünür (satır kaydırılabilir);
    /// açılışta "Kayıtlı planlar" seçilidir, "Son planlar"a geçince başlatılan plan görünür.
    @MainActor
    func testPlaceRowAndPlanTabs() {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))

        savePlan(named: "Doğu turu")
        closeDestinations()

        openSaved()
        savePlace(from: app.buttons["savedPlaces.home"], query: "Gaziantep", result: "Gaziantep, Türkiye")
        savePlace(from: app.buttons["savedPlaces.work"], query: "Karaman", result: "Karaman, Türkiye")
        savePlace(from: app.buttons["savedPlaces.add"], query: "İzmir", result: "İzmir, Türkiye")

        let tabs = app.descendants(matching: .any).matching(identifier: "savedItems.planTabs").firstMatch
        XCTAssertTrue(tabs.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Kayıtlı planlar"].isSelected, "Açılışta kayıtlı planlar seçili")
        let saved = app.descendants(matching: .any).matching(identifier: "savedPlans.card").firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: 5))
        let place = app.buttons["savedPlaces.place"].firstMatch
        XCTAssertTrue(place.exists)
        XCTAssertGreaterThan(place.frame.maxX, app.frame.maxX, "Üçüncü kart ekranın kenarında kesik")
        XCTAssertLessThan(place.frame.minX, app.frame.maxX)
        pause(1)
        attachScreenshot("t1-kayitli-planlar")

        openRecentTab()
        XCTAssertTrue(app.buttons["Son planlar"].isSelected)
        let recent = app.descendants(matching: .any).matching(identifier: "recentPlans.card").firstMatch
        XCTAssertTrue(recent.waitForExistence(timeout: 5))
        XCTAssertFalse(saved.exists, "Kayıtlı planlar gizlenir")
        pause(1)
        attachScreenshot("t2-son-planlar")
    }

    /// Kayıtlı yer kartı ya da "Yer ekle" → arama → sonuç; yer kaydedilir.
    @MainActor
    private func savePlace(from button: XCUIElement, query: String, result: String) {
        XCTAssertTrue(button.waitForExistence(timeout: 5))
        button.tap()
        app.typeText(query)
        let row = app.buttons[result]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.staticTexts["Yer kaydedildi."].waitForExistence(timeout: 10))
        pause(1)
    }

    @MainActor
    private func openRecentTab() {
        let tab = app.buttons["Son planlar"]
        XCTAssertTrue(tab.waitForExistence(timeout: 5))
        tab.tap()
    }

    /// Kartın üç noktası: gruplanmış seçenekler menüsü açılır.
    @MainActor
    private func openMenu(_ identifier: String) {
        let more = app.buttons[identifier].firstMatch
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        more.tap()
        let delete = app.buttons
            .matching(NSPredicate(format: "identifier ENDSWITH 'menu.delete' OR identifier ENDSWITH 'menu.remove'"))
            .firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        pause(1)
    }

    /// Arama → Gaziantep → Plan.
    @MainActor
    private func planToGaziantep() {
        app.buttons[placeholder].tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5))
        app.textFields[placeholder].tap()
        app.typeText("Gaziantep")
        let gaziantep = app.buttons["Gaziantep, Türkiye"]
        XCTAssertTrue(gaziantep.waitForExistence(timeout: 5))
        gaziantep.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        app.buttons["Plan"].tap()
    }

    /// Plan; ilk kartın yer imi → ad → Kaydet.
    @MainActor
    private func savePlan(named name: String) {
        planToGaziantep()
        let save = app.buttons.matching(identifier: "routePlanning.save").firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        save.tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        pause(1)
        attachScreenshot("1-ad-modali")
        field.typeText(name)
        app.buttons["Kaydet"].tap()
        XCTAssertTrue(app.staticTexts["Plan kaydedildi."].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Kaydedilenler'de bulabilirsin."].exists, "Bildirimin açıklama satırı")
        XCTAssertEqual(save.label, "Kaydedildi")
        attachScreenshot("2-kaydedildi")
    }

    @MainActor
    private func rename(to name: String) {
        openMenu("savedPlans.more")
        attachScreenshot("4a-plan-menusu")
        app.buttons["savedPlans.menu.rename"].tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText(name)
        app.buttons["Kaydet"].tap()
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Plan adı değişti."].waitForExistence(timeout: 5))
        pause(1)
        attachScreenshot("4-yeniden-adlandirildi")
    }

    @MainActor
    private func openSaved() {
        let saved = app.buttons["Kaydedilenler"]
        XCTAssertTrue(saved.waitForExistence(timeout: 10))
        saved.tap()
        XCTAssertTrue(app.staticTexts["Kaydedilenler"].waitForExistence(timeout: 5))
    }

    /// Hedefler'i kapatır: plan sonucundaysa önce geri, sonra Hedefler'in geri oku.
    @MainActor
    private func closeDestinations() {
        while !app.staticTexts["Hedefler"].exists, app.buttons["Geri"].exists {
            app.buttons["Geri"].firstMatch.tap()
            pause(1)
        }
        app.buttons["Geri"].firstMatch.tap()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 10))
    }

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
