import CoreLocation
import XCTest

/// Ana sayfadaki harita düğmelerinin yerleşimi: sağ üstte menü; sağ kenarda şimşek ve hemen altında konumuma dön
/// (alt sayfayla birlikte kayar); haritada yer imi düğmesi yok. Mapbox'ın bilgi düğmesi sol kenarda, konumuma dön
/// ile aynı yükseklikte ve iki kademede de onunla birlikte kayar (logo sol altta, sayfanın arkasında). Orta ve küçük
/// kademede ekran görüntüsü eklenir.
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`).
/// Koyu tema için test, simülatör koyu görünüme alınarak yeniden koşulur (`xcrun simctl ui <cihaz> appearance
/// dark`); `XCUIDevice.appearance` uygulamaya yansımıyor.
final class HomeMapButtonsPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let location = CLLocation(latitude: 36.8849, longitude: 30.7046)
    /// `Spacing.screenMargin`, `Spacing.sm`.
    private let screenMargin: CGFloat = 20
    private let buttonSpacing: CGFloat = 8
    private let tolerance: CGFloat = 1

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture"]
        // Karşılama seçimi yapılmış sayılır (K-30).
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
    }

    @MainActor
    func testButtonsAndAttributionInBothDetents() {
        XCUIDevice.shared.location = XCUILocation(location: location)
        app.launch()

        let menu = app.buttons["Menü"]
        let nearby = app.buttons["Yakındaki şarj istasyonları"]
        let recenter = app.buttons["Konumuma dön"]
        let attribution = app.buttons["About this map"]
        XCTAssertTrue(menu.waitForExistence(timeout: 15))
        XCTAssertTrue(nearby.exists)
        XCTAssertTrue(recenter.exists)
        XCTAssertTrue(attribution.waitForExistence(timeout: 5), "Mapbox bilgi düğmesi yok")
        XCTAssertFalse(app.buttons["Kayıtlı yerler"].exists, "Haritada yer imi düğmesi kalmamalı")
        pause(3)
        attachScreenshot("1-orta-kademe")

        let window = app.windows.firstMatch.frame
        // Menü sağ üstte; şimşek ve konum aynı sağ kenarda, şimşek konumun hemen üstünde.
        XCTAssertEqual(menu.frame.maxX, window.maxX - screenMargin, accuracy: tolerance)
        XCTAssertLessThan(menu.frame.minY, window.height / 4)
        XCTAssertEqual(nearby.frame.maxX, menu.frame.maxX, accuracy: tolerance)
        XCTAssertEqual(recenter.frame.maxX, menu.frame.maxX, accuracy: tolerance)
        XCTAssertEqual(recenter.frame.minY - nearby.frame.maxY, buttonSpacing, accuracy: tolerance)
        // Bilgi düğmesi sol kenarda, konumuma dön ile aynı yükseklikte.
        XCTAssertEqual(attribution.frame.minX, window.minX + screenMargin, accuracy: tolerance)
        XCTAssertEqual(attribution.frame.midY, recenter.frame.midY, accuracy: tolerance)
        XCTAssertTrue(attribution.isHittable)

        let recenterMediumY = recenter.frame.minY
        collapseSheet()
        XCTAssertEqual(app.otherElements["Arama paneli"].value as? String, "Küçük")
        pause(2)
        attachScreenshot("2-kucuk-kademe")

        // Butonlar ve bilgi düğmesi sayfayla aşağı iner, aynı hizada kalır.
        XCTAssertGreaterThan(recenter.frame.minY, recenterMediumY)
        XCTAssertEqual(recenter.frame.minY - nearby.frame.maxY, buttonSpacing, accuracy: tolerance)
        XCTAssertEqual(attribution.frame.midY, recenter.frame.midY, accuracy: tolerance)
        XCTAssertTrue(attribution.isHittable)
    }

    /// Sayfayı sürükleme göstergesinden ekranın altına çeker.
    @MainActor
    private func collapseSheet() {
        let handle = app.otherElements["Arama paneli"]
        XCTAssertTrue(handle.exists)
        let bottom = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98))
        handle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: bottom, withVelocity: .fast, thenHoldForDuration: 0)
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
