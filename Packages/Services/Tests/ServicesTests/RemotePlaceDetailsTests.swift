#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import PlaceService

/// Haritada dokunulan yerin ayrıntısı: gerçek istemci (`RemotePlaceDetails`) sözleşme biçimindeki fixture sunucusuna
/// (`FixturePlaceBackend`) bağlı; hata kodları kayıt tutan istemciyle.
@Suite("Yer ayrıntısı")
struct RemotePlaceDetailsTests {
    private static let anitkabir = GeoCoordinate(latitude: 39.9255, longitude: 32.8369)
    private static let hospital = GeoCoordinate(latitude: 39.9590, longitude: 32.7590)

    private let details = RemotePlaceDetails(
        client: APIClient(
            configuration: FixtureTransport.configuration,
            transport: FixtureTransport(routes: FixturePlaceBackend().routes), tokens: StaticTokens()))

    @Test("Eşleşen yer: iletişim, saatler, puan, fotoğraf ve atıflar eşlenir; oy sayısı ve yorum yok")
    func matched() async throws {
        let place = try await details.details(name: "anıtkabir", coordinate: Self.anitkabir)
        #expect(place.name == "Anıtkabir")
        #expect(place.phone == "+903122311861")
        #expect(place.website?.absoluteString == "https://www.anitkabir.tsk.tr")
        #expect(place.rating == 4.9)
        #expect(place.photos.map(\.attribution) == ["Örnek Yazar, CC BY-SA 4.0, Wikimedia Commons"])
        #expect(place.attributions.map(\.text) == ["© Mapbox", "© OpenStreetMap katkıcıları"])
        let hours = try #require(place.hours)
        #expect(hours.isOpenNow == true && !hours.isAlwaysOpen)
        #expect(hours.weekly?.map(\.day) == Weekday.allCases)
        #expect(hours.weekly?.last?.intervals.isEmpty == true)
        #expect(hours.weekly?.first?.intervals.first?.opens == TimeOfDay(hour: 9, minute: 0))
        #expect(hours.attribution == "© OpenStreetMap katkıcıları")
        #expect(place.hasContent)
    }

    @Test("Yalnızca OpenStreetMap'ten gelen yer: 24 saat açık, haftalık liste, fotoğraf ve puan yok")
    func osmOnly() async throws {
        let place = try await details.details(name: "Ankara Bilkent Şehir Hastanesi", coordinate: Self.hospital)
        #expect(place.hours?.isAlwaysOpen == true && place.hours?.weekly == nil && place.hours?.text == "24/7")
        #expect(place.photos.isEmpty && place.rating == nil && place.phone == nil && place.website == nil)
    }

    @Test("Ad tutmuyor ya da yer 100 m'den uzak: notFound")
    func notMatched() async throws {
        await #expect(throws: PlaceSearchError.notFound) {
            try await details.details(name: "Big Chefs", coordinate: Self.anitkabir)
        }
        let far = GeoCoordinate(latitude: 39.9275, longitude: 32.8369)
        await #expect(throws: PlaceSearchError.notFound) {
            try await details.details(name: "Anıtkabir", coordinate: far)
        }
    }

    @Test("İstek: ad ve koordinat sorguda; ad 200 karakterle sınırlı")
    func request() async throws {
        let recorder = try APIRecorder { _ in APIRecorder.error(404, code: "not_found") }
        let provider = RemotePlaceDetails(client: recorder.client)
        let name = String(repeating: "a", count: 250)
        await #expect(throws: PlaceSearchError.notFound) {
            try await provider.details(name: name, coordinate: Self.anitkabir)
        }
        let sent = try #require(recorder.recorded.first)
        #expect(sent.method == "GET" && sent.path == "/places/details")
        #expect(sent.query["name"]?.count == 200)
        #expect(sent.query["longitude"] == "32.8369" && sent.query["latitude"] == "39.9255")
    }

    @Test("Sağlayıcı yok: unavailable")
    func unavailable() async throws {
        let recorder = try APIRecorder { _ in APIRecorder.error(503, code: "search_unavailable") }
        await #expect(throws: PlaceSearchError.unavailable) {
            try await RemotePlaceDetails(client: recorder.client).details(name: "Anıtkabir", coordinate: Self.anitkabir)
        }
    }

    @Test("Eşleme: geçersiz web sitesi ve https olmayan fotoğraf atlanır; bilinmeyen gün haftalık listeyi düşürür")
    func mapping() throws {
        let json = #"""
            {"name":"Yer","website":"ftp://x.com","photos":[{"url":"http://x.com/a.jpg","attribution":"A"},
            {"url":"https://x.com/b.jpg","attribution":" "}],"attributions":[{"text":"© X","url":""}],
            "opening_hours":{"text":"Mo 08:00-24:00","is_24_7":false,"open_now":null,
            "weekly":[{"day":"xx","intervals":[]}],"source":"osm","attribution":"© OSM"},
            "rating":{"average":7,"count":null},"reviews":[]}
            """#
        let dto = try JSONDecoder().decode(PlaceDetailsDTO.self, from: Data(json.utf8))
        let place = try #require(PlaceDetailsMapper.details(from: dto))
        #expect(place.website == nil && place.photos.isEmpty && place.rating == nil)
        #expect(place.attributions == [PlaceAttribution(text: "© X", url: nil)])
        #expect(place.hours?.weekly == nil && place.hours?.isOpenNow == nil && place.hours?.text == "Mo 08:00-24:00")
        #expect(PlaceDetailsMapper.time(from: "24:00") == TimeOfDay(hour: 24, minute: 0))
        #expect(PlaceDetailsMapper.time(from: "25:00") == nil)
        let empty = try JSONDecoder().decode(PlaceDetailsDTO.self, from: Data("{}".utf8))
        #expect(PlaceDetailsMapper.details(from: empty) == nil)
    }
}
#endif
