import Foundation
import MapboxMaps

/// Harita etiketlerinin dili. Mapbox Standard etiketleri Mapbox'ın ortak dil ayarından okur
/// (`MapboxCommonSettings.language`). Ayar verilmezse SDK cihaz dilini kullanır; uygulamaya özel seçilen dil
/// (iOS'ta uygulama başına dil) gözetilmez.
///
/// Ayar her açılışta yeniden yazılır; uygulama dili değişince harita da değişir. Süreç geneline uygulanır: ana harita,
/// navigasyon haritası ve CarPlay aynı dili kullanır. Çevirisi olmayan yer yerel adıyla görünür.
public enum MapLanguage {
    /// Uygulamanın dilini (`Bundle.preferredLocalizations`) haritaya verir. Açılışta, harita kurulmadan önce bir kez
    /// çağrılır.
    public static func useAppLanguage(bundle: Bundle = .main) {
        guard let language = bundle.preferredLocalizations.first else { return }
        let settings = SettingsServiceFactory.getInstance(storageType: .persistent)
        _ = settings.set(key: MapboxCommonSettings.language, value: language)
    }
}
