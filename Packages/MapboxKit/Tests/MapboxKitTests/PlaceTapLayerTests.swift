import CoreLocation
import OnsarjDomain
import Testing

@testable import MapEngine

@MainActor
struct PlaceTapLayerTests {
    private let coordinate = CLLocationCoordinate2D(latitude: 39.9255, longitude: 32.8369)

    @Test func namedPlaceBecomesPlacePoint() throws {
        let point = try #require(PlaceTapLayer.routePoint(name: "  Anıtkabir ", coordinate: coordinate))
        #expect(
            point.kind
                == .place(
                    name: "Anıtkabir", subtitle: nil, coordinate: GeoCoordinate(latitude: 39.9255, longitude: 32.8369)))
    }

    @Test(arguments: [nil, "", "   "])
    func unnamedPlaceIsIgnored(name: String?) {
        #expect(PlaceTapLayer.routePoint(name: name, coordinate: coordinate) == nil)
    }
}
