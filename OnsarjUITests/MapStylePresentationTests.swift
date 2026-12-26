import CoreLocation
import XCTest

/// Harita türü ve sade gece haritası (Ayarlar → Ekran ve görünüm → Harita): seçim anında haritaya uygulanır ve
/// stil değişince istasyon pinleri, kümeler, seçili pin ve tahmini rota haritada kalır. Her adımda ekran görüntüsü
/// eklenir.
///
/// Harita stili ekran görüntüsündeki harita şeridinin renginden doğrulanır (`mapSample`): uydu görüntüsü Standart'ın
/// açık zemininden koyudur; sade gece haritası renksizdir (doygunluğu Standart'ın gece haritasından düşüktür).
/// Simülatör açık görünümde olmalıdır. Tercihler cihazda kalıcı olduğu için her test Standart, Sistem ve sade gece
/// kapalı ile başlar ve biter.
///
/// `dense` senaryosu kullanılır; konum iki ZES istasyonunun (`st_dense_0745`, `st_dense_0313`) ~480 m güneyindedir,
/// harita sokak düzeyinde pinleri gösterir. Tahmini rota fixture'daki hazır geometriden gelir (Antalya → Gaziantep).
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`);
/// test `-parallel-testing-enabled NO` ile koşulur.
final class MapStylePresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let location = CLLocation(latitude: 37.0345, longitude: 30.6104)
    /// Haritanın ölçülen şeridi (normalleştirilmiş): üst butonların altı, alt sayfanın ve sağ butonların dışı.
    private let mapSample = CGRect(x: 0.05, y: 0.18, width: 0.6, height: 0.25)

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture", "-onsarjStationScenario",
            "dense",
            "-onsarjRouteEstimator", "fixture",
        ]
        // Karşılama seçimi yapılmış sayılır (K-30).
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
    }

    /// Menü → Ekran ve görünüm → Uydu → X (harita uydu) → menü → Standart → Koyu + Sade gece → X (renksiz gece).
    @MainActor
    func testSatelliteThenDarkSimplifiedNight() {
        launchAtHome()
        resetPreferences()
        let standardLight = measureMap("1-standart-acik")

        openDisplaySettings()
        app.buttons["Uydu"].tap()
        XCTAssertTrue(app.buttons["Uydu"].isSelected)
        XCTAssertTrue(app.staticTexts["Uydu haritasında kullanılamaz"].waitForExistence(timeout: 5))
        XCTAssertFalse(simplifiedNightSwitch.isEnabled, "Uydu seçiliyken sade gece anahtarı pasif olmalı")
        attachScreenshot("2-ayar-uydu")
        closeSettings()
        let satellite = measureMap("3-uydu")
        XCTAssertLessThan(satellite.luminance, standardLight.luminance - 0.15, "Uydu görüntüsü açık zeminden koyu")

        openDisplaySettings()
        app.buttons["Standart"].tap()
        XCTAssertTrue(app.staticTexts["Koyu temada renksiz ve binasız harita"].waitForExistence(timeout: 5))
        XCTAssertTrue(simplifiedNightSwitch.isEnabled)
        app.buttons["Koyu"].tap()
        closeSettings()
        let standardDark = measureMap("4-standart-koyu")

        openDisplaySettings()
        setSimplifiedNight(true)
        attachScreenshot("5-ayar-sade-gece")
        closeSettings()
        let simplifiedNight = measureMap("6-sade-gece")
        XCTAssertLessThan(simplifiedNight.saturation, standardDark.saturation / 4, "Sade gece haritası renksiz olmalı")

        resetPreferences()
        let restored = measureMap("7-geri-donus")
        XCTAssertEqual(restored.luminance, standardLight.luminance, accuracy: 0.05, "Standart açık haritaya dönülmeli")
    }

    /// Uyduya geçince stil yeniden yüklenir; pinler ve kümeler kalır, seçili pin ve tahmini rota yeni stilde çizilir.
    /// Ayarlar yalnızca ana sayfadan açıldığı için stil, sayfa açıkken (seçili pin, Hedefler) değişmez; bu yüzden
    /// seçim ve rota stil değiştikten sonra açılır.
    @MainActor
    func testStationLayersAndRouteOnSatellite() {
        launchAtHome()
        resetPreferences()
        openDisplaySettings()
        app.buttons["Uydu"].tap()
        closeSettings()
        measureMap("1-uydu-pinler")

        app.buttons["Yakındaki şarj istasyonları"].tap()
        let firstCard = app.buttons.matching(NSPredicate(format: "label CONTAINS 'kilovat'")).firstMatch
        XCTAssertTrue(firstCard.waitForExistence(timeout: 10))
        firstCard.tap()
        let directions = app.buttons["Yol tarifi al"].firstMatch
        XCTAssertTrue(directions.waitForExistence(timeout: 10))
        pause(3)
        attachScreenshot("2-uydu-secili-pin")

        app.buttons["Kapat"].firstMatch.tap()
        XCTAssertTrue(directions.waitForNonExistence(timeout: 5))

        let search = app.buttons["Nereye gitmek istiyorsun?"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        XCTAssertTrue(app.textFields["Nereye gitmek istiyorsun?"].waitForExistence(timeout: 5))
        app.textFields["Nereye gitmek istiyorsun?"].tap()
        app.typeText("Gaziantep")
        let gaziantep = app.buttons["Gaziantep, Türkiye"]
        XCTAssertTrue(gaziantep.waitForExistence(timeout: 5))
        gaziantep.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        pause(4)
        attachScreenshot("3-uydu-rota")
        app.buttons["Geri"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForNonExistence(timeout: 5))

        // Hedefler kapanınca kamera ülke düzeyinde kalır ve Antalya'daki istasyonlar kümelenir. Çok parmaklı hareket
        // iOS 26 ve sonrasında haritaya ulaşmadığı için uzaklaştırma yerine bu görünüm kullanılır; konum noktası
        // kümenin üstünden çekilir ki küme görünsün.
        XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: 35.17, longitude: 33.36))
        pause(3)
        attachScreenshot("4-uydu-kumeler")

        resetPreferences()
    }

    // MARK: - Adımlar

    @MainActor
    private func launchAtHome() {
        XCUIDevice.shared.location = XCUILocation(location: location)
        app.launch()
        XCTAssertTrue(app.buttons["Menü"].waitForExistence(timeout: 15))
        pause(3)
    }

    @MainActor
    private func openDisplaySettings() {
        app.buttons["Menü"].tap()
        let display = app.buttons["Ekran ve görünüm"]
        XCTAssertTrue(display.waitForExistence(timeout: 5))
        display.tap()
        XCTAssertTrue(app.buttons["Standart"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func closeSettings() {
        app.buttons["Kapat"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Ekran ve görünüm"].waitForNonExistence(timeout: 5))
    }

    /// Standart, Sistem ve sade gece kapalı: önceki koşudan kalan tercih olmasın, sonraki testler etkilenmesin.
    @MainActor
    private func resetPreferences() {
        openDisplaySettings()
        app.buttons["Sistem"].tap()
        app.buttons["Standart"].tap()
        setSimplifiedNight(false)
        XCTAssertTrue(app.buttons["Sistem"].isSelected)
        XCTAssertTrue(app.buttons["Standart"].isSelected)
        closeSettings()
    }

    private var simplifiedNightSwitch: XCUIElement {
        app.switches["Sade gece haritası"]
    }

    /// Anahtarı istenen konuma getirir; dokunuş anahtarın kendisine (sağ kenar) yapılır.
    @MainActor
    private func setSimplifiedNight(_ isOn: Bool) {
        let toggle = simplifiedNightSwitch
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        if (toggle.value as? String == "1") != isOn {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
        }
        XCTAssertEqual(toggle.value as? String, isOn ? "1" : "0")
    }

    // MARK: - Ölçüm

    private struct MapColor {
        /// Ortalama parlaklık (0 siyah, 1 beyaz).
        let luminance: CGFloat
        /// Ortalama doygunluk (0 gri, 1 tam renk).
        let saturation: CGFloat
    }

    /// Haritanın yerleşmesini bekler, ekran görüntüsü ekler ve harita şeridinin rengini ölçer.
    @MainActor
    @discardableResult
    private func measureMap(_ name: String) -> MapColor {
        pause(5)
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        let color = averageColor(of: screenshot)
        XCTContext.runActivity(
            named: "\(name): parlaklık \(color.luminance), doygunluk \(color.saturation)"
        ) { _ in }
        return color
    }

    private func averageColor(of screenshot: XCUIScreenshot) -> MapColor {
        guard let image = screenshot.image.cgImage else { return MapColor(luminance: -1, saturation: -1) }
        let side = 32
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard
                let context = CGContext(
                    data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
                let crop = image.cropping(
                    to: CGRect(
                        x: CGFloat(image.width) * mapSample.minX, y: CGFloat(image.height) * mapSample.minY,
                        width: CGFloat(image.width) * mapSample.width, height: CGFloat(image.height) * mapSample.height)
                )
            else { return false }
            context.draw(crop, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return MapColor(luminance: -1, saturation: -1) }
        var luminance: CGFloat = 0
        var saturation: CGFloat = 0
        for index in stride(from: 0, to: pixels.count, by: 4) {
            let red = CGFloat(pixels[index]) / 255
            let green = CGFloat(pixels[index + 1]) / 255
            let blue = CGFloat(pixels[index + 2]) / 255
            let maximum = max(red, green, blue)
            let minimum = min(red, green, blue)
            luminance += 0.299 * red + 0.587 * green + 0.114 * blue
            saturation += maximum > 0 ? (maximum - minimum) / maximum : 0
        }
        let count = CGFloat(side * side)
        return MapColor(luminance: luminance / count, saturation: saturation / count)
    }

    // MARK: - Yardımcılar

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
