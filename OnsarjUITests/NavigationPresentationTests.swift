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
/// Alt menü (`testMenuOpensSettings`): harita düğmeleriyle birlikte görünür; Ayarlar navigasyonun üstünde açılır.
/// Kaydedilenler'den seçilen yer "Uğra" ile öneri kartına varır (`testSavedPlaceAddStop`). Aramada seçilen yer de aynı
/// yer kartında açılır (`testSearchOpensPlaceCard`); aramadaki kategori rotanın önündeki yerleri haritada gösterir
/// (`testSearchCategoryShowsResultsOnMap`). Şarj şeridi kalan şarj duraklarını kaydırmalı kartlarla gösterir;
/// harita seçili durağa odaklanır, X şeridi kapatıp kamerayı takibe döndürür (`testChargingStopsFocus`). "Buraya" yeni
/// hedefe plan önerir; "Uygula" ile navigasyon yeni yolculukla sürer (`testGoHereSwitchesDestination`).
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
            XCTAssertTrue(app.staticTexts["navigation.remainingTime"].exists, "Kalan süre ortada görünmeli")
            XCTAssertTrue(app.otherElements["navigation.progress"].exists, "Yolculuk çubuğu görünmeli")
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

        revealControls(on: map)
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

    /// Alt menü: harita düğmeleriyle birlikte görünür; Ayarlar navigasyonun üstünde açılır. Sesli yönlendirme
    /// kapanınca ses düzeyi gizlenir, açılınca geri gelir. Sayfa X ile kapanır, navigasyon sürer.
    @MainActor
    func testMenuOpensSettings() throws {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        openPlanResult()
        app.buttons["Sürüş"].tap()
        let end = app.buttons["navigation.end"]
        guard end.waitForExistence(timeout: 30) else {
            throw XCTSkip("Rota alınamadı (simülatörün internet bağlantısı gerekir)")
        }
        let settings = app.buttons["navigation.menu.settings"]
        pause(3)
        XCTAssertFalse(settings.exists, "Menü başta gizli olmalı")

        app.otherElements["onsarj.navigationMap"].tap()
        XCTAssertTrue(settings.waitForExistence(timeout: 3), "Dokununca menü görünmeli")
        attachScreenshot("1-menu")
        settings.tap()
        XCTAssertTrue(app.staticTexts["Navigasyon ayarları"].waitForExistence(timeout: 5))
        let voice = app.switches["Sesli yönlendirme"]
        let high = app.buttons["Yüksek"]
        XCTAssertTrue(voice.exists)
        // Önceki bir çalıştırma sesi kapalı bırakmış olabilir (tercih cihazda saklanır).
        if voice.value as? String == "0" { toggle(voice) }
        XCTAssertTrue(high.waitForExistence(timeout: 3), "Ses açıkken düzey görünmeli")
        XCTAssertTrue(app.staticTexts["Tema"].exists)
        attachScreenshot("2-ayarlar")

        toggle(voice)
        waitForDisappearance(of: high, timeout: 3, "Ses kapalıyken düzey gizlenmeli")
        pause(1)
        attachScreenshot("3-ses-kapali")
        toggle(voice)
        XCTAssertTrue(high.waitForExistence(timeout: 3), "Ses açılınca düzey geri gelmeli")

        app.buttons["Kapat"].firstMatch.tap()
        waitForDisappearance(of: app.staticTexts["Navigasyon ayarları"], timeout: 5, "Sayfa kapanmalı")
        XCTAssertTrue(end.exists, "Navigasyon sürmeli")
        attachScreenshot("4-navigasyon-suruyor")
    }

    /// Kaydedilenler (alt menü): yalnızca yerler. Ev eklenir (Karaman), seçilince sayfa kapanır ve yer kartı açılır.
    /// "Uğra" yeni planı öneri kartında sunar; "Şimdiki planla devam" ile plan değişmeden navigasyon sürer.
    @MainActor
    func testSavedPlaceAddStop() throws {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        openPlanResult()
        app.buttons["Sürüş"].tap()
        let end = app.buttons["navigation.end"]
        guard end.waitForExistence(timeout: 30) else {
            throw XCTSkip("Rota alınamadı (simülatörün internet bağlantısı gerekir)")
        }
        app.otherElements["onsarj.navigationMap"].tap()
        let saved = app.buttons["navigation.menu.saved"]
        XCTAssertTrue(saved.waitForExistence(timeout: 3))
        saved.tap()
        let home = app.buttons["savedPlaces.home"]
        XCTAssertTrue(home.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Kayıtlı planlar"].exists, "Navigasyonda tam Kaydedilenler sayfası açılmalı")
        home.tap()
        XCTAssertTrue(app.staticTexts["Ev konumunu seç"].waitForExistence(timeout: 5))
        app.typeText("Karaman")
        let karaman = app.buttons["Karaman, Türkiye"]
        XCTAssertTrue(karaman.waitForExistence(timeout: 5))
        karaman.tap()
        XCTAssertTrue(app.staticTexts["Yer kaydedildi."].waitForExistence(timeout: 10))
        pause(1)
        attachScreenshot("1-kaydedilenler")

        app.buttons["savedPlaces.home"].tap()
        let addStop = app.buttons["navigation.place.addStop"]
        XCTAssertTrue(addStop.waitForExistence(timeout: 5), "Yer kartı açılmalı")
        pause(1)
        attachScreenshot("2-yer-karti")
        addStop.tap()
        pause(3)
        attachScreenshot("3-hesap")
        let keep = app.buttons["navigation.replan.keep"]
        XCTAssertTrue(keep.waitForExistence(timeout: 30), "Yeni plan öneri olarak sunulmalı")
        pause(1)
        attachScreenshot("4-oneri")
        keep.tap()
        XCTAssertTrue(app.staticTexts["navigation.remainingTime"].waitForExistence(timeout: 5))
        XCTAssertTrue(end.exists, "Navigasyon mevcut planla sürmeli")
    }

    @MainActor
    func testSearchOpensPlaceCard() throws {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        openPlanResult()
        app.buttons["Sürüş"].tap()
        let end = app.buttons["navigation.end"]
        guard end.waitForExistence(timeout: 30) else {
            throw XCTSkip("Rota alınamadı (simülatörün internet bağlantısı gerekir)")
        }
        revealControls(on: app.otherElements["onsarj.navigationMap"])
        let search = app.buttons["navigation.menu.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 3))
        search.tap()
        let field = app.textFields[placeholder]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertFalse(app.keyboards.firstMatch.exists, "Navigasyonda klavye kendiliğinden açılmamalı")
        field.tap()
        app.typeText("Karaman")
        let karaman = app.buttons["Karaman, Türkiye"]
        XCTAssertTrue(karaman.waitForExistence(timeout: 5))
        attachScreenshot("1-arama")
        karaman.tap()
        XCTAssertTrue(app.buttons["navigation.place.addStop"].waitForExistence(timeout: 10), "Yer kartı açılmalı")
        XCTAssertTrue(app.staticTexts["Karaman"].exists)
        pause(1)
        attachScreenshot("2-yer-karti")
        app.buttons["navigation.place.cancel"].tap()
        XCTAssertTrue(app.staticTexts["navigation.remainingTime"].waitForExistence(timeout: 5))
        XCTAssertTrue(end.exists, "Navigasyon sürmeli")
    }

    /// Arama ana sayfadakiyle aynı düzende açılır ("Kategoriler", "Son arananlar"; klavye kapalı); kategori (Restoran)
    /// rotanın önündeki yerleri haritada pinle gösterir; üstte kategori şeridi kalır, X aramayı kaldırıp takibe döner. Eczane fixture'ı boş döner: şerit "Rotanın önünde bulunamadı" der.
    @MainActor
    func testSearchCategoryShowsResultsOnMap() throws {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        openPlanResult()
        app.buttons["Sürüş"].tap()
        guard app.buttons["navigation.end"].waitForExistence(timeout: 30) else {
            throw XCTSkip("Rota alınamadı (simülatörün internet bağlantısı gerekir)")
        }
        searchCategory("restaurant", checkingStart: true)
        let chip = app.otherElements["mapSearch"]
        XCTAssertTrue(chip.waitForExistence(timeout: 5), "Kategori şeridi görünmeli")
        pause(3)
        attachScreenshot("1-kategori-haritada")
        app.buttons["mapSearch.clear"].tap()
        waitForDisappearance(of: chip, timeout: 3, "X aramayı kaldırmalı")
        searchCategory("pharmacy")
        XCTAssertTrue(app.staticTexts["Rotanın önünde bulunamadı"].waitForExistence(timeout: 5), "Boş durum görünmeli")
        attachScreenshot("2-bos-durum")
        app.buttons["mapSearch.clear"].tap()
        XCTAssertTrue(app.staticTexts["navigation.remainingTime"].waitForExistence(timeout: 5), "Navigasyon sürmeli")
    }

    @MainActor
    func testChargingStopsFocus() throws {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        openPlanResult()
        app.buttons["Sürüş"].tap()
        guard app.buttons["navigation.end"].waitForExistence(timeout: 30) else {
            throw XCTSkip("Rota alınamadı (simülatörün internet bağlantısı gerekir)")
        }
        app.otherElements["onsarj.navigationMap"].tap()
        let charging = app.buttons["navigation.menu.charging"]
        XCTAssertTrue(charging.waitForExistence(timeout: 3))
        charging.tap()
        let strip = app.otherElements["navigation.charging"]
        XCTAssertTrue(strip.waitForExistence(timeout: 5), "Şarj şeridi alt şeritte açılmalı")
        let cards = strip.descendants(matching: .any).matching(identifier: "navigation.charging.stop")
        XCTAssertGreaterThan(cards.count, 0, "Kalan şarj durakları kart olmalı")
        let recenter = app.buttons["navigation.recenter"]
        XCTAssertTrue(recenter.waitForExistence(timeout: 5), "Sıradaki durağa odaklanınca konuma dönüş görünmeli")
        pause(2)
        attachScreenshot("1-sarj-seridi")
        if cards.count > 1 {
            XCTAssertTrue(strip.staticTexts["1 / \(cards.count)"].exists, "Birden çok durakta sıra görünmeli")
            cards.firstMatch.swipeLeft()
            XCTAssertTrue(strip.staticTexts["2 / \(cards.count)"].waitForExistence(timeout: 3))
            pause(2)
            attachScreenshot("2-sonraki-durak")
        }
        app.buttons["navigation.charging.close"].tap()
        XCTAssertFalse(strip.waitForExistence(timeout: 2), "X şeridi kapatmalı")
        pause(6)
        XCTAssertFalse(recenter.exists, "Şerit kapanınca kamera takibe dönmeli")
    }

    @MainActor
    func testGoHereSwitchesDestination() throws {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        openPlanResult()
        app.buttons["Sürüş"].tap()
        let end = app.buttons["navigation.end"]
        guard end.waitForExistence(timeout: 30) else {
            throw XCTSkip("Rota alınamadı (simülatörün internet bağlantısı gerekir)")
        }
        revealControls(on: app.otherElements["onsarj.navigationMap"])
        let search = app.buttons["navigation.menu.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 3))
        search.tap()
        let field = app.textFields[placeholder]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertFalse(app.keyboards.firstMatch.exists, "Navigasyonda klavye kendiliğinden açılmamalı")
        field.tap()
        app.typeText("Karaman")
        let karaman = app.buttons["Karaman, Türkiye"]
        XCTAssertTrue(karaman.waitForExistence(timeout: 5))
        karaman.tap()
        let goHere = app.buttons["navigation.place.goHere"]
        XCTAssertTrue(goHere.waitForExistence(timeout: 10), "Yer kartında Buraya olmalı")
        pause(1)
        attachScreenshot("1-yer-karti")
        goHere.tap()
        let apply = app.buttons["navigation.replan.apply"]
        XCTAssertTrue(apply.waitForExistence(timeout: 30), "Yeni hedefin planı öneri olarak sunulmalı")
        pause(1)
        attachScreenshot("2-oneri")
        apply.tap()
        XCTAssertTrue(app.staticTexts["Yeni hedefe yönlendiriliyor"].waitForExistence(timeout: 30))
        XCTAssertTrue(end.waitForExistence(timeout: 30), "Navigasyon aynı yolculukla yeni hedefe sürmeli")
        pause(3)
        attachScreenshot("3-yeni-hedef")
    }

    /// Alt şerit en büyük yazı boyutunda (xxxLarge): süre, saat ve mesafe kesilmeden görünür. Sol düğme rotanın
    /// tamamını gösterir; takip bırakıldığı için konuma dönüş görünür ve takibe döndürür.
    @MainActor
    func testSummaryBarLargeTextAndRouteOverview() throws {
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"]
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        openPlanResult()
        app.buttons["Sürüş"].tap()
        guard app.buttons["navigation.end"].waitForExistence(timeout: 30) else {
            throw XCTSkip("Rota alınamadı (simülatörün internet bağlantısı gerekir)")
        }
        pause(3)
        XCTAssertTrue(app.staticTexts["navigation.remainingTime"].exists)
        attachScreenshot("1-buyuk-yazi")

        app.buttons["navigation.showRoute"].tap()
        let recenter = app.buttons["navigation.recenter"]
        XCTAssertTrue(recenter.waitForExistence(timeout: 3), "Rotanın tamamında konuma dönüş görünmeli")
        pause(2)
        attachScreenshot("2-rotanin-tamami")
        recenter.tap()
        waitForDisappearance(of: recenter, timeout: 8, "Takibe dönünce konuma dönüş kaybolmalı")
    }

    /// Anahtar satırında yalnızca sağdaki anahtar değeri değiştirir; satırın ortası etikettir.
    @MainActor
    private func toggle(_ row: XCUIElement) {
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
    }

    /// Haritanın boş bir yerine dokunur. Simgeli bir yere (otel, kafe…) denk gelinirse yer kartı açılır ve takip
    /// bırakılır; kart kapatılır, takibe dönülür ve başka bir noktada yeniden denenir.
    @MainActor
    private func revealControls(on map: XCUIElement) {
        let cancel = app.buttons["navigation.place.cancel"]
        for offset in [CGVector(dx: 0.5, dy: 0.5), CGVector(dx: 0.3, dy: 0.35), CGVector(dx: 0.7, dy: 0.6)] {
            map.coordinate(withNormalizedOffset: offset).tap()
            guard cancel.waitForExistence(timeout: 1) else { return }
            cancel.tap()
            app.buttons["navigation.recenter"].tap()
            waitForDisappearance(of: app.buttons["navigation.zoomIn"], timeout: 8, "Düğmeler yeniden kaybolmalı")
        }
        XCTFail("Haritada simgesiz bir yer bulunamadı")
    }

    @MainActor
    private func waitForDisappearance(of element: XCUIElement, timeout: TimeInterval, _ message: String) {
        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: element)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: timeout), .completed, message)
    }

    /// Alt menüden aramayı açar ve kategori düğmesine dokunur. `checkingStart` ise önce başlangıç düzeni denetlenir:
    /// bölüm başlıkları ve ana sayfa aramasında seçilen Gaziantep "Son arananlar"da; klavye kapalı.
    @MainActor
    private func searchCategory(_ category: String, checkingStart: Bool = false) {
        revealControls(on: app.otherElements["onsarj.navigationMap"])
        let search = app.buttons["navigation.menu.search"]
        XCTAssertTrue(search.waitForExistence(timeout: 3))
        search.tap()
        let chip = app.buttons["search.category.\(category)"]
        XCTAssertTrue(chip.waitForExistence(timeout: 5), "Arama kategorileri görünmeli")
        if checkingStart {
            XCTAssertTrue(app.staticTexts["Kategoriler"].exists)
            XCTAssertTrue(app.staticTexts["Son arananlar"].exists)
            XCTAssertTrue(app.staticTexts["Gaziantep"].exists, "Ana sayfada seçilen yer son arananlarda olmalı")
            XCTAssertFalse(app.keyboards.firstMatch.exists, "Navigasyonda klavye kendiliğinden açılmamalı")
            pause(1)
            attachScreenshot("0-arama-baslangic")
        }
        chip.tap()
    }

    /// Arama → Gaziantep → "Plan"; plan sonucu açılana kadar bekler.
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
