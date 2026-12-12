import SwiftUI

/// Haritanın türü (Ayarlar → Ekran ve görünüm → Harita).
public enum MapStyleKind: String, CaseIterable, Sendable {
    /// Standart harita; varsayılan.
    case standard
    /// Uydu görüntüsü.
    case satellite

    var titleKey: LocalizedStringKey {
        switch self {
        case .standard: "settings.map.standard"
        case .satellite: "settings.map.satellite"
        }
    }
}

/// Haritanın görünüm tercihi: tür ve sade gece haritası.
///
/// Cihazda (`UserDefaults`, iki anahtar) saklanan yerel bir arayüz tercihidir; sunucu verisi değildir, K-26 kapsamına
/// girmez. `AppearancePreference` ile aynı yaklaşım: Ayarlar ve uygulama kökü değeri aynı anahtarlardan `@AppStorage`
/// ile okur; kök onu haritaya anında verir. Tip Mapbox türü içermez; uygulama katmanı onu `MapEngine`'in stiline
/// çevirir, Mapbox'a çeviri yalnızca `MapEngine`'dedir.
public struct MapPreference: Equatable, Sendable {
    /// Harita türünün `UserDefaults` anahtarı (metin). Noktasız: `@AppStorage` değişikliği diğer okuyucuya da bildirir.
    public static let kindStorageKey = "mapStyleKind"
    /// Sade gece anahtarının `UserDefaults` anahtarı (`Bool`; yoksa veya `Bool` değilse kapalı).
    public static let simplifiedNightStorageKey = "simplifiedNightMap"

    public let kind: MapStyleKind
    /// Kullanıcının anahtardaki seçimi. Uydu seçiliyken saklı kalır ama uygulanmaz; Standart'a dönülünce geri gelir.
    public let simplifiedNight: Bool

    public init(kind: MapStyleKind, simplifiedNight: Bool) {
        self.kind = kind
        self.simplifiedNight = simplifiedNight
    }

    /// Saklanan değerlerden okur; tür yoksa veya tanınmıyorsa Standart.
    public init(storedKind: String?, simplifiedNight: Bool) {
        self.init(kind: storedKind.flatMap(MapStyleKind.init(rawValue:)) ?? .standard, simplifiedNight: simplifiedNight)
    }

    /// Sade gece anahtarı kullanılabilir mi. Uydu görüntüsü renksizleştirilemez; anahtar uyduda pasiftir.
    public var isSimplifiedNightAvailable: Bool {
        kind == .standard
    }

    /// Haritaya uygulanan sade gece. Yalnızca koyu görünümde etkilidir; açık temada harita Standart'la aynıdır.
    public var appliesSimplifiedNight: Bool {
        isSimplifiedNightAvailable && simplifiedNight
    }
}
