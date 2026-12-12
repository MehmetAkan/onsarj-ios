import Foundation
import OnsarjDomain

/// Rota planlama tercihlerini `UserDefaults`'ta tek anahtarda JSON olarak saklar.
///
/// Kayıt yoksa veya çözülemiyorsa `RoutePreferences.default` döner. Kayıt biçimi backend'e önerilen biçimdir
/// (`RoutePreferencesDTO`, `Docs/Backend/route-preferences.md`); enum'ları dizge olarak tutar; okunurken
/// tanınmayan kaçınma değerleri atlanır (ör. ileride eklenip sonra kaldırılan bir tür), tanınmayan durak
/// stratejisi varsayılana (`optimal`) düşer. Tercih edilen ağlar eski biçimde (`{"id": …, "isStrong": …}`,
/// güçlü tercih kaldırılmadan önce) kayıtlıysa yalnızca kimlik okunur.
///
/// **Eşzamanlılık:** `UserDefaultsBatteryLevelStore` ile aynı yaklaşım: depo yalnızca suite adını
/// tutar ve her çağrıda `UserDefaults`'u o adla açar; `@unchecked Sendable` kullanılmaz.
public struct UserDefaultsRoutePreferencesStore: RoutePreferencesStoring {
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
        return record.preferences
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
