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

@Suite("Ayarlar: harita tercihi")
struct MapPreferenceTests {
    @Test("Saklanan her tür ve sade gece seçimi geri okunur")
    func roundTrip() throws {
        let suiteName = "MapPreferenceTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        for kind in MapStyleKind.allCases {
            for simplifiedNight in [false, true] {
                defaults.set(kind.rawValue, forKey: MapPreference.kindStorageKey)
                defaults.set(simplifiedNight, forKey: MapPreference.simplifiedNightStorageKey)
                let preference = MapPreference(
                    storedKind: defaults.string(forKey: MapPreference.kindStorageKey),
                    simplifiedNight: defaults.bool(forKey: MapPreference.simplifiedNightStorageKey)
                )
                #expect(preference == MapPreference(kind: kind, simplifiedNight: simplifiedNight))
            }
        }
    }

    @Test("Tür yoksa veya bozuksa Standart", arguments: [nil, "", "hybrid", "Satellite"])
    func invalidKindFallsBackToStandard(_ stored: String?) {
        #expect(MapPreference(storedKind: stored, simplifiedNight: false).kind == .standard)
    }

    @Test("Standart'ta sade gece anahtarı kullanılabilir ve seçim uygulanır")
    func standardAppliesSimplifiedNight() {
        let preference = MapPreference(kind: .standard, simplifiedNight: true)

        #expect(preference.isSimplifiedNightAvailable)
        #expect(preference.appliesSimplifiedNight)
        #expect(!MapPreference(kind: .standard, simplifiedNight: false).appliesSimplifiedNight)
    }

    @Test("Uydu seçiliyken sade gece anahtarı pasiftir; seçim saklı kalır ama uygulanmaz")
    func satelliteDisablesSimplifiedNight() {
        let preference = MapPreference(kind: .satellite, simplifiedNight: true)

        #expect(!preference.isSimplifiedNightAvailable)
        #expect(!preference.appliesSimplifiedNight)
        #expect(preference.simplifiedNight)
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

    @Test("Okuma başarısızsa hedef yok ve hata bildirimi gösterilir; tekrar denemede açılır")
    func failureThenRetry() async {
        let repository = FakeVehicleRepository(result: .failure)
        let model = SettingsModel(vehicleRepository: repository)
        await model.load()
        #expect(model.notice == nil, "Ön okumanın hatası gösterilmez")

        #expect(await model.vehicleDestination() == nil)
        #expect(model.notice?.kind == .vehicleLoadFailed)

        await repository.setResult(.success([]))
        model.dismissNotice()
        #expect(await model.vehicleDestination() == .addVehicle)
        #expect(model.notice == nil)
    }

    @Test("Araç eklenince hedef yeniden okunur ve \"Araç eklendi\" gösterilir")
    func vehicleAddedReloads() async {
        let repository = FakeVehicleRepository(result: .success([]))
        let model = SettingsModel(vehicleRepository: repository)
        await model.load()
        #expect(await model.vehicleDestination() == .addVehicle)

        await repository.setResult(.success([TestVehicles.dolphin()]))
        await model.vehiclesDidChange(.added)
        #expect(await model.vehicleDestination() == .vehicleSettings(TestVehicles.dolphin().id))
        #expect(await repository.callCount == 2)
        #expect(model.notice?.kind == .vehicleAdded)
    }

    @Test("Araç silinince hedef yeniden okunur; bildirim gösterilmez")
    func vehicleDeletedReloadsSilently() async {
        let repository = FakeVehicleRepository(result: .success([TestVehicles.dolphin()]))
        let model = SettingsModel(vehicleRepository: repository)
        await model.load()

        await repository.setResult(.success([]))
        await model.vehiclesDidChange(.deleted)
        #expect(await model.vehicleDestination() == .addVehicle)
        #expect(model.notice == nil)
    }

    @Test("Destek kimliği kopyalanınca her seferinde yeni bildirim")
    func supportIDCopied() {
        let model = SettingsModel(vehicleRepository: FakeVehicleRepository(result: .success([])))
        model.supportIDCopied()
        let first = model.notice
        model.supportIDCopied()
        #expect(first?.kind == .supportIDCopied)
        #expect(model.notice?.id != first?.id)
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

@Suite("Navigasyon ayarları: sesli yönlendirme tercihi")
struct VoiceGuidancePreferenceTests {
    @Test("Saklanan düzey geri okunur; tanınmayan ya da olmayan düzey yüksek sayılır")
    func storedVolume() {
        for volume in VoiceGuidancePreference.Volume.allCases {
            #expect(VoiceGuidancePreference(storedEnabled: true, storedVolume: volume.rawValue).volume == volume)
        }
        #expect(VoiceGuidancePreference(storedEnabled: true, storedVolume: "loud").volume == .high)
        #expect(VoiceGuidancePreference(storedEnabled: false, storedVolume: nil).volume == .high)
        #expect(VoiceGuidancePreference(storedEnabled: false, storedVolume: nil).isEnabled == false)
    }

    @Test("Düzeyler artarak sıralanır ve 0…1 aralığındadır")
    func levels() {
        let levels = VoiceGuidancePreference.Volume.allCases.map(\.level)
        #expect(levels == levels.sorted())
        #expect(levels.allSatisfy { (0...1).contains($0) })
        #expect(VoiceGuidancePreference.Volume.high.level == 1)
    }
}
