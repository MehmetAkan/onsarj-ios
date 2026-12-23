// Geçici veri (K-23, K-26): backend hazır olana kadar değil, UI testleri ve `-onsarjBackend fixture` için. Yanıtlar
// sözleşmedeki `PlaceDetails` şemasındadır; adlar ve koordinatlar ÖRNEKTİR.
#if DEBUG
import Foundation
import Networking
import OnsarjDomain

/// `GET /places/details` fixture'ı (`FixturePlaceBackend`'in parçası). Sunucu gibi katı eşler: ad aynı (büyük-küçük
/// harf ve aksan duyarsız) ve nokta 100 m içinde olmalı; aksi halde `404 not_found`. Ad boşsa ya da koordinat yoksa
/// `422`. Fotoğraf adresleri hiç açılmayan bir alan adındadır (`.invalid`): yüklenemeyen fotoğrafın gizlenmesi de
/// böylece sınanır ve testler ağa çıkmaz.
enum FixturePlaceDetails {
    struct Entry: Sendable {
        let name: String
        let coordinate: GeoCoordinate
        let json: String
    }

    static let matchRadiusMeters = 100.0

    static let entries = [
        Entry(name: "Anıtkabir", coordinate: GeoCoordinate(latitude: 39.9255, longitude: 32.8369), json: anitkabir),
        Entry(
            name: "Ankara Bilkent Şehir Hastanesi", coordinate: GeoCoordinate(latitude: 39.9590, longitude: 32.7590),
            json: hospital),
    ]

    static func respond(to query: [String: String]) -> FixtureTransport.Response {
        guard let name = query["name"]?.trimmingCharacters(in: .whitespaces), !name.isEmpty,
            let longitude = query["longitude"].flatMap(Double.init),
            let latitude = query["latitude"].flatMap(Double.init)
        else { return .error(422, code: "validation_failed") }
        let point = GeoCoordinate(latitude: latitude, longitude: longitude)
        let matches = entries.filter {
            $0.name.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
                && GeoDistance.kilometers(from: point, to: $0.coordinate) * 1_000 <= matchRadiusMeters
        }
        guard matches.count == 1, let entry = matches.first else { return .error(404, code: "not_found") }
        return FixtureTransport.Response(status: 200, body: Data(entry.json.utf8))
    }

    private static let anitkabir = """
        {
          "id": "fixture.anitkabir",
          "name": "Anıtkabir",
          "category": "museum",
          "address": "Mebusevleri, Anıt Cd., 06570 Çankaya/Ankara",
          "longitude": 32.8369,
          "latitude": 39.9255,
          "phone": "+903122311861",
          "website": "https://www.anitkabir.tsk.tr",
          "opening_hours": {
            "text": "Mo-Su 09:00-17:00",
            "is_24_7": false,
            "open_now": true,
            "weekly": [
              {"day": "mo", "intervals": [{"open": "09:00", "close": "17:00"}]},
              {"day": "tu", "intervals": [{"open": "09:00", "close": "17:00"}]},
              {"day": "we", "intervals": [{"open": "09:00", "close": "17:00"}]},
              {"day": "th", "intervals": [{"open": "09:00", "close": "17:00"}]},
              {"day": "fr", "intervals": [{"open": "09:00", "close": "17:00"}]},
              {"day": "sa", "intervals": [{"open": "09:00", "close": "17:00"}]},
              {"day": "su", "intervals": []}
            ],
            "source": "osm",
            "attribution": "© OpenStreetMap katkıcıları"
          },
          "rating": {"average": 4.9, "count": null},
          "reviews": [],
          "photos": [
            {
              "url": "https://fixture.invalid/anitkabir-1.jpg",
              "width": 1200,
              "height": 800,
              "attribution": "Örnek Yazar, CC BY-SA 4.0, Wikimedia Commons"
            }
          ],
          "attributions": [
            {"text": "© Mapbox", "url": "https://www.mapbox.com/about/maps/"},
            {"text": "© OpenStreetMap katkıcıları", "url": "https://www.openstreetmap.org/copyright"}
          ],
          "provider": "mapbox"
        }
        """

    private static let hospital = """
        {
          "id": "node/123",
          "name": "Ankara Bilkent Şehir Hastanesi",
          "category": "hospital",
          "address": "Üniversiteler, 1604. Cd. No:9, 06800 Çankaya/Ankara",
          "longitude": 32.7590,
          "latitude": 39.9590,
          "phone": null,
          "website": null,
          "opening_hours": {
            "text": "24/7",
            "is_24_7": true,
            "open_now": true,
            "weekly": null,
            "source": "osm",
            "attribution": "© OpenStreetMap katkıcıları"
          },
          "rating": null,
          "reviews": [],
          "photos": [],
          "attributions": [
            {"text": "© OpenStreetMap katkıcıları", "url": "https://www.openstreetmap.org/copyright"}
          ],
          "provider": "osm"
        }
        """
}
#endif
