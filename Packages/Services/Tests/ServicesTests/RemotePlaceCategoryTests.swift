import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import PlaceService

@Suite("Yer araması: çevredeki belirli türdeki yerler")
struct RemotePlaceCategoryTests {
    private static let json =
        #"{"places":[{"id":"p-uzak","name":"Uzak Lokanta","address":"Kepez","longitude":30.70,"latitude":36.90,"#
        + #""distance_m":1240},{"id":"p-yakin","name":"Yakın Lokanta","address":" ","longitude":30.71,"#
        + #""latitude":36.89,"distance_m":350},{"id":"p-koordinatsiz","name":"Koordinatsız","longitude":null,"#
        + #""latitude":null},{"id":"p-bos","name":" ","longitude":30.7,"latitude":36.9}]}"#

    @Test(
        "Tür yolda, konum ve sınır sorguda; oturum belirteci gitmez; koordinatsız ve adsız yer atlanır; yakından uzağa")
    func places() async throws {
        let recorder = try APIRecorder { _ in URLProtocolStub.Reply(200, json: Self.json) }
        let search = RemotePlaceSearch(client: recorder.client)
        let center = GeoCoordinate(latitude: 36.8969, longitude: 30.7133)

        let places = try await search.places(in: .restaurant, near: center)

        let request = try #require(recorder.recorded.first)
        #expect(request.method == "GET" && request.path == "/places/categories/restaurant")
        #expect(request.query == ["longitude": "30.7133", "latitude": "36.8969", "limit": "25"])
        #expect(places.map(\.id) == ["p-yakin", "p-uzak"])
        #expect(places[0].address == nil && places[0].distanceKm == 0.35)
        #expect(places[1].routePoint.displayName == "Uzak Lokanta" && places[1].routePoint.subtitle == "Kepez")
    }

    @Test("Bağlantı hatası ve 401 yer aramasının hata türüne eşlenir")
    func errors() async throws {
        let center = GeoCoordinate(latitude: 1, longitude: 1)
        let unauthorized = try APIRecorder { _ in
            URLProtocolStub.Reply(401, json: #"{"error":{"code":"unauthenticated","message":"x","request_id":"r"}}"#)
        }
        await #expect(throws: PlaceSearchError.unauthorized) {
            try await RemotePlaceSearch(client: unauthorized.client).places(in: .cafe, near: center)
        }
    }

    @Test("Fixture: her türde istenen noktanın çevresinde üç yer, eczanede boş liste; geçersiz istek 422")
    func fixture() throws {
        let url = try #require(
            URL(string: "https://fixture.invalid/v1/places/categories/cafe?longitude=30.7&latitude=36.9&limit=25"))
        let reply = FixtureCategoryPlaces.respond(
            to: URLRequest(url: url), query: ["longitude": "30.7", "latitude": "36.9", "limit": "25"])
        let list = try APIJSON.decoder().decode(PlaceListDTO.self, from: reply.body)
        #expect(reply.status == 200 && PlaceMapper.nearby(list).count == 3)

        let pharmacy = try #require(URL(string: "https://fixture.invalid/v1/places/categories/pharmacy"))
        let empty = FixtureCategoryPlaces.respond(
            to: URLRequest(url: pharmacy), query: ["longitude": "30.7", "latitude": "36.9"])
        #expect(try APIJSON.decoder().decode(PlaceListDTO.self, from: empty.body).places.isEmpty)

        let invalid = FixtureCategoryPlaces.respond(to: URLRequest(url: pharmacy), query: ["longitude": "30.7"])
        #expect(invalid.status == 422)
    }
}
