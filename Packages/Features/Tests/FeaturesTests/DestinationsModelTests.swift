import CoreLocation
import Foundation
import MapEngine
import OnsarjDomain
import Testing

@testable import RoutePlanningFeature

@MainActor
@Suite("Hedefler: ön rota, Plan ve nokta seçimi")
struct DestinationsModelTests {
    /// İstekleri sayan ön rota kaynağı.
    private actor CountingEstimator: RouteEstimating {
        private(set) var requests: [[GeoCoordinate]] = []

        func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimate {
            requests.append(coordinates)
            return RouteEstimate(geometry: coordinates, distanceKm: 1, durationMinutes: 1)
        }
    }

    private static let antalya = GeoCoordinate(latitude: 36.8849, longitude: 30.7046)
    private static let karaman = RoutePoint(
        kind: .place(name: "Karaman", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.1811, longitude: 33.2150)))
    private static let gaziantep = RoutePoint(
        kind: .place(name: "Gaziantep", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.0662, longitude: 37.3833))
    )
    private static let debounce: Duration = .milliseconds(50)

    private func makeModel(_ estimator: CountingEstimator) -> DestinationsModel {
        DestinationsModel(
            estimator: estimator,
            locationUpdates: { AsyncStream { _ in } },
            estimateLabel: "Tahmini rota",
            debounce: Self.debounce
        )
    }

    private func draft(_ points: RoutePoint...) throws -> RouteDraft {
        try #require(RouteDraft(points: points))
    }

    private func settle() async throws {
        try await Task.sleep(for: Self.debounce * 6)
    }

    @Test("Liste art arda değişince beklemeden sonra yalnızca son taslak için tek istek atılır")
    func debouncedSingleRequest() async throws {
        let estimator = CountingEstimator()
        let model = makeModel(estimator)
        model.locationDidChange(Self.antalya)
        let here = RoutePoint(kind: .currentLocation)

        model.draftDidChange(try draft(here, Self.gaziantep))
        model.draftDidChange(try draft(here, Self.karaman, Self.gaziantep))
        model.draftDidChange(try draft(Self.gaziantep, Self.karaman, here))
        try await settle()

        let requests = await estimator.requests
        #expect(requests.count == 1)
        let expected = [Self.gaziantep.coordinate, Self.karaman.coordinate, Self.antalya]
        #expect(requests.last == expected.compactMap { $0 })
        #expect(model.estimate?.geometry == requests.last)
    }

    @Test("Konum yokken: istek atılmaz, Plan pasif; konum gelince istek atılır ve Plan etkinleşir")
    func noLocation() async throws {
        let estimator = CountingEstimator()
        let model = makeModel(estimator)

        model.draftDidChange(try draft(RoutePoint(kind: .currentLocation), Self.gaziantep))
        try await settle()
        #expect(await estimator.requests.isEmpty)
        #expect(!model.canPlan)
        #expect(model.preview?.geometry.isEmpty == true)

        model.locationDidChange(Self.antalya)
        try await settle()
        #expect(await estimator.requests.count == 1)
        #expect(model.canPlan)
    }

    @Test("Konumu olmayan taslakta Plan konum beklemeden etkindir")
    func planWithoutCurrentLocation() throws {
        let model = makeModel(CountingEstimator())
        model.draftDidChange(try draft(Self.karaman, Self.gaziantep))
        #expect(model.canPlan)
    }

    @Test("Küçük konum değişikliği yeni istek atmaz")
    func smallLocationChange() async throws {
        let estimator = CountingEstimator()
        let model = makeModel(estimator)
        model.locationDidChange(Self.antalya)
        model.draftDidChange(try draft(RoutePoint(kind: .currentLocation), Self.gaziantep))
        try await settle()

        model.locationDidChange(GeoCoordinate(latitude: 36.8850, longitude: 30.7047))
        try await settle()
        #expect(await estimator.requests.count == 1)
    }

    @Test("Kaldır (X): üç noktada görünür, iki noktada görünmez")
    func removeButtons() throws {
        let model = makeModel(CountingEstimator())
        model.draftDidChange(try draft(RoutePoint(kind: .currentLocation), Self.gaziantep))
        #expect(!model.showsRemoveButtons)
        model.draftDidChange(try draft(RoutePoint(kind: .currentLocation), Self.karaman, Self.gaziantep))
        #expect(model.showsRemoveButtons)
    }

    @Test("Önizleme: konum başlangıcında işaret yok; durak iğne, son nokta bayrak; etiket çizgiyle gelir")
    func preview() async throws {
        let model = makeModel(CountingEstimator())
        model.locationDidChange(Self.antalya)
        model.draftDidChange(try draft(RoutePoint(kind: .currentLocation), Self.karaman, Self.gaziantep))
        #expect(model.preview?.markers.map(\.kind) == [.stop, .destination])
        #expect(model.preview?.label == nil)

        try await settle()
        #expect(model.preview?.geometry.count == 3)
        #expect(model.preview?.label == "Tahmini rota")

        model.draftDidChange(try draft(Self.karaman, Self.gaziantep))
        #expect(model.preview?.markers.map(\.kind) == [.origin, .destination])
    }

    @Test("Seçim: satır değiştirme doğru noktaya, yeni durak hedeften önceye yazılır")
    func pickTargets() throws {
        let here = RoutePoint(kind: .currentLocation)
        var draft = try draft(here, Self.gaziantep)
        let adana = RoutePoint(
            kind: .place(name: "Adana", subtitle: nil, coordinate: GeoCoordinate(latitude: 37, longitude: 35.32)))

        let inserted = RoutePickTarget.insertStop.apply(Self.karaman, to: &draft)
        #expect(inserted)
        #expect(draft.points.map(\.id) == [here.id, Self.karaman.id, Self.gaziantep.id])

        let applied1 = RoutePickTarget.replace(Self.karaman.id).apply(adana, to: &draft)
        #expect(applied1)
        #expect(draft.points.map(\.id) == [here.id, adana.id, Self.gaziantep.id])

        #expect(RoutePickTarget.replace(here.id).purpose(in: draft) == .start)
        #expect(RoutePickTarget.replace(adana.id).purpose(in: draft) == .stop)
        #expect(RoutePickTarget.replace(Self.gaziantep.id).purpose(in: draft) == .destination)
        #expect(RoutePickTarget.insertStop.purpose(in: draft) == .addStop)
    }

    @Test("\"Benim konumum\" yalnızca taslakta konum yokken veya konumun kendisi değiştirilirken sunulur")
    func offersCurrentLocation() throws {
        let here = RoutePoint(kind: .currentLocation)
        let withLocation = try draft(here, Self.gaziantep)
        #expect(RoutePickTarget.replace(here.id).offersCurrentLocation(in: withLocation))
        #expect(!RoutePickTarget.replace(Self.gaziantep.id).offersCurrentLocation(in: withLocation))
        #expect(!RoutePickTarget.insertStop.offersCurrentLocation(in: withLocation))

        let withoutLocation = try draft(Self.karaman, Self.gaziantep)
        #expect(RoutePickTarget.replace(Self.karaman.id).offersCurrentLocation(in: withoutLocation))
        #expect(RoutePickTarget.insertStop.offersCurrentLocation(in: withoutLocation))
    }
}
