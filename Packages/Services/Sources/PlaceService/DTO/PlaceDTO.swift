// Şema: `Place` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).

/// `GET /places/suggest` yanıtı: `{"places": [ ... ]}`.
struct PlaceListDTO: Codable {
    let places: [PlaceDTO]
}

/// `Place`: yer önerisi ya da çözülmüş yer. Önerilerde koordinat `null`'dır; `GET /places/retrieve/{id}` koordinatı
/// verir. Alanlar isteğe bağlı çözülür; eksik alan eşlemede (`PlaceMapper`) yakalanır. Sonuçlar cihazda kalıcı
/// saklanmaz.
struct PlaceDTO: Codable {
    /// Sağlayıcı kimliği; yalnızca `retrieve` için kullanılır.
    let id: String?
    let name: String?
    let address: String?
    let category: String?
    let longitude: Double?
    let latitude: Double?
    /// Arama merkezine uzaklık (m); merkez verilmediyse yok.
    let distanceMeters: Double?

    enum CodingKeys: String, CodingKey {
        case id, name, address, category, longitude, latitude
        case distanceMeters = "distance_m"
    }
}
