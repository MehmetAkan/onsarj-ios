import CoreLocation
import XCTest

/// Durak sayfaları. Plan büyük kademedeyken ilk şarj durağının ⋮ menüsü iki seçenek sunar.
///
/// - **Alternatif istasyonlar** (⋮ → "Alternatif istasyon bul"): içerik yüksekliğinde açılır; harita büyük kısmı
///   kaplar. İlk kart mevcut duraktır (harita ona yakınlaşır). Kart sola kaydırılınca ilk alternatif seçilir, harita
///   ona yakınlaşır ve düğme "Bu istasyonu seç" olur; dokununca plan yeniden istenir, plana dönülür ve şerit görünür.
///   "Geri al" önceki durağı getirir. Ardından mevcut durak kartında "Bu istasyondan kaçın" → "Her zaman": istasyon
///   plan seçeneklerinin "Şarj ağları" sayfasında listelenir; test sonunda oradan kaldırılır.
/// - **Haritada plan** (⋮ → "Haritada yakından incele" veya "Haritada gör"): planın durakları kart kart; şarj
///   kartında "Alternatif istasyon bul" ve "Bu istasyondan kaçın". Alternatifler açılıp geri dönülünce yine "Haritada
///   plan"dadır.
///
/// Konum Antalya, Muratpaşa'dadır; plan fixture'dan gelir (Antalya → Karaman → Gaziantep). Fixture aracının bataryası
/// açılış argümanıyla (`UserDefaults` argüman alanı, diske yazılmaz) %80'e sabitlenir: simülatörde kayıtlı düşük
/// yüzdeyle ilk durak atlanınca menzil yetmiyor ve kaçınma planı alınamıyordu.
///
/// **Ön koşul:** konum izni verilmiş olmalı; test `-parallel-testing-enabled NO` ile koşulur.
final class StopEditPresentationTests: XCTestCase {
    private var app: XCUIApplication!

    private let antalya = CLLocation(latitude: 36.8849, longitude: 30.7046)
    private let placeholder = "Nereye gitmek istiyorsun?"

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments =
            [
                "-AppleLanguages", "(tr)", "-AppleLocale", "tr_TR", "-onsarjBackend", "fixture",
                "-onsarjRouteEstimator", "fixture",
            ] + Self.batteryArguments(percent: 80)
        // Karşılama seçimi yapılmış sayılır (K-30); Plan ve Hesap kayıtlı oturum ister.
        app.launchArguments += ["-onsarjSkipOnboarding", "YES", "-onsarjAuthScenario", "registered"]
        // Kaçınılan istasyon hesapta kalır; yarıda kalan çalıştırmanın kaydı sonraki planı değiştirmesin.
        app.launchArguments += ["-onsarjResetRoutePreferences", "YES"]
    }

    /// Fixture garajının ilk aracı (`FixtureVehicleBackend`, varsayılan araç).
    private static let fixtureVehicleID = "6f1c2a4e-0b7d-4c55-9a31-000000000001"

    /// Fixture aracının batarya kaydını (`UserDefaultsBatteryLevelStore` biçimi) bu çalıştırma için verir.
    private static func batteryArguments(percent: Int) -> [String] {
        let json = "{\"percent\":\(percent),\"recordedAt\":\(Date().timeIntervalSinceReferenceDate)}"
        let hex = Data(json.utf8).map { String(format: "%02x", $0) }.joined()
        return ["-onsarj.batteryLevel.\(fixtureVehicleID)", "<\(hex)>"]
    }

    @MainActor
    func testReplaceUndoAndAvoid() {
        openPlanStops()
        let original = firstChargeStop.label

        openEditPage()
        XCTAssertTrue(avoid.isHittable, "Mevcut durak seçiliyken düğme Kaçın")
        XCTAssertFalse(select.exists, "Görünmeyen düğme VoiceOver'da ve testte yok")
        attachScreenshot("1-mevcut-durak")

        app.buttons["routePlanning.editStop.filter.food"].tap()
        pause(2)
        attachScreenshot("2-yemek-suzgeci")
        app.buttons["routePlanning.editStop.filter.food"].tap()

        currentCard.swipeLeft()
        XCTAssertTrue(select.waitForHittable(timeout: 5), "Alternatif seçilince düğme Bu istasyonu seç")
        XCTAssertFalse(avoid.exists)
        pause(2)
        attachScreenshot("3-alternatif-secili")
        select.tap()

        let undo = app.buttons["routePlanning.editStop.undo"]
        XCTAssertTrue(undo.waitForExistence(timeout: 10))
        XCTAssertNotEqual(firstChargeStop.label, original, "Durak değişti")
        attachScreenshot("4-serit")
        undo.tap()
        XCTAssertTrue(undo.waitForNonExistence(timeout: 5))
        XCTAssertEqual(firstChargeStop.label, original, "Geri al önceki durağı getirir")
        pause(1)

        openEditPage()
        avoid.tap()
        let always = app.buttons["Her zaman"]
        XCTAssertTrue(always.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Yalnızca bu yolculukta"].exists)
        attachScreenshot("5-kacin-secenekleri")
        always.tap()
        XCTAssertTrue(undo.waitForExistence(timeout: 10))
        XCTAssertNotEqual(firstChargeStop.label, original, "Kaçınılan istasyonda durulmaz")
        // Bildirim sayfanın üstünde, "Plan seçenekleri" düğmesinin üzerinde durur; kendiliğinden kapanması beklenir.
        XCTAssertTrue(undo.waitForNonExistence(timeout: 15))
        pause(1)

        app.buttons["Plan seçenekleri"].firstMatch.tap()
        let edit = app.buttons["Düzenle"]
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        XCTAssertTrue(app.staticTexts["Kaçınılan istasyonlar"].waitForExistence(timeout: 5))
        pause(1)
        attachScreenshot("6-kacinilan-istasyonlar")

        let remove = app.buttons.matching(NSPredicate(format: "label ENDSWITH ' kaldır'")).allElementsBoundByIndex
        remove.last?.tap()
        XCTAssertTrue(app.staticTexts["Kaçınılan istasyonlar"].waitForNonExistence(timeout: 5))
    }

    /// ⋮ menüsü → "Haritada yakından incele": şarj kartı seçili açılır, düğmeler görünür. "Alternatif istasyon bul" →
    /// geri → yine "Haritada plan". X ile plana dönülür; "Haritada gör" ilk duraktan (başlangıç) açar, düğmeler
    /// gizlidir; kaydırınca şarj kartında görünür.
    @MainActor
    func testPlanMapFromMenuAndButton() {
        openPlanStops()
        openStopMenu()
        XCTAssertTrue(app.buttons["Alternatif istasyon bul"].exists)
        attachScreenshot("1-menu")
        app.buttons["Haritada yakından incele"].tap()

        XCTAssertTrue(app.staticTexts["Haritada plan"].waitForExistence(timeout: 5))
        let charge = app.otherElements.matching(identifier: "routePlanning.planMap.charge").firstMatch
        XCTAssertTrue(charge.waitForExistence(timeout: 5))
        pause(2)
        XCTAssertTrue(planMapAlternatives.isHittable, "Şarj kartının köşesinde düğmeler")
        XCTAssertTrue(avoid.isHittable)
        XCTAssertLessThan(charge.frame.minX, app.frame.width / 4, "Şerit seçili şarj kartında açılır")
        attachScreenshot("2-sarj-karti")

        planMapAlternatives.tap()
        XCTAssertTrue(app.staticTexts["Alternatif istasyonlar"].waitForExistence(timeout: 5))
        XCTAssertTrue(currentCard.waitForExistence(timeout: 5))
        pause(1)
        app.buttons["Geri"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Haritada plan"].waitForExistence(timeout: 5))
        XCTAssertTrue(planMapAlternatives.waitForHittable(timeout: 5), "Geri dönülünce aynı kart seçili")

        app.buttons["Kapat"].firstMatch.tap()
        let show = app.buttons["routePlanning.planMap.show"]
        XCTAssertTrue(show.waitForHittable(timeout: 5))
        attachScreenshot("3-haritada-gor")
        show.tap()
        let origin = app.otherElements.matching(identifier: "routePlanning.planMap.point").firstMatch
        XCTAssertTrue(origin.waitForExistence(timeout: 5))
        pause(2)
        XCTAssertFalse(planMapAlternatives.isHittable, "Başlangıç kartında düğme yok; şarj kartınınki ekran dışında")
        attachScreenshot("4-baslangic-karti")

        origin.swipeLeft()
        XCTAssertTrue(planMapAlternatives.waitForHittable(timeout: 5), "Sonraki kart şarj durağı")
        pause(2)
        attachScreenshot("5-kaydirilmis-sarj-karti")
    }

    /// Yalnızca görüntüler (mevcut durak, alternatif, süzgeç); koyu tema için simülatör koyu temadayken koşulur.
    @MainActor
    func testEditPageAppearance() {
        openPlanStops()
        openEditPage()
        attachScreenshot("mevcut-durak")
        currentCard.swipeLeft()
        XCTAssertTrue(select.waitForHittable(timeout: 5))
        pause(2)
        attachScreenshot("alternatif-secili")
        app.buttons["routePlanning.editStop.filter.food"].tap()
        pause(2)
        attachScreenshot("suzgecli")
    }

    // MARK: - Yardımcılar

    private var currentCard: XCUIElement {
        app.otherElements["routePlanning.editStop.current"].firstMatch
    }

    private var select: XCUIElement {
        app.buttons["routePlanning.editStop.select"]
    }

    /// Alternatif istasyonlar'da tek; Haritada plan'da her şarj kartında bir tane (ilki seçili ilk şarj kartınınki).
    private var avoid: XCUIElement {
        app.buttons["routePlanning.editStop.avoid"].firstMatch
    }

    /// Her şarj kartında bir tane; ilki ilk şarj kartınınki.
    private var planMapAlternatives: XCUIElement {
        app.buttons["routePlanning.planMap.alternatives"].firstMatch
    }

    private var firstChargeStop: XCUIElement {
        app.buttons.matching(identifier: "routePlanning.timeline.charge").firstMatch
    }

    /// Plan → büyük kademe (durak listesi).
    @MainActor
    private func openPlanStops() {
        XCUIDevice.shared.location = XCUILocation(location: antalya)
        app.launch()
        XCTAssertTrue(app.buttons[placeholder].waitForExistence(timeout: 15))
        pause(2)
        pick("Gaziantep", button: "Gaziantep, Türkiye", from: app.buttons[placeholder])
        XCTAssertTrue(app.staticTexts["Hedefler"].waitForExistence(timeout: 10))
        pick("Karaman", button: "Karaman, Türkiye", from: app.buttons["Durak ekle"])
        XCTAssertTrue(app.buttons["Durak: Karaman"].waitForExistence(timeout: 10))
        app.buttons["Plan"].tap()
        XCTAssertTrue(app.staticTexts["Önerilen"].waitForExistence(timeout: 10))
        pause(2)
        let header = app.buttons["Geri"].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 2.5, dy: 0.5))
        header.press(
            forDuration: 0.2, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)),
            withVelocity: .slow, thenHoldForDuration: 0.3)
        XCTAssertTrue(firstChargeStop.waitForExistence(timeout: 5))
        pause(1)
    }

    /// İlk şarj durağının ⋮ menüsünü açar.
    @MainActor
    private func openStopMenu() {
        let options = app.buttons.matching(identifier: "routePlanning.timeline.editStop").firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 5))
        XCTAssertTrue(options.isHittable)
        options.tap()
        XCTAssertTrue(app.buttons["Haritada yakından incele"].waitForExistence(timeout: 5))
    }

    /// İlk şarj durağının ⋮ menüsü → "Alternatif istasyon bul"; mevcut durak kartı ve alternatifler yüklenene kadar
    /// bekler.
    @MainActor
    private func openEditPage() {
        openStopMenu()
        app.buttons["Alternatif istasyon bul"].tap()
        XCTAssertTrue(app.staticTexts["Alternatif istasyonlar"].waitForExistence(timeout: 5))
        XCTAssertTrue(currentCard.waitForExistence(timeout: 5))
        XCTAssertTrue(
            app.otherElements.matching(identifier: "routePlanning.editStop.alternative").firstMatch
                .waitForExistence(timeout: 15))
        pause(2)
    }

    @MainActor
    private func pick(_ query: String, button: String, from field: XCUIElement) {
        field.tap()
        XCTAssertTrue(app.textFields[placeholder].waitForExistence(timeout: 5))
        app.textFields[placeholder].tap()
        app.typeText(query)
        let result = app.buttons[button]
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        result.tap()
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

extension XCUIElement {
    /// Öğe dokunulabilir olana kadar bekler.
    @MainActor
    fileprivate func waitForHittable(timeout: TimeInterval) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true"), object: self)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
