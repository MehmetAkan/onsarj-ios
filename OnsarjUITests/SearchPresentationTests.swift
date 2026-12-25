import CoreLocation
import XCTest

/// Arama sayfasının sunumu (K-25): ana haritadaki arama alanından açılır, alan odaklanır, X ile ve
/// aşağı çekerek kapanır; bir sonuç seçilince Hedefler açılır (K-29). Yer araması ve tahmini rota fixture'tan
/// (`-onsarjBackend fixture`, `-onsarjRouteEstimator fixture`): test internete bağlı kalmaz. Her adımda ekran
/// görüntüsü eklenir; sunumun iOS sürümleri arasındaki görünümü bu görüntülerle karşılaştırılır (CLAUDE.md 2.9).
final class SearchPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let placeholder = "Nereye gitmek istiyorsun?"
    /// "Ara" kapsülü; klavyenin "Ara" tuşu da aynı etiketi taşıdığı için kimlikle bulunur.
    private var submitButton: XCUIElement { app.buttons["search.submitButton"] }

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture",
            "-onsarjRouteEstimator", "fixture",
        ]
        // Karşılama seçimi yapılmış sayılır (K-30).
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
        // Son arananlar her testte boş başlar; önceki koşudan kalan kayıt görüntüyü değiştirmez.
        app.launchArguments += ["-onsarjResetSearchHistory", "YES"]
        app.launch()
    }

    @MainActor
    func testOpensFocusedAndClosesWithCloseButton() {
        openSearch()
        attachScreenshot("1-baslangic")

        app.typeText("Gazi")
        XCTAssertTrue(submitButton.waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Gaziantep, Türkiye"].waitForExistence(timeout: 3))
        attachScreenshot("2-yazma")

        app.buttons["Metni temizle"].tap()
        XCTAssertTrue(app.buttons["Kapat"].waitForExistence(timeout: 3))
        XCTAssertTrue(submitButton.waitForNonExistence(timeout: 3))

        app.buttons["Kapat"].tap()
        XCTAssertTrue(searchField.waitForNonExistence(timeout: 3))
        attachScreenshot("3-kapandi")
    }

    /// Arama → "Gazi" → "Gaziantep, Türkiye" → Hedefler (hedef Gaziantep).
    @MainActor
    func testResultOpensDestinations() {
        openSearch()
        app.typeText("Gazi")
        let gaziantep = app.buttons["Gaziantep, Türkiye"]
        XCTAssertTrue(gaziantep.waitForExistence(timeout: 5))
        attachScreenshot("1-sonuc")

        gaziantep.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        XCTAssertTrue(searchField.waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Hedef: Gaziantep"].waitForExistence(timeout: 5))
        attachScreenshot("2-hedefler")
    }

    @MainActor
    func testClosesWithSwipeDown() {
        openSearch()
        // Klavye açıkken sayfayı üst kenarından aşağı çeker.
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))
        let bottom = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95))
        top.press(forDuration: 0.1, thenDragTo: bottom, withVelocity: .fast, thenHoldForDuration: 0)
        XCTAssertTrue(searchField.waitForNonExistence(timeout: 3))
    }

    /// Başlangıç: kayıtlı yer kartları (önce boş, sonra ev ve iş kaydedilmiş), sekmeler, yer türleri. Yer türüne
    /// dokununca arama kapanır ve yakındaki yerler listesi açılır.
    @MainActor
    func testStartShowsSavedPlacesAndCategories() {
        openSearch()
        app.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Kategoriler"].exists)
        attachScreenshot("1-kayitsiz")
        XCTAssertTrue(app.staticTexts["Henüz arama yok"].exists)

        save("Ev ekle", title: "Ev konumunu seç", query: "Karaman", result: "Karaman, Türkiye")
        save("İş ekle", title: "İş konumunu seç", query: "Gaziantep", result: "Gaziantep, Türkiye")
        XCTAssertTrue(app.buttons["Ev"].waitForExistence(timeout: 5), "Kayıtlı ev kartlarda görünmeli")
        XCTAssertTrue(app.buttons["İş"].exists)
        XCTAssertTrue(app.staticTexts["Yer kaydedildi."].waitForNonExistence(timeout: 10))
        attachScreenshot("2-kayitli")

        app.buttons["search.category.restaurant"].tap()
        XCTAssertTrue(searchField.waitForNonExistence(timeout: 5))
        let places = app.staticTexts["Yakındaki restoranlar"]
        XCTAssertTrue(places.waitForExistence(timeout: 10), "Yakındaki yerler açılmalı")
        attachScreenshot("3-yakindaki-yerler")
    }

    /// Tasarım görüntüsü, dolu hal: ev, iş ve bir yer kayıtlı. "Son arananlar" gerçek akışla dolar: aramada seçilen
    /// bir yer ve yakındaki istasyonlar listesinden açılan üç istasyon (en son açılan en üstte, ağ logosuyla).
    @MainActor
    func testStartFilledDesign() {
        app.terminate()
        XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: 36.8969, longitude: 30.7133))
        app.launch()
        pickPlace(query: "Gaziantep", result: "Gaziantep, Türkiye")
        openStations(["Voltrun Muratpaşa Ermenek", "Eşarj Muratpaşa Işıklar", "ZES Muratpaşa Kaleiçi Otopark"])
        let saved = app.buttons["Kaydedilenler"]
        XCTAssertTrue(saved.waitForExistence(timeout: 15))
        saved.tap()
        app.buttons["savedPlaces.add"].tap()
        XCTAssertTrue(app.staticTexts["Kaydedilecek yeri seç"].waitForExistence(timeout: 5))
        app.typeText("Raw")
        let raw = app.buttons["Raw Coffe, Konyaaltı, Antalya, Türkiye"]
        XCTAssertTrue(raw.waitForExistence(timeout: 5))
        raw.tap()
        XCTAssertTrue(app.staticTexts["Kaydedilecek yeri seç"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Yer kaydedildi."].waitForNonExistence(timeout: 10))
        app.buttons["Kapat"].firstMatch.tap()
        XCTAssertTrue(app.buttons["savedPlaces.add"].waitForNonExistence(timeout: 5))

        openSearch()
        app.typeText("\n")
        save("Ev ekle", title: "Ev konumunu seç", query: "Karaman", result: "Karaman, Türkiye")
        save("İş ekle", title: "İş konumunu seç", query: "Gaziantep", result: "Gaziantep, Türkiye")
        XCTAssertTrue(app.staticTexts["Yer kaydedildi."].waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Raw Coffe"].exists, "Kayıtlı yer kapsüllerde görünmeli")
        let recent = app.staticTexts.matching(NSPredicate(format: "label == %@", "ZES Muratpaşa Kaleiçi Otopark"))
        XCTAssertTrue(recent.firstMatch.waitForExistence(timeout: 5), "Açılan istasyon son arananlarda olmalı")
        attachScreenshot("tasarim-dolu")
    }

    /// Yakındaki istasyonlar listesinden sırayla istasyon detayı açar; her açılan istasyon "Son arananlar"a yazılır.
    @MainActor
    private func openStations(_ names: [String]) {
        let nearby = app.buttons["Yakındaki şarj istasyonları"]
        XCTAssertTrue(nearby.waitForExistence(timeout: 15))
        nearby.tap()
        for name in names {
            let card = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", ", \(name),")).firstMatch
            XCTAssertTrue(card.waitForExistence(timeout: 10), "\(name) listede yok")
            var swipes = 0
            while !card.isHittable && swipes < 6 {
                app.swipeUp()
                swipes += 1
            }
            card.tap()
            let favorite = app.buttons["stationDetail.favorite"]
            XCTAssertTrue(favorite.waitForExistence(timeout: 10))
            app.buttons["Geri"].firstMatch.tap()
            XCTAssertTrue(favorite.waitForNonExistence(timeout: 5))
        }
        app.buttons["Kapat"].firstMatch.tap()
        XCTAssertTrue(nearby.waitForExistence(timeout: 5))
    }

    /// Aramada yer seçer; Hedefler açılır, geri ile kapatılır. Seçilen yer "Son arananlar"a yazılır.
    @MainActor
    private func pickPlace(query: String, result: String) {
        openSearch()
        app.typeText(query)
        let row = app.buttons[result]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        app.buttons["Geri"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForNonExistence(timeout: 5))
    }

    /// "… ekle" kartından yer kaydeder; kaydetme sayfası kapanana kadar bekler.
    @MainActor
    private func save(_ tile: String, title: String, query: String, result: String) {
        app.buttons[tile].tap()
        XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 5))
        app.typeText(query)
        let row = app.buttons[result]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.staticTexts[title].waitForNonExistence(timeout: 10), "Kaydetme sayfası kapanmalı")
        if app.keyboards.firstMatch.exists { app.typeText("\n") }
    }

    private var searchField: XCUIElement {
        app.textFields[placeholder]
    }

    @MainActor
    private func openSearch() {
        let homeSearch = app.buttons[placeholder]
        XCTAssertTrue(homeSearch.waitForExistence(timeout: 15))
        homeSearch.tap()
        XCTAssertTrue(searchField.waitForExistence(timeout: 5))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "Klavye açılmadı")
        XCTAssertTrue((searchField.value(forKey: "hasKeyboardFocus") as? Bool) ?? false, "Alan odaklı değil")
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
