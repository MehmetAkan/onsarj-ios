import CoreLocation
import XCTest

/// Ayarlar → Hesap ve Gizlilik ve veri: liste (gruplar) → Hesap → ad soyadı değer modalında değiştir → geri →
/// Gizlilik ve veri (konum izninin durumu) → X.
///
/// Hesap kayıtlı oturumun fixture backend'inden gelir (`-onsarjAuthScenario registered`, `GET /me`); değişiklik
/// bellektedir, uygulama her açılışta fixture'a döner. Sözleşmede kısa destek kimliği ve e-posta olmadığı için alt
/// bilgi ve e-posta satırı yoktur. Her adımda ekran görüntüsü eklenir.
final class AccountSettingsPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let location = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let newName = "Deniz Kaya"

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture"]
        // Karşılama seçimi yapılmış sayılır (K-30); Plan ve Hesap kayıtlı oturum ister.
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
    }

    @MainActor
    func testAccountNameBackPrivacyClose() {
        XCUIDevice.shared.location = XCUILocation(location: location)
        app.launch()

        openSettingsList()
        editName()

        // Geri listeye döner; Gizlilik ve veri konum izninin durumunu gösterir.
        app.buttons["Geri"].tap()
        let privacy = app.buttons["Gizlilik ve veri"]
        XCTAssertTrue(privacy.waitForExistence(timeout: 5))
        privacy.tap()
        let privacySettings = app.buttons["Gizlilik ayarları"]
        XCTAssertTrue(privacySettings.waitForExistence(timeout: 5))
        XCTAssertTrue(
            (privacySettings.value as? String)?.hasPrefix("Konum") == true,
            "Gizlilik ayarları satırı konum izninin durumunu göstermeli"
        )
        attachScreenshot("5-gizlilik")

        // X Ayarlar'ın tamamını kapatır.
        app.buttons["Kapat"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Ayarlar"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Menü"].waitForExistence(timeout: 5))
        attachScreenshot("6-ana-sayfa")
    }

    /// Ayarlar'da araç silinince ve eklenince Ayarlar kapanmaz: listeye dönülür ve "Araç" satırı yeni hedefi açar
    /// (silince "Araç ekle", ekleyince yeni aracın ayarları).
    @MainActor
    func testVehicleDeleteAndAddReturnToList() {
        XCUIDevice.shared.location = XCUILocation(location: location)
        app.launch()
        openSettingsList()

        app.buttons["Araç"].tap()
        XCTAssertTrue(app.staticTexts["BYD Dolphin"].waitForExistence(timeout: 5))
        app.swipeUp()
        app.buttons["Aracı sil"].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 3))
        app.alerts.firstMatch.buttons["Sil"].tap()
        XCTAssertTrue(app.buttons["Hesap"].waitForExistence(timeout: 5), "Silince Ayarlar listesine dönülmeli")
        XCTAssertFalse(app.buttons["Geri"].exists)
        attachScreenshot("arac-silindi-liste")

        app.buttons["Araç"].tap()
        let togg = element(containing: "Togg", type: .button)
        XCTAssertTrue(togg.waitForExistence(timeout: 5), "Araç kalmayınca Araç satırı markaları açmalı")
        togg.tap()
        element(containing: "T10X", type: .button).tap()
        let variant = element(containing: "V1 RWD", type: .button)
        XCTAssertTrue(variant.waitForExistence(timeout: 5))
        variant.tap()
        XCTAssertTrue(app.buttons["Hesap"].waitForExistence(timeout: 5), "Ekleyince Ayarlar listesine dönülmeli")
        attachScreenshot("arac-eklendi-liste")

        app.buttons["Araç"].tap()
        XCTAssertTrue(app.staticTexts["Togg T10X"].waitForExistence(timeout: 5), "Araç satırı yeni aracı açmalı")
        attachScreenshot("yeni-arac-ayarlari")
    }

    /// Menü → Ayarlar: gruplar; destek kimliği alt bilgisi yok (sözleşmede alan yok).
    @MainActor
    private func openSettingsList() {
        let menu = app.buttons["Menü"]
        XCTAssertTrue(menu.waitForExistence(timeout: 15))
        menu.tap()
        XCTAssertTrue(app.staticTexts["Ayarlar"].waitForExistence(timeout: 5))
        for row in ["Hesap", "Araç", "Şarj", "Rotalama", "Ekran ve görünüm", "Gizlilik ve veri", "Hakkında"] {
            XCTAssertTrue(app.buttons[row].exists, "\(row) satırı yok")
        }
        XCTAssertFalse(app.buttons["Hesap kimliğini kopyala"].exists)
        attachScreenshot("1-liste")
    }

    /// Hesap → Ad soyad → yeni ad → Kaydet; sayfa yeni adı gösterir.
    @MainActor
    private func editName() {
        app.buttons["Hesap"].tap()
        let nameRow = app.buttons["Ad soyad"]
        XCTAssertTrue(nameRow.waitForExistence(timeout: 5))
        XCTAssertEqual(nameRow.value as? String, "Mehmet Yılmaz")
        XCTAssertTrue(app.staticTexts["Numara değişikliği için destekle iletişime geç"].exists)
        XCTAssertTrue(app.buttons["Çıkış yap"].exists)
        XCTAssertTrue(app.buttons["Hesabı sil"].exists)
        XCTAssertFalse(app.buttons["E-posta"].exists, "Sözleşmede e-posta yok; satır gizli")
        attachScreenshot("3-hesap")

        nameRow.tap()
        let field = app.textFields["Ad soyad"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        let current = (field.value as? String) ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        field.typeText(newName)
        let save = app.buttons["Kaydet"]
        XCTAssertTrue(save.isEnabled)
        save.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 5))
        XCTAssertEqual(nameRow.value as? String, newName, "Hesap sayfası yeni adı göstermeli")
        attachScreenshot("4-ad-degisti")
    }

    private func element(containing text: String, type: XCUIElement.ElementType) -> XCUIElement {
        app.descendants(matching: type).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    @MainActor
    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
