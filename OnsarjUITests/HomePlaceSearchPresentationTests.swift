import CoreLocation
import XCTest

/// Ana sayfada yer türü araması haritada (Adım 144): kategori kartına ya da aramadaki kategoriye dokununca yerler
/// liste olarak değil haritada pin ve adla gösterilir. Alt sayfa küçük kademeye iner, butonların üstünde aramanın
/// etiketi ("Camiler ×") durur; "×" aramayı kaldırır. Pine dokununca yerin kartı açılır; Hedefler açılınca arama
/// kalkar. Görünen bölgede yer yoksa etiket "Bu bölgede bulunamadı" der.
/// Yerler fixture'tan gelir (`-onsarjBackend fixture`; eczane boş döner). Her adımda ekran görüntüsü eklenir.
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`).
final class HomePlaceSearchPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let location = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private var chip: XCUIElement { app.otherElements["mapSearch"] }

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture"]
        // Karşılama seçimi yapılmış sayılır (K-30).
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
        XCUIDevice.shared.location = XCUILocation(location: location)
        app.launch()
    }

    /// Kategori kartı → pinler haritada, sayfa küçük kademede, etiket görünür; "×" etiketi kaldırır.
    @MainActor
    func testCategoryCardShowsPlacesOnMap() {
        let mosques = app.buttons["Camiler"]
        XCTAssertTrue(mosques.waitForExistence(timeout: 15))
        mosques.tap()
        XCTAssertTrue(chip.waitForExistence(timeout: 5), "Arama etiketi görünmeli")
        XCTAssertTrue(chip.staticTexts["Camiler"].exists)
        XCTAssertEqual(app.otherElements["Arama paneli"].value as? String, "Küçük", "Sayfa küçük kademeye inmeli")
        XCTAssertFalse(app.staticTexts["Yakındaki camiler"].exists, "Liste açılmamalı")
        pause(3)
        attachScreenshot("1-camiler-haritada")

        app.buttons["mapSearch.clear"].tap()
        XCTAssertTrue(chip.waitForNonExistence(timeout: 3), "× aramayı kaldırmalı")
    }

    /// Aramadaki kategori → arama kapanır, yerler haritada; eczane boş döner, etiket boş durumu söyler.
    @MainActor
    func testSearchCategoryShowsPlacesOnMap() {
        openSearchCategory("restaurant")
        XCTAssertTrue(chip.waitForExistence(timeout: 5), "Arama etiketi görünmeli")
        XCTAssertTrue(chip.staticTexts["Restoranlar"].exists)
        pause(3)
        attachScreenshot("1-restoranlar-haritada")

        openSearchCategory("pharmacy")
        XCTAssertTrue(
            chip.staticTexts["Eczaneler"].waitForExistence(timeout: 5), "Yeni kategori öncekinin yerine geçmeli")
        XCTAssertTrue(app.staticTexts["Bu bölgede bulunamadı"].waitForExistence(timeout: 5), "Boş durum görünmeli")
        attachScreenshot("2-bos-durum")
    }

    /// Pine dokununca yerin kartı açılır; kart kapanınca pinler ve etiket kalır. "Yol tarifi al" Hedefler'i açar ve
    /// arama kalkar. Pin, iPhone 17'de fixture'ın ilk yerinin ("Örnek Camii") ad etiketine dokunularak seçilir:
    /// harita pinleri erişilebilirlik öğesi değildir (stil katmanı, CLAUDE.md 5.4).
    @MainActor
    func testPinOpensPlaceCardAndDirectionsClearSearch() {
        let mosques = app.buttons["Camiler"]
        XCTAssertTrue(mosques.waitForExistence(timeout: 15))
        mosques.tap()
        XCTAssertTrue(chip.waitForExistence(timeout: 5))
        pause(3)
        let firstPlaceLabel = app.coordinate(withNormalizedOffset: CGVector(dx: 0.37, dy: 0.287))
        firstPlaceLabel.tap()
        XCTAssertTrue(app.staticTexts["Örnek Camii"].waitForExistence(timeout: 5), "Yerin kartı açılmalı")
        pause(2)
        attachScreenshot("2-yer-karti")
        app.buttons["Kapat"].firstMatch.tap()
        XCTAssertTrue(chip.waitForExistence(timeout: 5), "Kart kapanınca etiket ve pinler kalmalı")

        firstPlaceLabel.tap()
        let directions = app.buttons["Yol tarifi al"]
        XCTAssertTrue(directions.waitForExistence(timeout: 5))
        directions.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        app.buttons["Geri"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForNonExistence(timeout: 5))
        pause(2)
        XCTAssertFalse(chip.exists, "Hedefler açılınca arama kalkmalı")
    }

    @MainActor
    private func openSearchCategory(_ category: String) {
        let search = app.buttons["Nereye gitmek istiyorsun?"]
        XCTAssertTrue(search.waitForExistence(timeout: 15))
        search.tap()
        let card = app.buttons["search.category.\(category)"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertFalse(app.keyboards.firstMatch.exists, "Klavye kendiliğinden açılmamalı")
        card.tap()
        XCTAssertTrue(app.textFields["Nereye gitmek istiyorsun?"].waitForNonExistence(timeout: 5))
    }

    @MainActor
    private func pause(_ seconds: TimeInterval) {
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "bekle")], timeout: seconds)
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
