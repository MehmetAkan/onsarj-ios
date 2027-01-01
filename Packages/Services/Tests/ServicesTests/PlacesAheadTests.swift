#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import Testing

@testable import PlaceService

/// API 1.7.0: yolculuğun planında aracın önündeki yerler (`GET /journeys/{id}/places-ahead`).
@Suite("Rotada yer araması (places-ahead)")
struct PlacesAheadTests {
    private static let journey = Journey.ID("jr_1")
    private static let plan = "4e0c7a10-0000-4000-8000-0000000000aa"
    private static let location = GeoCoordinate(latitude: 36.9, longitude: 30.7)

    private let ahead: RemotePlacesAhead

    init() {
        let client = APIClient(
            configuration: FixtureTransport.configuration,
            transport: FixtureTransport(
                routes: FixturePlacesAhead.routes { $0 == Self.journey.rawValue ? Self.plan : nil }),
            tokens: StaticTokens())
        ahead = RemotePlacesAhead(client: client)
    }

    @Test("İstek: yolculuğun yolu, tür, konum ve sınır; mesafe ve sapma varsayılanda bırakılır")
    func request() throws {
        let request = PlaceRequests.placesAhead(.fuel, aheadOf: Self.location, on: Self.journey)
        #expect(request.pathTemplate == "/journeys/{id}/places-ahead")
        #expect(request.path == "/journeys/jr_1/places-ahead")
        let query = Dictionary(uniqueKeysWithValues: request.query.map { ($0.name, $0.value ?? "") })
        #expect(query == ["category": "fuel", "longitude": "30.7", "latitude": "36.9", "limit": "25"])
    }

    @Test("Fixture: yolculuğun planıyla, rota boyunca yakından uzağa; eczane boş")
    func fixture() async throws {
        let found = try await ahead.places(in: .cafe, aheadOf: Self.location, on: Self.journey)
        #expect(found.planID == RoutePlan.ID(Self.plan))
        #expect(found.places.count == 3)
        let distances = found.places.map(\.distanceAlongRouteMeters)
        #expect(distances == distances.sorted())
        #expect(try await ahead.places(in: .pharmacy, aheadOf: Self.location, on: Self.journey).places.isEmpty)
    }

    @Test("Bilinmeyen yolculuk yolculuk bitti hatasıdır")
    func unknownJourney() async {
        await #expect(throws: PlacesAheadError.journeyEnded) {
            try await ahead.places(in: .cafe, aheadOf: Self.location, on: Journey.ID("jr_x"))
        }
    }

    @Test("Hata eşlemesi: rota dışı, plan yok, yolculuk bitti; diğerleri yer aramasının hataları")
    func errors() {
        #expect(Self.mapped(409, "off_route") as? PlacesAheadError == .offRoute)
        #expect(Self.mapped(409, "plan_unavailable") as? PlacesAheadError == .planUnavailable)
        #expect(Self.mapped(404, "not_found") as? PlacesAheadError == .journeyEnded)
        #expect(Self.mapped(429, "rate_limited") as? PlaceSearchError == .rateLimited)
        #expect(RemotePlacesAhead.mapped(.offline) as? PlaceSearchError == .offline)
    }

    @Test("Eşleme: eksik alanlı yer atlanır, sıra rota boyunca; planı olmayan yanıt çözülemez")
    func mapping() throws {
        let dto = PlacesAheadDTO(
            places: [
                Self.item("far", along: 9_000), Self.item("near", along: 1_200),
                PlaceAheadDTO(
                    id: "broken", name: "Eksik", address: nil, category: nil, brand: nil, longitude: 30.7,
                    latitude: 36.9, distanceAlongRouteMeters: nil, routeOffsetMeters: 10),
            ],
            routeBasis: PlacesAheadDTO.RouteBasis(planID: Self.plan, searchedUntilMeters: 100_000))
        let mapped = try PlaceMapper.placesAhead(dto)
        #expect(mapped.places.map(\.id) == ["near", "far"])
        #expect(mapped.places.first?.routeOffsetMeters == 50)
        #expect(throws: PlaceSearchError.invalidResponse) {
            try PlaceMapper.placesAhead(PlacesAheadDTO(places: [], routeBasis: nil))
        }
    }

    private static func item(_ id: String, along: Double) -> PlaceAheadDTO {
        PlaceAheadDTO(
            id: id, name: id, address: "Adres", category: "fuel", brand: "Örnek", longitude: 30.7, latitude: 36.9,
            distanceAlongRouteMeters: along, routeOffsetMeters: 50)
    }

    private static func mapped(_ status: Int, _ code: String) -> any Error {
        RemotePlacesAhead.mapped(
            .server(
                APIServerError(
                    code: APIErrorCode(rawValue: code), message: "", fields: [:], requestID: nil, httpStatus: status,
                    retryAfter: nil)))
    }
}
#endif
