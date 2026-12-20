import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import PlaceService

@Suite("Yer araması: backend üzerinden")
struct RemotePlaceSearchTests {
    private static let suggestJSON =
        #"{"places":[{"id":"p-izmir","name":"İzmir","address":"Türkiye","category":"place","longitude":null,"#
        + #""latitude":null,"distance_m":358150},{"id":"p-bos","name":"  ","address":"x"},"#
        + #"{"id":"p-migros","name":"Migros","address":" ","category":"poi"}]}"#
    private static let retrieveJSON =
        #"{"id":"p-izmir","name":"İzmir","address":"İzmir, Türkiye","category":"place","longitude":27.13107,"#
        + #""latitude":38.422455}"#

    private static func ok(_ request: APIRecorder.Request) -> URLProtocolStub.Reply {
        URLProtocolStub.Reply(200, json: request.path.hasPrefix("/places/retrieve/") ? retrieveJSON : suggestJSON)
    }

    @Test("Öneriler: sorgu, oturum belirteci ve konum gider; kimliği ya da adı boş öneri atlanır; uzaklık km")
    func suggestions() async throws {
        let recorder = try APIRecorder(route: Self.ok)
        let search = RemotePlaceSearch(client: recorder.client)
        await search.beginSession()

        let near = GeoCoordinate(latitude: 36.8969, longitude: 30.7133)
        let suggestions = try await search.suggestions(for: "İzmir", near: near)

        let request = try #require(recorder.recorded.first)
        #expect(request.method == "GET" && request.path == "/places/suggest")
        #expect(request.query["q"] == "İzmir")
        #expect(request.query["longitude"] == "30.7133" && request.query["latitude"] == "36.8969")
        #expect(UUID(uuidString: request.query["session_token"] ?? "") != nil)
        #expect(suggestions.map(\.id.rawValue) == ["p-izmir", "p-migros"])
        #expect(suggestions[0].subtitle == "Türkiye" && suggestions[0].category == "place")
        #expect(suggestions[0].distanceKm == 358.15)
        #expect(suggestions[1].subtitle == nil && suggestions[1].distanceKm == nil)

        _ = try await search.suggestions(for: "İzmir", near: nil)
        #expect(recorder.recorded.last?.query.keys.sorted() == ["q", "session_token"])
    }

    @Test("Oturum belirteci önerilerde ve çözmede aynı; çözmeden sonra ve yeni sayfada yenilenir")
    func sessionToken() async throws {
        let recorder = try APIRecorder(route: Self.ok)
        let search = RemotePlaceSearch(client: recorder.client)
        await search.beginSession()

        _ = try await search.suggestions(for: "İz", near: nil)
        _ = try await search.suggestions(for: "İzmir", near: nil)
        let point = try await search.resolve(PlaceSuggestion.ID("p-izmir"))
        _ = try await search.suggestions(for: "Ankara", near: nil)
        await search.beginSession()
        _ = try await search.suggestions(for: "Ankara", near: nil)

        let tokens = recorder.recorded.map { $0.query["session_token"] ?? "" }
        #expect(tokens[0] == tokens[1] && tokens[1] == tokens[2])
        #expect(tokens[3] != tokens[2])
        #expect(tokens[4] != tokens[3])
        #expect(recorder.recorded[2].path == "/places/retrieve/p-izmir")
        guard case .place(let name, let subtitle, let coordinate) = point.kind else {
            Issue.record("Yer bekleniyordu: \(point.kind)")
            return
        }
        #expect(name == "İzmir" && subtitle == "İzmir, Türkiye")
        #expect(coordinate == GeoCoordinate(latitude: 38.422455, longitude: 27.13107))
    }

    @Test("Çözülen yerde koordinat yoksa bulunamadı; belirteç yenilenmez")
    func resolveWithoutCoordinate() async throws {
        let recorder = try APIRecorder { _ in
            URLProtocolStub.Reply(200, json: #"{"id":"p","name":"Yer","address":"a"}"#)
        }
        let search = RemotePlaceSearch(client: recorder.client)
        await #expect(throws: PlaceSearchError.notFound) { try await search.resolve(PlaceSuggestion.ID("p")) }
        _ = try? await search.resolve(PlaceSuggestion.ID("p"))
        let tokens = recorder.recorded.map { $0.query["session_token"] }
        #expect(tokens[0] == tokens[1])
    }

    @Test(
        "Hatalar: 401 yetkisiz, 404 bulunamadı, 422 geçersiz, 500 kullanılamıyor, bozuk gövde çözülemedi",
        arguments: [
            (401, "unauthenticated", PlaceSearchError.unauthorized),
            (404, "not_found", .notFound),
            (422, "validation_failed", .invalidRequest),
            (500, "internal_error", .unavailable),
        ])
    func errors(status: Int, code: String, expected: PlaceSearchError) async throws {
        let recorder = try APIRecorder { _ in APIRecorder.error(status, code: code) }
        let search = RemotePlaceSearch(client: recorder.client)
        await #expect(throws: expected) { try await search.suggestions(for: "İzmir", near: nil) }
        await #expect(throws: expected) { try await search.resolve(PlaceSuggestion.ID("p")) }

        let broken = try APIRecorder { _ in URLProtocolStub.Reply(200, json: "{") }
        await #expect(throws: PlaceSearchError.invalidResponse) {
            try await RemotePlaceSearch(client: broken.client).suggestions(for: "İzmir", near: nil)
        }
    }

    @Test(
        "429 ve 503: Retry-After süresince istek atılmaz, aynı hata döner",
        arguments: [
            (429, "rate_limited", PlaceSearchError.rateLimited),
            (503, "search_unavailable", .unavailable),
        ])
    func retryAfter(status: Int, code: String, expected: PlaceSearchError) async throws {
        let recorder = try APIRecorder { _ in APIRecorder.error(status, code: code, headers: ["Retry-After": "60"]) }
        let search = RemotePlaceSearch(client: recorder.client)

        await #expect(throws: expected) { try await search.suggestions(for: "İzmir", near: nil) }
        await #expect(throws: expected) { try await search.suggestions(for: "İzmir", near: nil) }
        await #expect(throws: expected) { try await search.resolve(PlaceSuggestion.ID("p")) }

        #expect(recorder.recorded.count == 1)
    }

    @Test("Retry-After yoksa bekleme olmaz; sonraki istek atılır")
    func rateLimitWithoutRetryAfter() async throws {
        let recorder = try APIRecorder { _ in APIRecorder.error(429, code: "rate_limited") }
        let search = RemotePlaceSearch(client: recorder.client)
        await #expect(throws: PlaceSearchError.rateLimited) { try await search.suggestions(for: "İz", near: nil) }
        await #expect(throws: PlaceSearchError.rateLimited) { try await search.suggestions(for: "İz", near: nil) }
        #expect(recorder.recorded.count == 2)
    }

    @Test("Ters geocoding: konum gider, oturum belirteci gitmez; ad ve adres yanıttan, koordinat iğneden")
    func reverse() async throws {
        let recorder = try APIRecorder { _ in URLProtocolStub.Reply(200, json: Self.retrieveJSON) }
        let search = RemotePlaceSearch(client: recorder.client)
        let pin = GeoCoordinate(latitude: 38.4231, longitude: 27.1309)

        let point = try await search.address(at: pin)

        let request = try #require(recorder.recorded.first)
        #expect(request.method == "GET" && request.path == "/places/reverse")
        #expect(request.query == ["longitude": "27.1309", "latitude": "38.4231"])
        #expect(point.displayName == "İzmir" && point.subtitle == "İzmir, Türkiye" && point.coordinate == pin)
    }

    @Test("Ters geocoding: adsız yanıt ve 404 bulunamadı")
    func reverseNotFound() async throws {
        let unnamed = try APIRecorder { _ in URLProtocolStub.Reply(200, json: #"{"name":" ","address":"a"}"#) }
        let pin = GeoCoordinate(latitude: 1, longitude: 1)
        await #expect(throws: PlaceSearchError.notFound) {
            try await RemotePlaceSearch(client: unnamed.client).address(at: pin)
        }
        let missing = try APIRecorder { _ in
            URLProtocolStub.Reply(404, json: #"{"error":{"code":"not_found","message":"x","request_id":"r"}}"#)
        }
        await #expect(throws: PlaceSearchError.notFound) {
            try await RemotePlaceSearch(client: missing.client).address(at: pin)
        }
    }
}
