import CoreGraphics
import CoreLocation
import XCTest

/// Ayarlar (menü düğmesi): liste → Rotalama (plan seçenekleri, Ayarlar'ın yığınında) → geri → Ekran ve görünüm →
/// Koyu (uygulama anında koyuya geçer) → X. Tercih cihazda kalıcı olduğu için test sonunda Sistem'e döner.
///
/// Koyu temaya geçiş, ekran görüntüsünde sayfa zemininin parlaklığıyla doğrulanır; simülatör açık görünümde olmalı
/// (`xcrun simctl ui <cihaz> appearance light`). Her adımda ekran görüntüsü eklenir.
final class SettingsPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let location = CLLocation(latitude: 36.8849, longitude: 30.7046)
    /// Sayfa zemininin örneklendiği nokta (ekranın alt ortası; içeriğin altında kalan boş zemin).
    private let backgroundSample = CGVector(dx: 0.5, dy: 0.93)

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture"]
        // Karşılama seçimi yapılmış sayılır (K-30); Plan ve Hesap kayıtlı oturum ister.
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
    }

    @MainActor
    func testRoutingBackDisplayDarkClose() {
        XCUIDevice.shared.location = XCUILocation(location: location)
        app.launch()

        let menu = app.buttons["Menü"]
        XCTAssertTrue(menu.waitForExistence(timeout: 15))
        menu.tap()
        XCTAssertTrue(app.staticTexts["Ayarlar"].waitForExistence(timeout: 5))
        for row in ["Araç", "Şarj", "Rotalama", "Ekran ve görünüm", "Hakkında"] {
            XCTAssertTrue(app.buttons[row].exists, "\(row) satırı yok")
        }
        XCTAssertFalse(app.buttons["Geri"].exists, "Listenin geri düğmesi olmamalı")
        attachScreenshot("1-liste")

        // Rotalama: plan seçenekleri Ayarlar'ın yığınında; geri listeye döner.
        app.buttons["Rotalama"].tap()
        XCTAssertTrue(app.staticTexts["Plan seçenekleri"].waitForExistence(timeout: 5))
        attachScreenshot("2-rotalama")
        app.buttons["Geri"].tap()
        XCTAssertTrue(app.buttons["Ekran ve görünüm"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Plan seçenekleri"].exists)

        // Ekran ve görünüm: önce Sistem (önceki koşudan kalan tercih olmasın), sonra Koyu.
        app.buttons["Ekran ve görünüm"].tap()
        let system = app.buttons["Sistem"]
        XCTAssertTrue(system.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Dil"].exists)
        system.tap()
        pause(1)
        XCTAssertGreaterThan(backgroundLuminance(), 0.7, "Sistem (açık simülatör) seçiliyken zemin açık olmalı")
        attachScreenshot("3-ekran-sistem")

        app.buttons["Koyu"].tap()
        XCTAssertTrue(app.buttons["Koyu"].isSelected)
        pause(1)
        XCTAssertLessThan(backgroundLuminance(), 0.3, "Koyu seçilince zemin anında koyulaşmalı")
        attachScreenshot("4-ekran-koyu")

        // X Ayarlar'ın tamamını kapatır; ana sayfa da koyu.
        app.buttons["Kapat"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Ayarlar"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(menu.waitForExistence(timeout: 5))
        pause(2)
        XCTAssertLessThan(backgroundLuminance(), 0.3, "Ana sayfa da koyu olmalı")
        attachScreenshot("5-ana-sayfa-koyu")

        restoreSystemAppearance()
    }

    /// Tercihi Sistem'e döndürür ve sayfanın yeniden simülatörün (açık) görünümüne geçtiğini doğrular; sonraki testler
    /// simülatörün görünümüyle açılır.
    @MainActor
    private func restoreSystemAppearance() {
        app.buttons["Menü"].tap()
        app.buttons["Ekran ve görünüm"].tap()
        let system = app.buttons["Sistem"]
        XCTAssertTrue(system.waitForExistence(timeout: 5))
        system.tap()
        XCTAssertTrue(system.isSelected)
        pause(1)
        XCTAssertGreaterThan(backgroundLuminance(), 0.7, "Koyudan Sistem'e dönülünce (açık simülatör) zemin açılmalı")
        attachScreenshot("6-sisteme-donus")
        app.buttons["Kapat"].firstMatch.tap()
    }

    /// Ekran görüntüsünde `backgroundSample` noktasının parlaklığı (0 siyah, 1 beyaz).
    @MainActor
    private func backgroundLuminance() -> CGFloat {
        guard let image = XCUIScreen.main.screenshot().image.cgImage else { return -1 }
        let x = Int(CGFloat(image.width) * backgroundSample.dx)
        let y = Int(CGFloat(image.height) * backgroundSample.dy)
        var pixel = [UInt8](repeating: 0, count: 4)
        let drawn = pixel.withUnsafeMutableBytes { buffer -> Bool in
            guard
                let context = CGContext(
                    data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                    space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            // Görüntü, örneklenen piksel bağlamın tek pikseline düşecek biçimde kaydırılır (CG'de y aşağıdan yukarı).
            context.draw(
                image,
                in: CGRect(x: -x, y: -(image.height - 1 - y), width: image.width, height: image.height))
            return true
        }
        guard drawn else { return -1 }
        let red = CGFloat(pixel[0])
        let green = CGFloat(pixel[1])
        let blue = CGFloat(pixel[2])
        return (0.299 * red + 0.587 * green + 0.114 * blue) / 255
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
