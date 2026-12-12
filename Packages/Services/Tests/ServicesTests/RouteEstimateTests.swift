import Foundation
import OnsarjDomain
import Testing

@testable import RoutePlanningService

@Suite("Ön rota: istek, eşleme ve fixture")
struct RouteEstimateTests {
    private static let antalya = GeoCoordinate(latitude: 36.8849, longitude: 30.7046)
    private static let karaman = GeoCoordinate(latitude: 37.1811, longitude: 33.2150)
    private static let gaziantep = GeoCoordinate(latitude: 37.0662, longitude: 37.3833)
    private static let ankara = GeoCoordinate(latitude: 39.9334, longitude: 32.8597)
    private static let konyaalti = GeoCoordinate(latitude: 36.8690, longitude: 30.6370)

    @Test("İstek gövdesi sıralı koordinat dizisidir")
    func requestBody() throws {
        let body = try JSONEncoder().encode(RouteEstimateRequestDTO([Self.antalya, Self.gaziantep]))
        let json = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let coordinates = try #require(json["coordinates"] as? [[String: Double]])
        #expect(json.keys.sorted() == ["coordinates"])
        #expect(
            coordinates == [["latitude": 36.8849, "longitude": 30.7046], ["latitude": 37.0662, "longitude": 37.3833]])
        #expect(RouteEstimateRequestDTO.path == "/routes/estimate")
    }

    @Test("Yanıt eşlemesi: GeoJSON [boylam, enlem] sırası")
    func mapping() throws {
        let json = """
            {"geometry": {"type": "LineString", "coordinates": [[30.7, 36.9], [37.4, 37.1, 520]]},
             "distanceKm": 712.4, "durationMinutes": 534}
            """
        let dto = try JSONDecoder().decode(RouteEstimateDTO.self, from: Data(json.utf8))
        let estimate = try RouteEstimateMapper.estimate(from: dto)
        #expect(
            estimate.geometry == [
                GeoCoordinate(latitude: 36.9, longitude: 30.7), GeoCoordinate(latitude: 37.1, longitude: 37.4),
            ])
        #expect(estimate.distanceKm == 712.4)
        #expect(estimate.durationMinutes == 534)
    }

    @Test(
        "Eksik veya geçersiz yanıt reddedilir",
        arguments: [
            #"{"distanceKm": 1, "durationMinutes": 1}"#,
            #"{"geometry": {"type": "Point", "coordinates": [[1, 1], [2, 2]]}, "#
                + #""distanceKm": 1, "durationMinutes": 1}"#,
            #"{"geometry": {"type": "LineString", "coordinates": [[1, 1]]}, "#
                + #""distanceKm": 1, "durationMinutes": 1}"#,
            #"{"geometry": {"type": "LineString", "coordinates": [[1, 95], [2, 2]]}, "#
                + #""distanceKm": 1, "durationMinutes": 1}"#,
            #"{"geometry": {"type": "LineString", "coordinates": [[1, 1], [2, 2]]}, "durationMinutes": 1}"#,
        ])
    func invalidResponse(json: String) throws {
        let dto = try JSONDecoder().decode(RouteEstimateDTO.self, from: Data(json.utf8))
        #expect(throws: RouteEstimateError.invalidResponse) { try RouteEstimateMapper.estimate(from: dto) }
    }

    @Test("Hazır rota: Antalya → Gaziantep kıyı yolu; uçlar istenen noktalardır")
    func knownCoastRoute() async throws {
        let estimate = try await FixtureRouteEstimator().estimate([Self.antalya, Self.gaziantep]).primary
        #expect(estimate.geometry.count > 50)
        #expect(estimate.geometry.first == Self.antalya)
        #expect(estimate.geometry.last == Self.gaziantep)
        // Kıyı yolu Alanya'dan (36.54, 32.00) geçer.
        let alanya = GeoCoordinate(latitude: 36.5440, longitude: 31.9990)
        #expect(estimate.geometry.contains { GeoDistance.kilometers(from: $0, to: alanya) < 1 })
        #expect((650...800).contains(estimate.distanceKm))
    }

    @Test("Hazır rota: Antalya → Karaman → Gaziantep, Karaman'dan geçer")
    func knownRouteViaKaraman() async throws {
        let estimate = try await FixtureRouteEstimator()
            .estimate([Self.antalya, Self.karaman, Self.gaziantep]).primary
        #expect(estimate.geometry.contains { GeoDistance.kilometers(from: $0, to: Self.karaman) < 1 })
        let alanya = GeoCoordinate(latitude: 36.5440, longitude: 31.9990)
        #expect(!estimate.geometry.contains { GeoDistance.kilometers(from: $0, to: alanya) < 10 })
    }

    @Test("Hazır rota ters sırada da eşleşir: Ankara → Antalya")
    func knownRouteReversed() async throws {
        let forward = try await FixtureRouteEstimator().estimate([Self.antalya, Self.ankara]).primary
        let backward = try await FixtureRouteEstimator().estimate([Self.ankara, Self.antalya]).primary
        #expect(backward.geometry == forward.geometry.reversed())
        #expect(abs(backward.distanceKm - forward.distanceKm) < 0.001)
    }

    @Test("Hazır rotaya uymayan noktalar: her noktadan geçen ara noktalı çizgi")
    func generatedLine() async throws {
        let coordinates = [Self.antalya, Self.konyaalti, Self.karaman]
        #expect(try FixtureRouteBackend.knownGeometry(for: coordinates) == nil)

        let estimate = try await FixtureRouteEstimator().estimate(coordinates).primary
        let perSegment = FixtureRouteBackend.pointsPerSegment
        #expect(estimate.geometry.count == 1 + 2 * perSegment)
        #expect(estimate.geometry[0] == Self.antalya)
        #expect(estimate.geometry[perSegment] == Self.konyaalti)
        #expect(estimate.geometry[2 * perSegment] == Self.karaman)
    }

    @Test("Mesafe çizginin uzunluğu, süre sabit ortalama hızdır")
    func distanceAndDuration() async throws {
        let estimate = try await FixtureRouteEstimator().estimate([Self.konyaalti, Self.karaman]).primary
        let straight = GeoDistance.kilometers(from: Self.konyaalti, to: Self.karaman)
        #expect(abs(estimate.distanceKm - FixtureRouteBackend.length(of: estimate.geometry)) < 0.001)
        #expect(estimate.distanceKm > straight)
        #expect(estimate.distanceKm < straight * 1.1)
        let expectedMinutes = estimate.distanceKm / FixtureRouteBackend.averageSpeedKmh * 60
        #expect(abs(estimate.durationMinutes - expectedMinutes) < 0.001)
    }

    @Test("Fixture alternatifleri: iki tane, deterministik, her istenen noktadan geçer, birincilden farklı")
    func fixtureAlternatives() async throws {
        let coordinates = [Self.antalya, Self.karaman, Self.gaziantep]
        let estimates = try await FixtureRouteEstimator().estimate(coordinates)
        let again = try await FixtureRouteEstimator().estimate(coordinates)
        #expect(estimates == again)
        #expect(estimates.alternatives.count == FixtureRouteBackend.alternativeShapes.count)
        for alternative in estimates.alternatives {
            #expect(alternative.geometry != estimates.primary.geometry)
            for point in coordinates {
                #expect(alternative.geometry.contains { GeoDistance.kilometers(from: $0, to: point) < 0.001 })
            }
        }
    }

    @Test("Yanıt eşlemesi: alternatifler sırasıyla; geçersiz alternatif atlanır, alanı yoksa tek rota")
    func mappingAlternatives() throws {
        let line = #"{"type": "LineString", "coordinates": [[30.7, 36.9], [37.4, 37.1]]}"#
        let json = """
            {"geometry": \(line), "distanceKm": 700, "durationMinutes": 520,
             "alternatives": [{"geometry": \(line), "distanceKm": 712, "durationMinutes": 531},
                              {"geometry": {"type": "Point"}, "distanceKm": 1, "durationMinutes": 1},
                              {"geometry": \(line), "distanceKm": 690, "durationMinutes": 516}]}
            """
        let estimates = try RouteEstimateMapper.estimates(
            from: JSONDecoder().decode(RouteEstimateDTO.self, from: Data(json.utf8)))
        #expect(estimates.primary.distanceKm == 700)
        #expect(estimates.alternatives.map(\.distanceKm) == [712, 690])

        let single = #"{"geometry": \#(line), "distanceKm": 700, "durationMinutes": 520}"#
        let only = try RouteEstimateMapper.estimates(
            from: JSONDecoder().decode(RouteEstimateDTO.self, from: Data(single.utf8)))
        #expect(only.alternatives.isEmpty)
        #expect(only.routes.count == 1)
    }

    @Test("Tek nokta veya aralık dışı koordinat geçersiz istektir")
    func invalidRequest() async {
        await #expect(throws: RouteEstimateError.invalidRequest) {
            try await FixtureRouteEstimator().estimate([Self.antalya])
        }
        await #expect(throws: RouteEstimateError.invalidRequest) {
            try await FixtureRouteEstimator().estimate([Self.antalya, GeoCoordinate(latitude: 120, longitude: 0)])
        }
    }
}
