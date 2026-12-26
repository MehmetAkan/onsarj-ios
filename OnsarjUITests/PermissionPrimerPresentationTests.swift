import XCTest

/// İzin açıklama ekranı: ana harita ilk açıldığında sorulmamış her izin kendi sayfasında anlatılır; konum sayfasının
/// "Devam"ı konum penceresini, (sorulmamışsa) bildirim sayfasınınki bildirim penceresini açar; pencereler kapanınca ana
/// harita kullanılabilir.
///
/// Diğer UI testlerinde ekran kapalıdır (`-onsarjBackend fixture`); burada `-onsarjPermissionPrimer YES` ile açılır.
/// Konum izni test başında sıfırlanır, böylece ekran her koşuda görünür. Bildirim izni XCTest ile sıfırlanamaz:
/// simülatörde daha önce sorulduysa yalnızca konum sayfası görünür; iki sayfayı görmek için uygulama önce silinir.
final class PermissionPrimerPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture"]
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
        app.launchArguments += ["-onsarjPermissionPrimer", "YES"]
        app.resetAuthorizationStatus(for: .location)
    }

    @MainActor
    func testEachPageAsksItsPermissionAndReturnsHome() {
        app.launch()

        XCTAssertTrue(
            app.staticTexts["Yakınındaki istasyonları gör"].waitForExistence(timeout: 15), "Konum sayfası açılmalı")
        XCTAssertFalse(app.buttons["Şimdi değil"].exists, "Ekranı atlayan düğme olmamalı (5.1.1(iv))")
        attachScreenshot("1-konum-sayfasi")

        app.buttons["permissions.primer.continue"].tap()

        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let locationAlert = springboard.alerts.firstMatch
        XCTAssertTrue(locationAlert.waitForExistence(timeout: 5), "Konum penceresi açılmalı")
        attachScreenshot("2-konum-penceresi")
        tapButton(in: locationAlert, matching: ["While Using", "Kullanırken"])

        if app.staticTexts["Önemli gelişmeleri kaçırma"].waitForExistence(timeout: 3) {
            attachScreenshot("3-bildirim-sayfasi")
            app.buttons["permissions.primer.continue"].tap()
            let notificationAlert = springboard.alerts.firstMatch
            XCTAssertTrue(notificationAlert.waitForExistence(timeout: 5), "Bildirim penceresi açılmalı")
            attachScreenshot("4-bildirim-penceresi")
            tapButton(in: notificationAlert, matching: ["Allow", "İzin Ver"], exact: true)
        }

        XCTAssertTrue(app.buttons["Menü"].waitForExistence(timeout: 5), "Pencereler kapanınca ana harita görünmeli")
        XCTAssertFalse(app.buttons["permissions.primer.continue"].exists, "Açıklama ekranı kapanmalı")
        attachScreenshot("5-ana-sayfa")
    }

    /// Sistem penceresinde etiketi verilen metinlerden birini içeren (`exact` ise ona eşit) düğmeye dokunur;
    /// simülatörün dili değişebilir. Bildirimde "İzin Verme" de "İzin Ver" içerdiği için tam eşleşme gerekir.
    private func tapButton(in alert: XCUIElement, matching labels: [String], exact: Bool = false) {
        let format = exact ? "label == %@" : "label CONTAINS[c] %@"
        let predicate = NSCompoundPredicate(
            orPredicateWithSubpredicates: labels.map { NSPredicate(format: format, $0) })
        let button = alert.buttons.matching(predicate).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 3), "Pencerede beklenen düğme yok")
        button.tap()
    }

    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
