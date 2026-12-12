import MapboxMaps
import SwiftUI
import Testing

@testable import MapEngine

@Suite("MapStyle")
struct MapStyleTests {
    @Test("Açık temada Standard stil gündüz ışığıyla, renkli ve 3B nesneli yüklenir")
    func lightSchemeUsesDayPreset() {
        let style = MapEngine.MapStyle.standard.mapboxStyle(for: .light)

        #expect(style == MapboxMaps.MapStyle.standard(theme: .default, lightPreset: .day, show3dObjects: true))
    }

    @Test("Koyu temada Standard stil gece ışığıyla, renkli ve 3B nesneli yüklenir")
    func darkSchemeUsesNightPreset() {
        let style = MapEngine.MapStyle.standard.mapboxStyle(for: .dark)

        #expect(style == MapboxMaps.MapStyle.standard(theme: .default, lightPreset: .night, show3dObjects: true))
    }

    @Test("Sade gece koyu temada renksiz ve 3B nesnesiz gece haritasıdır")
    func simplifiedNightInDarkScheme() {
        let style = MapEngine.MapStyle.standard(simplifiedNight: true).mapboxStyle(for: .dark)

        #expect(style == MapboxMaps.MapStyle.standard(theme: .monochrome, lightPreset: .night, show3dObjects: false))
    }

    @Test("Sade gece açık temada etkisizdir: Standart'ın gündüz haritası")
    func simplifiedNightInLightScheme() {
        let simplified = MapEngine.MapStyle.standard(simplifiedNight: true).mapboxStyle(for: .light)

        #expect(simplified == MapEngine.MapStyle.standard.mapboxStyle(for: .light))
    }

    @Test("Uydu, Standard Satellite stilidir; ışık ön ayarı temayı izler", arguments: [ColorScheme.light, .dark])
    func satelliteFollowsScheme(_ scheme: ColorScheme) {
        let style = MapEngine.MapStyle.satellite.mapboxStyle(for: scheme)
        let preset: StandardLightPreset = scheme == .dark ? .night : .day

        #expect(style == MapboxMaps.MapStyle.standardSatellite(lightPreset: preset))
    }

    @Test("Tema değişimi ve sade gece stil adresini değiştirmez; harita yeniden yüklenmez")
    func standardVariantsShareStyleURI() {
        let standard = MapEngine.MapStyle.standard
        let simplified = MapEngine.MapStyle.standard(simplifiedNight: true)

        #expect(Set([standard.light.uri, standard.dark.uri, simplified.light.uri, simplified.dark.uri]).count == 1)
        #expect(MapEngine.MapStyle.satellite.dark.uri != standard.dark.uri)
    }
}
