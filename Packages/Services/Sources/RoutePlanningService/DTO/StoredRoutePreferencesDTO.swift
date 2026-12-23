// Şema: `StoredRoutePreferences` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import OnsarjDomain

/// `GET`/`PUT /me/route-preferences` yanıtı: tercih alanları (`UserRoutePreferencesDTO`) ve `updated_at`.
///
/// `updated_at` kullanıcı hiç kaydetmediyse `null`dır; değerler o zaman varsayılandır. Depo yalnızca kaydın olup
/// olmadığını kullanır (cihazdaki eski kaydın tek seferlik geçişi), bu yüzden alan tarih olarak çözülmez.
struct StoredRoutePreferencesDTO: Decodable, Equatable {
    let fields: UserRoutePreferencesDTO
    let updatedAt: String?

    enum CodingKeys: String, CodingKey {
        case updatedAt = "updated_at"
    }

    init(fields: UserRoutePreferencesDTO, updatedAt: String?) {
        self.fields = fields
        self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        fields = try UserRoutePreferencesDTO(from: decoder)
        updatedAt = try decoder.container(keyedBy: CodingKeys.self).decodeIfPresent(String.self, forKey: .updatedAt)
    }

    /// Kullanıcı tercihlerini en az bir kez kaydetmiş.
    var isStored: Bool {
        updatedAt != nil
    }

    var preferences: RoutePreferences {
        fields.preferences
    }
}
