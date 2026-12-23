import Networking

/// Rota tercihleri uç noktaları (`Docs/Backend/onsarj-api.json`, "Rota tercihleri"). İkisi de oturumun token'ıyla
/// gider; misafir oturumu da kaydedebilir.
enum RoutePreferencesRequests {
    static let path = "/me/route-preferences"

    /// `GET /me/route-preferences` → `200 StoredRoutePreferences`; kayıt yoksa varsayılanlar ve `updated_at: null`.
    static func get() -> APIRequest<StoredRoutePreferencesDTO> {
        APIRequest(method: .get, path: path)
    }

    /// `PUT /me/route-preferences` → `200 StoredRoutePreferences` (sunucunun düzelttiği hal).
    static func put(_ preferences: UserRoutePreferencesDTO) throws -> APIRequest<StoredRoutePreferencesDTO> {
        try APIRequest(method: .put, path: path, jsonBody: preferences)
    }
}
