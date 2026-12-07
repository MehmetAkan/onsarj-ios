import Foundation
import OnsarjDomain
import Testing
import UIKit

@testable import ProfileFeature

@Suite("Ayarlar: görünüm tercihi")
struct AppearancePreferenceTests {
    @Test("Saklanan her değer geri okunur")
    func roundTrip() throws {
        let suiteName = "AppearancePreferenceTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        for preference in AppearancePreference.allCases {
            defaults.set(preference.rawValue, forKey: AppearancePreference.storageKey)
            let stored = defaults.string(forKey: AppearancePreference.storageKey)
            #expect(AppearancePreference(storedValue: stored) == preference)
        }
    }

    @Test("Değer yoksa veya bozuksa Sistem", arguments: [nil, "", "sepia", "Dark"])
    func invalidFallsBackToSystem(_ stored: String?) {
        #expect(AppearancePreference(storedValue: stored) == .system)
    }

    @Test("Sistem pencerenin stilini sisteme bırakır; Açık ve Koyu sabitler")
    func userInterfaceStyle() {
        #expect(AppearancePreference.system.userInterfaceStyle == .unspecified)
        #expect(AppearancePreference.light.userInterfaceStyle == .light)
        #expect(AppearancePreference.dark.userInterfaceStyle == .dark)
    }
}

@Suite("Ayarlar: Araç satırının hedefi")
@MainActor
struct SettingsModelTests {
    @Test("Araç yokken Araç ekle akışı açılır")
    func noVehicleOpensAddVehicle() async {
        let model = SettingsModel(vehicleRepository: FakeVehicleRepository(result: .success([])))
        #expect(await model.vehicleDestination() == .addVehicle)
    }

    @Test("Etkin araç varsayılan araçtır; liste başında olmasa da onun ayarları açılır")
    func defaultVehicleOpensItsSettings() async {
        let other = TestVehicles.dolphin(id: "veh_other", isDefault: false)
        let active = TestVehicles.dolphin(id: "veh_active", isDefault: true)
        let model = SettingsModel(vehicleRepository: FakeVehicleRepository(result: .success([other, active])))
        #expect(await model.vehicleDestination() == .vehicleSettings(active.id))
    }

    @Test("Önceden okunan hedef dokununca yeniden okunmaz")
    func loadIsReused() async {
        let repository = FakeVehicleRepository(result: .success([TestVehicles.dolphin()]))
        let model = SettingsModel(vehicleRepository: repository)
        await model.load()
        #expect(await model.vehicleDestination() == .vehicleSettings(TestVehicles.dolphin().id))
        #expect(await repository.callCount == 1)
    }

    @Test("Okuma başarısızsa hedef yok ve hata gösterilir; tekrar denemede açılır")
    func failureThenRetry() async {
        let repository = FakeVehicleRepository(result: .failure)
        let model = SettingsModel(vehicleRepository: repository)
        await model.load()
        #expect(!model.isVehicleLoadFailed, "Ön okumanın hatası gösterilmez")

        #expect(await model.vehicleDestination() == nil)
        #expect(model.isVehicleLoadFailed)

        await repository.setResult(.success([]))
        model.isVehicleLoadFailed = false
        #expect(await model.vehicleDestination() == .addVehicle)
        #expect(!model.isVehicleLoadFailed)
    }
}

@Suite("Ayarlar: açık kaynak lisansları")
struct OpenSourceLicenseTests {
    @Test("Her paketin lisans metni pakette var; kaynak başlığı ekranda gösterilmez", arguments: OpenSourceLicense.all)
    func textLoadsWithoutHeader(_ license: OpenSourceLicense) throws {
        let text = try #require(license.text())
        #expect(!text.isEmpty)
        #expect(!text.hasPrefix("Paket:"))
        #expect(!text.contains("Elle, bir kez kopyalandı"))
    }

    @Test("Metin boş satırlardan paragraflara bölünür; boş paragraf kalmaz")
    func paragraphs() {
        let text = "Copyright\n\nLine one\nline two\n\n\n\nEnd\n"
        #expect(OpenSourceLicense.paragraphs(of: text) == ["Copyright", "Line one\nline two", "End"])
    }
}
