import CoreLocation
import XCTest

/// İstasyon detay sayfasının sunumu (2.9): istasyon yakındaki istasyonlar listesinden (şimşek) açılır; detay aynı
/// sistem sayfasında itilir ve harita o pine gider; geri ile listeye dönülüp başka bir istasyon açılınca sayfa o
/// istasyonla yenilenir; büyük kademeye çekilir; kapatılınca sayfa ve detay kalkar. Her adımda ekran görüntüsü eklenir.
///
/// İstasyonlar listede adlarıyla bulunur; haritaya koordinatla dokunulmaz (pin konumu yakınlaşmaya ve yüklemeye göre
/// değiştiği için kırılgandı). `dense` senaryosunda 85 m arayla duran iki ZES istasyonu (`st_dense_0745`,
/// `st_dense_0313`) kullanılır; konum ikisinin ~480 m güneyindedir. Büyük kademeye sürükleme, ekran boyutuna göre
/// oranla verilir: orta kademedeki sayfanın üst kenarı (ekranın ~yarısı) ekranın üstüne çekilir.
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`);
/// test `-parallel-testing-enabled NO` ile koşulur.
final class StationDetailPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let location = CLLocation(latitude: 37.0345, longitude: 30.6104)

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture", "-onsarjStationScenario",
            "dense",
        ]
        // Karşılama seçimi yapılmış sayılır (K-30).
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
    }

    @MainActor
    func testOpensFromListUpdatesExpandsAndCloses() {
        XCUIDevice.shared.location = XCUILocation(location: location)
        app.launch()
        let nearby = app.buttons["Yakındaki şarj istasyonları"]
        XCTAssertTrue(nearby.waitForExistence(timeout: 15))
        pause(3)
        nearby.tap()
        XCTAssertTrue(app.staticTexts["Şarj istasyonları"].waitForExistence(timeout: 10))

        open("ZES 0745")
        XCTAssertTrue(app.staticTexts["ZES 0745"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Yol tarifi al"].firstMatch.waitForExistence(timeout: 10))
        pause(2)
        attachScreenshot("1-detay")

        // Listeye dönülüp diğer istasyon açılınca sayfa o istasyonla yenilenir.
        app.buttons["Geri"].tap()
        XCTAssertTrue(app.staticTexts["Şarj istasyonları"].waitForExistence(timeout: 5))
        open("ZES 0313")
        XCTAssertTrue(app.staticTexts["ZES 0313"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["ZES 0745"].exists)
        pause(2)
        attachScreenshot("2-baska-istasyon")

        // Sürükleme göstergesinden ekranın üstüne çekilir: büyük kademe.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.475))
            .press(
                forDuration: 0.2,
                thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)),
                withVelocity: .slow,
                thenHoldForDuration: 0.3
            )
        pause(2)
        attachScreenshot("3-buyuk")

        app.buttons["Kapat"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["ZES 0313"].waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Şarj istasyonları"].exists)
        pause(2)
        attachScreenshot("4-kapandi")
    }

    /// Listedeki, adı verilen istasyonun kartına dokunur; kart görünmüyorsa listeyi kaydırır.
    @MainActor
    private func open(_ name: String) {
        let card = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", ", \(name),")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "\(name) listede yok")
        var swipes = 0
        while !card.isHittable && swipes < 5 {
            app.swipeUp()
            swipes += 1
        }
        card.tap()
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
