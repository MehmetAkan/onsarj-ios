import CoreLocation
import XCTest

/// Navigasyonda kullanıcının ara durakları (Adım 145). Plan fixture'dan gelir (Antalya → Gaziantep, şarj duraklı);
/// rota Mapbox'tan hesaplanır, konum simülasyonla ilerler (`-onsarjNavigation simulated`). Aramada seçilen Karaman
/// "Uğra" ile ara durak yapılır ve öneri uygulanır. Haritada ara durak numarasıyla, şarj durakları yeşil şimşekle
/// görünür. Karaman yeniden aranınca harita ona odaklanır; numaralı işarete dokununca durak kartı açılır
/// ("1. durak"). "Rotadan çıkar" yeni planı öneri kartında sunar, "Uygula" ile navigasyon durağı olmayan planla sürer.
///
/// **Ön koşul:** konum izni verilmiş olmalı (`xcrun simctl privacy <cihaz> grant location com.onsarj.Onsarj`).
final class NavigationRouteStopPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let placeholder = "Nereye gitmek istiyorsun?"
    /// Durak işaretinin ölçüleri (`NavigationStopNumberView`, pt): halkanın ortası merkezden 12 pt, içi 8 pt'de beyaz.
    private let markerRingRadius: CGFloat = 12
    private let markerInnerRadius: CGFloat = 8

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
    func testNumberedStopCanBeRemoved() throws {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        openPlanResult()
        app.buttons["Sürüş"].tap()
        let end = app.buttons["navigation.end"]
        guard end.waitForExistence(timeout: 30) else {
            throw XCTSkip("Rota alınamadı (simülatörün internet bağlantısı gerekir)")
        }

        addKaramanStop()
        openKaramanCard()
        pause(2)
        attachScreenshot("2-durak-isareti")
        let marker = try XCTUnwrap(findStopMarker(below: "navigation.maneuver", above: "navigation.place"))
        app.coordinate(withNormalizedOffset: .zero).withOffset(marker).tap()
        let stopCard = app.otherElements["navigation.routeStop"]
        XCTAssertTrue(stopCard.waitForExistence(timeout: 5), "Numaralı durağa dokununca durak kartı açılmalı")
        let position = app.staticTexts["navigation.routeStop.position"].firstMatch
        XCTAssertTrue(position.label.contains("1. durak"), "Kart durağın sırasını yazmalı: \(position.label)")
        pause(1)
        attachScreenshot("3-durak-karti")
        let zoomOut = app.buttons["navigation.zoomOut"]
        for _ in 0..<6 where zoomOut.exists {
            zoomOut.tap()
            pause(0.5)
        }
        pause(2)
        attachScreenshot("4-uzaktan")

        app.buttons["navigation.routeStop.remove"].tap()
        let apply = app.buttons["navigation.replan.apply"]
        XCTAssertTrue(apply.waitForExistence(timeout: 30), "Rotadan çıkar yeni planı öneri olarak sunmalı")
        XCTAssertFalse(stopCard.exists, "Öneri gelince durak kartı kapanmalı")
        pause(1)
        attachScreenshot("5-oneri")
        apply.tap()
        XCTAssertTrue(end.waitForExistence(timeout: 30), "Navigasyon durağı olmayan planla sürmeli")
        XCTAssertTrue(app.staticTexts["navigation.remainingTime"].waitForExistence(timeout: 30))
        pause(2)
        attachScreenshot("6-durak-cikarildi")
    }

    /// Karaman "Uğra" ile ara durak olur, öneri uygulanır ve yeni rota hesaplanana kadar beklenir.
    @MainActor
    private func addKaramanStop() {
        openKaramanCard()
        app.buttons["navigation.place.addStop"].tap()
        let apply = app.buttons["navigation.replan.apply"]
        XCTAssertTrue(apply.waitForExistence(timeout: 30), "Uğra yeni planı öneri olarak sunmalı")
        apply.tap()
        XCTAssertTrue(app.staticTexts["navigation.remainingTime"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["navigation.end"].waitForExistence(timeout: 30), "Ara duraklı planla sürmeli")
        XCTAssertTrue(app.otherElements["navigation.maneuver"].waitForExistence(timeout: 30), "Yeni rota hesaplanmalı")
        pause(2)
        attachScreenshot("1-ara-durakli-plan")
    }

    /// Alt menüden aramayı açar ve Karaman'ı seçer; yer kartı açılır ve harita Karaman'a odaklanır.
    @MainActor
    private func openKaramanCard() {
        revealMenu()
        app.buttons["navigation.menu.search"].tap()
        let field = app.textFields[placeholder]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        app.typeText("Karaman")
        let karaman = app.buttons["Karaman, Türkiye"]
        XCTAssertTrue(karaman.waitForExistence(timeout: 5))
        karaman.tap()
        XCTAssertTrue(app.buttons["navigation.place.addStop"].waitForExistence(timeout: 10), "Yer kartı açılmalı")
    }

    /// Numaralı durak işaretini ekran görüntüsünde arar: iki öğenin arasında, içi beyaz (rakam ince ve kısa) ve dört
    /// yönde koyu halkalı daire. İşaret stil katmanında çizildiği için erişilebilirlik ağacında yoktur; kamera yere
    /// odaklanırken klavyenin kapladığı alanı da hesaba kattığından konumu sabit değildir.
    /// - Returns: İşaretin merkezi, uygulamanın sol üstünden (pt).
    @MainActor
    private func findStopMarker(below topID: String, above bottomID: String) -> CGVector? {
        let image = XCUIScreen.main.screenshot().image
        guard let pixels = ScreenPixels(image) else { return nil }
        let scale = image.scale
        let top = app.otherElements[topID].firstMatch.frame.maxY + markerRingRadius
        let bottom = app.otherElements[bottomID].firstMatch.frame.minY - markerRingRadius
        let width = app.windows.firstMatch.frame.width
        let directions: [(CGFloat, CGFloat)] = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        for y in stride(from: top, to: bottom, by: 1) {
            for x in stride(from: markerRingRadius, to: width - markerRingRadius, by: 1) {
                let isMarker = directions.allSatisfy { dx, dy in
                    pixels.luminance(x: (x + dx * markerRingRadius) * scale, y: (y + dy * markerRingRadius) * scale)
                        < 0.3
                        && pixels.luminance(
                            x: (x + dx * markerInnerRadius) * scale, y: (y + dy * markerInnerRadius) * scale) > 0.9
                }
                if isMarker { return CGVector(dx: x, dy: y) }
            }
        }
        return nil
    }

    /// Haritanın boş bir yerine dokunarak alt menüyü gösterir. Simgeli bir yere denk gelinirse açılan yer kartı
    /// kapatılır, takibe dönülür ve başka bir noktada yeniden denenir.
    @MainActor
    private func revealMenu() {
        let map = app.otherElements["onsarj.navigationMap"]
        let search = app.buttons["navigation.menu.search"]
        let cancel = app.buttons["navigation.place.cancel"]
        for offset in [CGVector(dx: 0.5, dy: 0.5), CGVector(dx: 0.3, dy: 0.35), CGVector(dx: 0.7, dy: 0.6)] {
            map.coordinate(withNormalizedOffset: offset).tap()
            if search.waitForExistence(timeout: 2) { return }
            guard cancel.exists else { continue }
            cancel.tap()
            app.buttons["navigation.recenter"].tap()
        }
        XCTFail("Alt menü açılamadı")
    }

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

/// Ekran görüntüsünün pikselleri (RGBA, 8 bit).
private struct ScreenPixels {
    private let data: [UInt8]
    private let width: Int
    private let height: Int

    init?(_ image: UIImage) {
        guard let cgImage = image.cgImage else { return nil }
        let width = cgImage.width
        let height = cgImage.height
        var data = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = data.withUnsafeMutableBytes { buffer in
            guard
                let context = CGContext(
                    data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                    bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        self.data = data
        self.width = width
        self.height = height
    }

    /// 0 (siyah) … 1 (beyaz); görüntünün dışı orta gri sayılır.
    func luminance(x: CGFloat, y: CGFloat) -> Double {
        let column = Int(x)
        let row = Int(y)
        guard (0..<width).contains(column), (0..<height).contains(row) else { return 0.5 }
        let offset = (row * width + column) * 4
        let red = Double(data[offset])
        let green = Double(data[offset + 1])
        let blue = Double(data[offset + 2])
        return (0.299 * red + 0.587 * green + 0.114 * blue) / 255
    }
}
