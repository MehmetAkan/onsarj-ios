import MapboxMaps
import SwiftUI

/// Haritanın stili: açık ve koyu tema için ayrı görünüm.
///
/// Mapbox'ın hazır **Standard** ailesi kullanılır (Maps SDK 11.33.1, `MapStyle+Standard.swift` ve
/// `MapStyle+StandardSatellite.swift`):
/// - **Standart** (`standard`): Standard stili. Ayrı bir gece adresi (`standardNight`) yoktur; gece görünümü aynı
///   stilin `lightPreset: night` yapılandırmasıyla, gündüz `day` ile verilir.
/// - **Sade gece** (`standard(simplifiedNight: true)`): koyu temada Standard'ın `theme: monochrome` (renksiz) ve
///   `show3dObjects: false` (3B binalar, simge yapılar ve ağaçlar kapalı) yapılandırması; açık temada Standart'la aynı.
/// - **Uydu** (`satellite`): Standard Satellite (`mapbox://styles/mapbox/standard-satellite`); tema ve 3B nesne
///   yapılandırması yoktur, yalnızca ışık ön ayarı temayı izler.
///
/// Mapbox, verilmeyen yapılandırma anahtarının önceki değerini korur (`MapStyle.init(uri:configuration:)` belgesi).
/// Bu yüzden Standard'ın anahtarları her görünümde açıkça yazılır; sade geceden çıkınca renk ve binalar geri gelir.
///
/// **Özel onsarj stili** Mapbox Studio'da tasarlandığında yalnızca buradaki stil adresleri değişir; `MapView` ve
/// ekran kodu değişmez.
public struct MapStyle: Sendable, Equatable {
    /// Bir temanın görünümü: stil adresi ve Standard yapılandırması. `nil` olan anahtar stile yazılmaz.
    struct Appearance: Sendable, Equatable {
        let uri: StyleURI
        let lightPreset: StandardLightPreset
        var theme: StandardTheme?
        var show3dObjects: Bool?
    }

    let light: Appearance
    let dark: Appearance

    /// Mapbox Standard: açık temada gündüz, koyu temada gece ışığı; renkli ve 3B nesneli.
    public static let standard = standard(simplifiedNight: false)

    /// Mapbox Standard; `simplifiedNight` ise koyu temada renksiz ve 3B nesnesiz.
    public static func standard(simplifiedNight: Bool) -> MapStyle {
        MapStyle(
            light: Appearance(uri: .standard, lightPreset: .day, theme: .default, show3dObjects: true),
            dark: Appearance(
                uri: .standard,
                lightPreset: .night,
                theme: simplifiedNight ? .monochrome : .default,
                show3dObjects: !simplifiedNight
            )
        )
    }

    /// Mapbox Standard Satellite: uydu görüntüsü; açık temada gündüz, koyu temada gece ışığı.
    public static let satellite = MapStyle(
        light: Appearance(uri: .standardSatellite, lightPreset: .day),
        dark: Appearance(uri: .standardSatellite, lightPreset: .night)
    )

    /// Verilen temanın Mapbox stil tanımı.
    ///
    /// Adres aynı kaldıkça (tema değişimi, sade gece) stil yeniden yüklenmez; yalnızca yapılandırma değişir ve harita
    /// yerinde, kesintisiz geçiş yapar. Adres değişince (Standart ↔ Uydu) stil yeniden yüklenir; istasyon ve rota
    /// katmanları stil yüklenince yeniden kurulur (`StationLayer`, `RouteLayer`).
    func mapboxStyle(for colorScheme: ColorScheme) -> MapboxMaps.MapStyle {
        let appearance = colorScheme == .dark ? dark : light
        var configuration: JSONObject = ["lightPreset": .string(appearance.lightPreset.rawValue)]
        if let theme = appearance.theme {
            configuration["theme"] = .string(theme.rawValue)
        }
        if let show3dObjects = appearance.show3dObjects {
            configuration["show3dObjects"] = .boolean(show3dObjects)
        }
        return MapboxMaps.MapStyle(uri: appearance.uri, configuration: configuration)
    }
}
