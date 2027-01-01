import CoreLocation
import Foundation
import MapEngine
import OnsarjDomain
import Testing

@testable import RoutePlanningFeature

@MainActor
@Suite("Hedefler: ön rota, Plan ve nokta seçimi")
struct DestinationsModelTests {
    /// İstekleri sayan ön rota kaynağı. `alternatives` verilirse birincilin yanında onları da döner.
    private actor CountingEstimator: RouteEstimating {
        private(set) var requests: [[GeoCoordinate]] = []
        private let alternatives: [RouteEstimate]

        init(alternatives: [RouteEstimate] = []) {
            self.alternatives = alternatives
        }

        func estimate(_ coordinates: [GeoCoordinate]) async throws -> RouteEstimateSet {
            requests.append(coordinates)
            return RouteEstimateSet(
                primary: RouteEstimate(geometry: coordinates, distanceKm: 1, durationMinutes: 1),
                alternatives: alternatives)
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

    /// Modellerin bekleyen tahmin isteklerinin bitmesini bekler.
    private func settle(_ models: DestinationsModel...) async {
        for model in models { await model.waitForPendingEstimate() }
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
        await settle(model)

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
        await settle(model)
        #expect(await estimator.requests.isEmpty)
        #expect(!model.canPlan)
        #expect(model.preview?.geometry.isEmpty == true)

        model.locationDidChange(Self.antalya)
        await settle(model)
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
        await settle(model)

        model.locationDidChange(GeoCoordinate(latitude: 36.8850, longitude: 30.7047))
        await settle(model)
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

        await settle(model)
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

    // MARK: - Alternatif rotalar

    private static let longer = RouteEstimate(
        geometry: [antalya, GeoCoordinate(latitude: 37.5, longitude: 34)], distanceKm: 13.4, durationMinutes: 12.2)
    private static let faster = RouteEstimate(
        geometry: [antalya, GeoCoordinate(latitude: 36.6, longitude: 34)], distanceKm: 3.2, durationMinutes: 0.4)

    @Test(
        "Alternatifler haritada: seçili rota çizgi, diğerleri sırasıyla farklarıyla; seçim değişince farklar yenilenir")
    func alternativesAndSelection() async throws {
        let model = makeModel(CountingEstimator(alternatives: [Self.longer, Self.faster]))
        model.draftDidChange(
            try draft(
                RoutePoint(kind: .place(name: "A", subtitle: nil, coordinate: Self.antalya)),
                Self.gaziantep))
        await settle(model)

        let preview = try #require(model.preview)
        let estimates = try #require(preview.estimates)
        #expect(estimates.selectedIndex == 0)
        #expect(estimates.routes.map(\.geometry) == model.estimates?.routes.map(\.geometry))
        #expect(preview.geometry == model.estimates?.primary.geometry)
        let tr = Locale(identifier: "tr_TR")
        let primary = try #require(model.estimates?.primary)
        #expect(
            estimates.routes[1].difference == EstimateFormat.difference(of: Self.longer, from: primary, locale: tr)
                || estimates.routes[1].difference
                    == EstimateFormat.difference(of: Self.longer, from: primary, locale: .current)
        )

        estimates.onSelect(2)
        #expect(model.selectedEstimateIndex == 2)
        #expect(model.preview?.geometry == Self.faster.geometry)
        #expect(model.preview?.estimates?.selectedIndex == 2)
        #expect(model.estimate == Self.faster)

        model.selectEstimate(7)
        #expect(model.selectedEstimateIndex == 2, "Aralık dışı seçim yok sayılır")
    }

    @Test("Yeni sonuç seçimi birincile döndürür; tek rotada harita alternatif almaz")
    func selectionResetsAndSingleRoute() async throws {
        let model = makeModel(CountingEstimator(alternatives: [Self.longer]))
        let origin = RoutePoint(kind: .place(name: "A", subtitle: nil, coordinate: Self.antalya))
        model.draftDidChange(try draft(origin, Self.gaziantep))
        await settle(model)
        model.selectEstimate(1)
        model.draftDidChange(try draft(origin, Self.karaman, Self.gaziantep))
        await settle(model)
        #expect(model.selectedEstimateIndex == 0)

        let single = makeModel(CountingEstimator())
        single.draftDidChange(try draft(origin, Self.karaman, Self.gaziantep))
        await settle(single)
        #expect(single.preview?.estimates == nil, "Ara noktalı istekte alternatif gelmezse yalnızca birincil")
        #expect(single.preview?.geometry.isEmpty == false)
        #expect(single.estimateSummary != nil)
    }

    @Test("Fark metni: uzun rota artı, kısa rota eksi; dakika ve km yuvarlanıp çıkarılır")
    func differenceText() {
        let tr = Locale(identifier: "tr_TR")
        let base = RouteEstimate(geometry: [], distanceKm: 400.4, durationMinutes: 290.4)
        let longer = RouteEstimate(geometry: [], distanceKm: 412.4, durationMinutes: 301.4)
        let shorter = RouteEstimate(geometry: [], distanceKm: 403.6, durationMinutes: 286.4)
        let up = EstimateFormat.difference(of: longer, from: base, locale: tr)
        let down = EstimateFormat.difference(of: shorter, from: base, locale: tr)
        #expect(up.hasPrefix("+") && up.contains("11") && up.contains("12"))
        #expect(down.hasPrefix("−") && down.contains("4"))
        #expect(down.contains("+4"), "Mesafe ayrı işaretlenir: 404 − 400")
        #expect(EstimateFormat.difference(of: base, from: base, locale: tr).hasPrefix("±"))
    }
}
