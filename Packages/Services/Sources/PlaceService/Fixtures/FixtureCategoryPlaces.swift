// Geçici veri (K-23, K-26): backend hazır olana kadar değil, UI testleri ve `-onsarjBackend fixture` için. Yanıtlar
// sözleşmedeki `Place` şemasındadır; adlar ÖRNEKTİR, konumlar istenen noktanın çevresine yerleştirilir.
#if DEBUG
import Foundation
import Networking
import OnsarjDomain

/// `GET /places/categories/{category}` fixture'ı (`FixturePlaceBackend`'in parçası). Her türde üç örnek yer, istenen
/// noktanın çevresinde ve farklı uzaklıklarda döner (simülatörün konumu nerede olursa olsun liste dolu görünür);
/// `pharmacy` boş liste döner, böylece boş durum da sınanır. Bilinmeyen tür, eksik koordinat veya sınır dışı `limit`
/// sözleşmedeki gibi `422 validation_failed`.
enum FixtureCategoryPlaces {
    /// Örnek yerin istenen noktaya göre kayması (derece) ve adı.
    private struct Sample {
        let name: String
        let latitudeOffset: Double
        let longitudeOffset: Double
    }

    private static let limits = 1...25

    private static let offsets = [(0.004, 0.002), (-0.006, 0.009), (0.012, -0.011)]

    private static func names(of category: PlaceCategory) -> [String] {
        switch category {
        case .restaurant: ["Örnek Lokanta", "Örnek Kebapçı", "Örnek Balıkçı"]
        case .cafe: ["Örnek Kahve", "Örnek Pastane", "Örnek Çay Bahçesi"]
        case .mosque: ["Örnek Camii", "Örnek Mescidi", "Örnek Merkez Camii"]
        case .market: ["Örnek Market", "Örnek Bakkal", "Örnek Süpermarket"]
        case .pharmacy: []
        case .atm: ["Örnek Bankası ATM", "Örnek Katılım ATM", "Örnek Yatırım ATM"]
        case .hotel: ["Örnek Otel", "Örnek Pansiyon", "Örnek Butik Otel"]
        case .fuel: ["Örnek Akaryakıt", "Örnek Petrol", "Örnek Enerji"]
        }
    }

    /// Örnek yer: kimliği, adı, adresi ve konumu (`center`'ın çevresinde).
    struct Placed {
        let id: String
        let name: String
        let address: String
        let coordinate: GeoCoordinate
    }

    /// Türün örnek yerleri, `center`'a yakından uzağa; `pharmacy` boş. Rotada yer aramasının fixture'ı da kullanır.
    static func samples(of category: PlaceCategory, around center: GeoCoordinate) -> [Placed] {
        zip(names(of: category), offsets).enumerated()
            .map { index, sample in
                let (name, (latitudeOffset, longitudeOffset)) = sample
                return Placed(
                    id: "fixture-\(category.id)-\(index)", name: name, address: "Örnek Mahallesi",
                    coordinate: GeoCoordinate(
                        latitude: center.latitude + latitudeOffset, longitude: center.longitude + longitudeOffset))
            }
    }

    static func respond(to request: URLRequest, query: [String: String]) -> FixtureTransport.Response {
        guard let raw = FixtureTransport.pathSegments(of: request).last, let category = PlaceCategory(rawValue: raw),
            let longitude = query["longitude"].flatMap(Double.init),
            let latitude = query["latitude"].flatMap(Double.init),
            (-90...90).contains(latitude), (-180...180).contains(longitude),
            limits.contains(query["limit"].flatMap(Int.init) ?? 15)
        else { return .error(422, code: "validation_failed") }
        let center = GeoCoordinate(latitude: latitude, longitude: longitude)
        let places = samples(of: category, around: center)
            .map { sample in
                PlaceDTO(
                    id: sample.id, name: sample.name, address: sample.address, category: category.id,
                    longitude: sample.coordinate.longitude, latitude: sample.coordinate.latitude,
                    distanceMeters: GeoDistance.kilometers(from: center, to: sample.coordinate) * 1_000)
            }
        guard let data = try? APIJSON.encoder().encode(PlaceListDTO(places: places)) else {
            return .error(500, code: "internal_error")
        }
        return FixtureTransport.Response(status: 200, body: data)
    }
}
#endif
