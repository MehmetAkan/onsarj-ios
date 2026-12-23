// Şemalar: `SavedPlace`, `SavedPlaceCreate`, `SavedPlaceUpdate` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import Foundation

/// `SavedPlace`. Alanlar isteğe bağlı çözülür; eksik zorunlu alan eşlemede kaydı geçersiz kılar.
struct SavedPlaceDTO: Codable, Equatable {
    let id: String?
    let kind: String?
    let name: String?
    let address: String?
    let longitude: Double?
    let latitude: Double?
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
        case id, kind, name, address, longitude, latitude
        case createdAt = "created_at"
    }
}

/// `GET /me/saved-places` yanıtı.
struct SavedPlaceListDTO: Codable, Equatable {
    let places: [SavedPlaceDTO]?
}

/// `POST /me/saved-places` gövdesi. Adres yoksa alan gönderilmez.
struct SavedPlaceCreateDTO: Codable, Equatable {
    let kind: String
    let name: String
    let address: String?
    let longitude: Double
    let latitude: Double
}

/// `PATCH /me/saved-places/{id}` gövdesi; istemci yalnızca adı değiştirir.
struct SavedPlaceRenameDTO: Codable, Equatable {
    let name: String
}
