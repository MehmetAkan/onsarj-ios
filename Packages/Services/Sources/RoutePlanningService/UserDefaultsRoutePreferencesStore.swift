import Foundation
import OnsarjDomain

/// Rota tercihlerinin cihazdaki eski kaydı: `UserDefaults`'ta tek anahtarda JSON. Tercihlerin deposu
/// `RemoteRoutePreferencesStore`'dur; bu kayıt yalnızca backend'den önce cihazda saklanmış tercihleri ve kalıcı
/// kaçınılan istasyonları tutar. Depo onları bir kez backend'e taşır ve kaydı siler (API-6e); yeni kayıt yazılmaz.
///
/// Kayıt yoksa veya çözülemiyorsa `RoutePreferences.default` döner. Kayıt biçimi `RoutePreferencesDTO`'dur
/// (`Docs/Backend/route-preferences.md`); enum'ları dizge olarak tutar; okunurken
/// tanınmayan kaçınma değerleri atlanır (ör. ileride eklenip sonra kaldırılan bir tür), tanınmayan durak
/// stratejisi varsayılana (`optimal`) düşer. Tercih edilen ağlar eski biçimde (`{"id": …, "isStrong": …}`,
/// güçlü tercih kaldırılmadan önce) kayıtlıysa yalnızca kimlik okunur.
///
/// **Eski ağ kimlikleri:** backend'den önceki fixture kimlikleri (`net_zes` gibi, UUID olmayan) okunurken atılır ve
/// kayıt temizlenmiş haliyle geri yazılır. Böylece geçiş bir kez olur; sonraki okumalarda atılacak kimlik kalmaz.
///
/// **Eşzamanlılık:** `UserDefaultsBatteryLevelStore` ile aynı yaklaşım: depo yalnızca suite adını
/// tutar ve her çağrıda `UserDefaults`'u o adla açar; `@unchecked Sendable` kullanılmaz.
public struct UserDefaultsRoutePreferencesStore: Sendable {
    static let key = "onsarj.routePreferences"

    private let suiteName: String?

    /// - Parameter suiteName: `UserDefaults` suite'i; `nil` uygulamanın standart deposudur.
    ///   Testler kendi suite'ini verir.
    public init(suiteName: String? = nil) {
        self.suiteName = suiteName
    }

    public func load() async -> RoutePreferences {
        guard let data = defaults()?.data(forKey: Self.key),
            let record = try? JSONDecoder().decode(RoutePreferencesDTO.self, from: data)
        else {
            return .default
        }
        let stored = record.preferences
        let cleaned = Self.droppingLegacyNetworkIDs(stored)
        if cleaned != stored {
            await save(cleaned)
        }
        return cleaned
    }

    /// Ağ kimliklerinden UUID olmayanları atar (sözleşmede ağ kimliği `uuid`).
    static func droppingLegacyNetworkIDs(_ preferences: RoutePreferences) -> RoutePreferences {
        let isUUID = { (id: ChargingNetwork.ID) in UUID(uuidString: id.rawValue) != nil }
        return RoutePreferences(
            chargeStops: preferences.chargeStops,
            avoid: preferences.avoid,
            preferredNetworks: preferences.preferredNetworks.filter(isUUID),
            avoidedNetworks: preferences.avoidedNetworks.filter(isUUID),
            avoidedStationIDs: preferences.avoidedStationIDs
        )
    }

    public func save(_ preferences: RoutePreferences) async {
        guard let data = try? JSONEncoder().encode(RoutePreferencesDTO(preferences)) else { return }
        defaults()?.set(data, forKey: Self.key)
    }

    /// Kaydı siler; sonraki okuma `RoutePreferences.default` döner.
    public func reset() {
        defaults()?.removeObject(forKey: Self.key)
    }

    /// Suite adı geçersizse (uygulamanın paket kimliği gibi) `nil`; depo o zaman boş davranır.
    private func defaults() -> UserDefaults? {
        guard let suiteName else { return .standard }
        return UserDefaults(suiteName: suiteName)
    }
}
