import Foundation
import Testing

@testable import OnsarjDomain

@Suite("Uzaklık")
struct GeoDistanceTests {
    @Test("Haversine: İstanbul–Ankara ~349 km (bağımsız hesap), ekvatorda 1° ≈ 111,195 km, aynı nokta 0")
    func haversine() {
        let istanbul = GeoCoordinate(latitude: 41.0082, longitude: 28.9784)
        let ankara = GeoCoordinate(latitude: 39.9334, longitude: 32.8597)
        #expect(abs(GeoDistance.kilometers(from: istanbul, to: ankara) - 349.36) < 0.01)
        #expect(GeoDistance.kilometers(from: istanbul, to: istanbul) == 0)
        let oneDegree = GeoDistance.kilometers(
            from: GeoCoordinate(latitude: 0, longitude: 0), to: GeoCoordinate(latitude: 0, longitude: 1))
        #expect(abs(oneDegree - 111.195) < 0.01)
    }
}
