import Foundation
import Networking
import OnsarjDomain

/// Kayıtlı yer uç noktaları (`Docs/Backend/saved-places.md`). Hepsi oturumun token'ıyla gider; yalnızca hesaplı
/// kullanıcıya açıktır (`403 registration_required`).
enum SavedPlaceRequests {
    static let listPath = "/me/saved-places"
    static let itemPath = "/me/saved-places/{id}"

    /// `GET /me/saved-places` → `200 { places }`: önce ev ve iş, sonra eklenme sırasıyla.
    static func list() -> APIRequest<SavedPlaceListDTO> {
        APIRequest(method: .get, path: listPath)
    }

    /// `POST /me/saved-places` → `201 SavedPlace`. Sınır dolunca `409 saved_places_full`.
    static func save(_ body: SavedPlaceCreateDTO) throws -> APIRequest<SavedPlaceDTO> {
        try APIRequest(method: .post, path: listPath, jsonBody: body)
    }

    /// `PATCH /me/saved-places/{id}` → `200 SavedPlace`.
    static func rename(_ id: SavedPlace.ID, to name: String) throws -> APIRequest<SavedPlaceDTO> {
        try APIRequest(
            method: .patch, path: itemPath, pathParameters: ["id": id.rawValue],
            jsonBody: SavedPlaceRenameDTO(name: name))
    }

    /// `DELETE /me/saved-places/{id}` → `204`.
    static func delete(_ id: SavedPlace.ID) -> APIRequest<EmptyResponse> {
        APIRequest(method: .delete, path: itemPath, pathParameters: ["id": id.rawValue])
    }
}
