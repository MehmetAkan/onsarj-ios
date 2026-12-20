#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import SavedPlacesService

/// Kayıtlı yerler: gerçek istemci (`RemoteSavedPlaces`) bellekteki sunucuya (`FixtureTransport`) bağlı.
@Suite("Kayıtlı yerler")
struct SavedPlacesTests {
    /// 9 Aralık 2026, 15:00 (İstanbul).
    private static let afternoon = Date(timeIntervalSince1970: 1_796_817_600)
    private static let kadikoy = GeoCoordinate(latitude: 40.9903, longitude: 29.0290)
    private static let levent = GeoCoordinate(latitude: 41.0822, longitude: 29.0107)

    private let saved: RemoteSavedPlaces

    init() {
        let backend = FixtureSavedPlaceBackend(limit: 2, now: { Self.afternoon })
        let client = APIClient(
            configuration: FixtureTransport.configuration, transport: FixtureTransport(routes: backend.routes),
            tokens: StaticTokens())
        saved = RemoteSavedPlaces(client: client)
    }

    @Test("Kaydedilen yer alanlarını taşır; ad kırpılır, boş adres gönderilmez")
    func saveFields() async throws {
        let place = try await saved.save(.other, name: "  Annemler ", address: "  ", coordinate: Self.kadikoy)
        #expect(place.kind == .other)
        #expect(place.name == "Annemler")
        #expect(place.address == nil)
        #expect(place.coordinate == Self.kadikoy)
        #expect(place.createdAt == Self.afternoon)
    }

    @Test("Liste önce ev ve iş, sonra eklenme sırasıyla; yeni ev eskisinin yerini alır")
    func orderAndUniqueHome() async throws {
        let first = try await saved.save(.other, name: "Spor", address: nil, coordinate: Self.levent)
        let work = try await saved.save(.work, name: "Ofis", address: "Levent", coordinate: Self.levent)
        _ = try await saved.save(.home, name: "Eski ev", address: nil, coordinate: Self.levent)
        let home = try await saved.save(.home, name: "Yeni ev", address: "Kadıköy", coordinate: Self.kadikoy)
        let list = try await saved.savedPlaces()
        #expect(list.map(\.id) == [home.id, work.id, first.id])
        #expect(list.first?.address == "Kadıköy")
    }

    @Test("Sınır dolunca diğer yer listFull; ev ve iş sınıra takılmaz; geçersiz ad invalidName")
    func saveErrors() async throws {
        await #expect(throws: SavedPlaceError.invalidName) {
            try await saved.save(.other, name: " ", address: nil, coordinate: Self.kadikoy)
        }
        _ = try await saved.save(.other, name: "1", address: nil, coordinate: Self.kadikoy)
        _ = try await saved.save(.other, name: "2", address: nil, coordinate: Self.kadikoy)
        await #expect(throws: SavedPlaceError.listFull) {
            try await saved.save(.other, name: "3", address: nil, coordinate: Self.kadikoy)
        }
        _ = try await saved.save(.home, name: "Ev", address: nil, coordinate: Self.kadikoy)
    }

    @Test("Yeniden adlandırma türü korur; silinen kayıt notFound")
    func renameAndDelete() async throws {
        let home = try await saved.save(.home, name: "Eski", address: nil, coordinate: Self.kadikoy)
        let renamed = try await saved.rename(home.id, to: "Yeni")
        #expect(renamed.name == "Yeni")
        #expect(renamed.kind == .home)
        try await saved.delete(home.id)
        #expect(try await saved.savedPlaces().isEmpty)
        await #expect(throws: SavedPlaceError.notFound) { try await saved.delete(home.id) }
        await #expect(throws: SavedPlaceError.notFound) { _ = try await saved.rename(home.id, to: "X") }
    }

    @Test("Eşleme: bilinmeyen tür ya da geçersiz koordinatlı kayıt atlanır")
    func mapperDropsInvalid() {
        let record = { (kind: String, latitude: Double) in
            SavedPlaceDTO(
                id: "p", kind: kind, name: "Ad", address: "", longitude: 29, latitude: latitude,
                createdAt: "2026-12-09T12:00:00Z")
        }
        let list = SavedPlaceListDTO(places: [record("home", 41), record("garage", 41), record("work", 120)])
        let places = SavedPlaceMapper.places(from: list)
        #expect(places.map(\.kind) == [.home])
        #expect(places.first?.address == nil)
    }

    @Test("Hata eşlemesi: bağlantı → offline, 403 kayıt → registrationRequired, 500 → unavailable")
    func errorMapping() {
        let server = { (status: Int, code: String) in
            APIError.server(
                APIServerError(
                    code: APIErrorCode(rawValue: code), message: "", fields: [:], requestID: nil, httpStatus: status,
                    retryAfter: nil))
        }
        #expect(RemoteSavedPlaces.mapped(.offline) == .offline)
        #expect(RemoteSavedPlaces.mapped(server(403, "registration_required")) == .registrationRequired)
        #expect(RemoteSavedPlaces.mapped(server(409, "saved_places_full")) == .listFull)
        #expect(RemoteSavedPlaces.mapped(server(500, "internal")) == .unavailable)
    }
}
#endif
