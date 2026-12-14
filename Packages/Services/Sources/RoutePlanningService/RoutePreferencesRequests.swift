import Networking

/// Rota tercihleri uç noktaları (`Docs/Backend/onsarj-api.json`, "Rota tercihleri"). İkisi de oturumun token'ıyla
/// gider; misafir oturumu da kaydedebilir.
enum RoutePreferencesRequests {
    static let path = "/me/route-preferences"

    /// `GET /me/route-preferences` → `200 RoutePreferences`; kayıt yoksa varsayılanlar.
    static func get() -> APIRequest<UserRoutePreferencesDTO> {
        APIRequest(method: .get, path: path)
    }

    /// `PUT /me/route-preferences` → `200 RoutePreferences` (sunucunun düzelttiği hal).
    static func put(_ preferences: UserRoutePreferencesDTO) throws -> APIRequest<UserRoutePreferencesDTO> {
        try APIRequest(method: .put, path: path, jsonBody: preferences)
    }
}
