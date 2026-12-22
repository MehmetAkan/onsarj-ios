import Testing

@testable import NavigationEngine

/// Yolculuk çubuğunun özeti: trafik parçaları, durak işaretleri ve kalan yolun yoğunluğu.
@Suite("Rota özeti")
struct NavigationRouteOverviewTests {
    private typealias Leg = NavigationRouteOverview.Leg

    @Test("Ardışık aynı yoğunluk birleşir; bacak sonları durak işaretidir (şarj durağı ayrılır), hedef değildir")
    func spansAndMarkers() throws {
        let legs = [
            Leg(segments: [(100, .low), (100, .low), (200, .heavy)]),
            Leg(segments: [(400, .heavy), (100, .unknown)]),
            Leg(segments: [(100, .unknown)]),
        ]
        let overview = try #require(NavigationRouteOverview(legs: legs, firstStopIndex: 2, chargeStopIndices: [3]))
        #expect(
            overview.spans == [
                .init(start: 0, end: 0.2, traffic: .low), .init(start: 0.2, end: 0.8, traffic: .heavy),
                .init(start: 0.8, end: 1, traffic: .unknown),
            ])
        #expect(
            overview.stopMarkers == [
                .init(stopIndex: 2, position: 0.4, isCharge: false), .init(stopIndex: 3, position: 0.9, isCharge: true),
            ])
    }

    @Test("Uzunluğu olmayan rotada özet yok")
    func emptyRoute() {
        #expect(NavigationRouteOverview(legs: [Leg(segments: [(0, .low)])], firstStopIndex: 0) == nil)
    }

    @Test("Kalan yolun yoğunluğu: geçilen kısım ve bilinmeyen yol sayılmaz; bilgi azsa söylenmez")
    func remainingTraffic() throws {
        let legs = [Leg(segments: [(500, .severe), (440, .low), (60, .moderate), (1000, .unknown)])]
        let overview = try #require(NavigationRouteOverview(legs: legs, firstStopIndex: 0))
        #expect(overview.remainingTraffic(after: 0) == .heavy)
        #expect(overview.remainingTraffic(after: 0.25) == .moderate)
        #expect(overview.remainingTraffic(after: 0.45) == nil, "Kalan yolun yalnızca %9'unun bilgisi var")
        let lowOnly = try #require(
            NavigationRouteOverview(legs: [Leg(segments: [(950, .low), (50, .heavy)])], firstStopIndex: 0))
        #expect(lowOnly.remainingTraffic(after: 0) == .low)
        #expect(overview.remainingTraffic(after: 0.6) == nil)
    }
}
