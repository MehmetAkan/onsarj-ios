import Foundation
import OnsarjDomain
import Testing

@testable import PlaceDetailFeature

/// Yer kartının ayrıntı bölümü: istek, durumlar ve yüklenemeyen fotoğrafın gizlenmesi.
@MainActor
@Suite("Yer kartı ayrıntısı")
struct PlaceDetailsModelTests {
    /// Verilen sonucu dönen ve istekleri kaydeden sağlayıcı.
    actor Provider: PlaceDetailsProviding {
        let result: Result<PlaceDetails, PlaceSearchError>
        private(set) var requests: [String] = []

        init(_ result: Result<PlaceDetails, PlaceSearchError>) {
            self.result = result
        }

        func details(name: String, coordinate: GeoCoordinate) async throws -> PlaceDetails {
            requests.append(name)
            return try result.get()
        }
    }

    private static let point = RoutePoint(
        kind: .place(
            name: "Anıtkabir", subtitle: nil, coordinate: GeoCoordinate(latitude: 39.9255, longitude: 32.8369)))
    nonisolated private static let photos = [
        PlacePhoto(url: URL(filePath: "/a.jpg"), attribution: "A"),
        PlacePhoto(url: URL(filePath: "/b.jpg"), attribution: "B"),
    ]

    nonisolated private static func details(photos: [PlacePhoto] = photos, rating: Double? = 4.9) -> PlaceDetails {
        PlaceDetails(
            name: "Anıtkabir", address: nil, phone: nil, website: nil, hours: nil, rating: rating, photos: photos,
            attributions: [PlaceAttribution(text: "© Mapbox", url: nil)])
    }

    @Test("Bilgi gelince gösterilir; yüklenemeyen fotoğraf şeritten çıkar")
    func loaded() async {
        let provider = Provider(.success(Self.details()))
        let model = PlaceDetailsModel(point: Self.point, provider: provider)
        #expect(model.state == .loading)
        await model.load()
        #expect(model.state == .loaded(Self.details()))
        #expect(await provider.requests == ["Anıtkabir"])
        model.photoFailed(Self.photos[0])
        #expect(model.visiblePhotos == [Self.photos[1]])
    }

    @Test(
        "Eşleşme yok, hata ya da gösterilecek bilgi yok: bölüm boş",
        arguments: [
            Result<PlaceDetails, PlaceSearchError>.failure(.notFound), .failure(.offline), .failure(.unavailable),
            .success(details(photos: [], rating: nil)),
        ])
    func unavailable(result: Result<PlaceDetails, PlaceSearchError>) async {
        let model = PlaceDetailsModel(point: Self.point, provider: Provider(result))
        await model.load()
        #expect(model.state == .unavailable)
        #expect(model.visiblePhotos.isEmpty)
    }

    @Test("Adı olmayan noktada istek atılmaz")
    func unnamed() async {
        let provider = Provider(.success(Self.details()))
        let point = RoutePoint(
            kind: .place(name: "", subtitle: nil, coordinate: GeoCoordinate(latitude: 39.9, longitude: 32.8)))
        let model = PlaceDetailsModel(point: point, provider: provider)
        await model.load()
        #expect(model.state == .unavailable)
        #expect(await provider.requests.isEmpty)
    }
}
