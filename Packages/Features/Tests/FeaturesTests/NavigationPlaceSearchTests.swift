import Foundation
import OnsarjDomain
import Testing

@testable import NavigationFeature

/// Navigasyonda yer türüyle arama: rotaya göre ölçüm, süzme ve sıralama, aramanın durumları ve kartın ayrıntısı.
@Suite("Navigasyon: rota üzerinde yer araması")
@MainActor
struct NavigationPlaceSearchTests {
    /// Ekvatorda doğuya giden 10 km'lik düz rota (0,09° ≈ 10 km).
    private static let route = RouteGeometry([
        GeoCoordinate(latitude: 0, longitude: 0), GeoCoordinate(latitude: 0, longitude: 0.045),
        GeoCoordinate(latitude: 0, longitude: 0.09),
    ])

    // MARK: - Ölçüm

    @Test("Rotaya izdüşüm: baştan mesafe, dik uzaklık; gidiş yönünün kuzeyi sol, güneyi sağ")
    func locateMeasuresAlongOffsetAndSide() throws {
        #expect(abs(Self.route.lengthMeters - 10_008) < 10)
        let north = try #require(Self.route.locate(GeoCoordinate(latitude: 0.001, longitude: 0.03)))
        #expect(abs(north.alongMeters - 3_336) < 5)
        #expect(abs(north.offsetMeters - 111) < 2)
        #expect(north.side == .left)
        let south = try #require(Self.route.locate(GeoCoordinate(latitude: -0.001, longitude: 0.06)))
        #expect(south.side == .right)
        #expect(abs(south.alongMeters - 6_672) < 5)
    }

    @Test("Rotada mesafedeki nokta; rotanın dışı uca çekilir")
    func coordinateAtDistance() throws {
        let middle = try #require(Self.route.coordinate(atMeters: 5_004))
        #expect(abs(middle.longitude - 0.045) < 0.0001)
        #expect(Self.route.coordinate(atMeters: 50_000) == GeoCoordinate(latitude: 0, longitude: 0.09))
        #expect(Self.route.coordinate(atMeters: -10) == GeoCoordinate(latitude: 0, longitude: 0))
        #expect(RouteGeometry([]).locate(GeoCoordinate(latitude: 0, longitude: 0)) == nil)
    }

    @Test("Sıralama: geride kalan çıkar, önündekiler yakından uzağa; rotaya 300 m'den uzak olan öne çıkmaz")
    func rankingFiltersBehindAndSortsAhead() {
        let snapshot = RouteSnapshot(geometry: Self.route, vehicleAlongMeters: 3_000)
        let places = [
            Self.place("far", longitude: 0.08, latitudeOffset: 0),
            Self.place("behind", longitude: 0.01, latitudeOffset: 0),
            Self.place("offRoute", longitude: 0.05, latitudeOffset: 0.01),
            Self.place("near", longitude: 0.04, latitudeOffset: 0.0005),
        ]
        let ranked = RoutePlaceRanking.rank(places, on: snapshot)
        #expect(ranked.map(\.id) == ["near", "offRoute", "far"])
        #expect(ranked.map(\.isOnRoute) == [true, false, true])
        #expect(abs((ranked.first?.aheadMeters ?? 0) - 1_448) < 5)
    }

    @Test("Arama noktası aracın 2 km önündedir")
    func searchCenterLeadsVehicle() throws {
        let snapshot = RouteSnapshot(geometry: Self.route, vehicleAlongMeters: 1_000)
        let center = try #require(RoutePlaceRanking.searchCenter(on: snapshot))
        #expect(abs(center.longitude - 0.027) < 0.0002)
    }

    // MARK: - Arama

    @Test("Sonuçlar rotaya göre gelir; yalnızca rotanın dışında sonuç varsa bu bildirilir")
    func searchLoadsRankedResults() async {
        let source = FakeCategorySource(result: .success([Self.place("near", longitude: 0.04, latitudeOffset: 0)]))
        let search = Self.search(source)
        await search.search(.pharmacy)
        #expect(search.category == .pharmacy)
        #expect(search.phase == .loaded(hasOnRoute: true))
        #expect(await source.requests.count == 1)

        await source.set(.success([Self.place("off", longitude: 0.04, latitudeOffset: 0.01)]))
        await search.search(.cafe)
        #expect(search.phase == .loaded(hasOnRoute: false))
        #expect(search.results.map(\.id) == ["off"])
    }

    @Test("Önde yer yoksa boş; bağlantı yoksa çevrimdışı hata; tekrar dene aynı türü arar")
    func searchReportsEmptyAndOffline() async {
        let source = FakeCategorySource(result: .success([Self.place("behind", longitude: 0.001, latitudeOffset: 0)]))
        let search = Self.search(source, vehicleAt: 3_000)
        await search.search(.atm)
        #expect(search.phase == .empty)

        await source.set(.failure(.offline))
        await search.retry()
        #expect(search.phase == .failed(isOffline: true))
        #expect(await source.requests.last == .atm)

        await source.set(.failure(.unavailable))
        await search.retry()
        #expect(search.phase == .failed(isOffline: false))
    }

    @Test("Rota yoksa arama yapılmaz, hata gösterilir; temizleme aramayı kaldırır")
    func searchWithoutRouteAndClear() async {
        let source = FakeCategorySource(result: .success([]))
        let search = RoutePlaceSearch(places: source, details: FakeDetailsSource(result: nil)) { nil }
        await search.search(.hotel)
        #expect(search.phase == .failed(isOffline: false))
        #expect(await source.requests.isEmpty)
        search.clear()
        #expect(search.category == nil)
        #expect(search.phase == .idle)
        #expect(!search.isActive)
    }

    // MARK: - Rotada arama (places-ahead)

    @Test("Sunucu planla aynı planda yanıtlarsa onun sonuçları kullanılır; yakındaki aramaya gidilmez")
    func aheadResultsUsedWhenPlanMatches() async {
        let source = FakeCategorySource(result: .success([]))
        let ahead = FakeAheadSource(responses: [.success(Self.ahead(plan: "p1", offsets: [900, 40]))])
        let search = Self.aheadSearch(source, ahead: ahead)
        await search.search(.fuel)
        #expect(search.results.map(\.id) == ["a1", "a0"])
        #expect(search.results.map(\.isOnRoute) == [true, false])
        #expect(search.phase == .loaded(hasOnRoute: true))
        #expect(await source.requests.isEmpty)
        #expect(await ahead.calls == [PlacesAheadCall(category: .fuel, journey: "jr_1")])
    }

    @Test("Plan tutmazsa bir kez yeniden sorulur; yine tutmazsa yakındaki aramaya düşülür")
    func aheadPlanMismatchRetriesOnceThenFallsBack() async {
        let source = FakeCategorySource(result: .success([Self.place("near", longitude: 0.04, latitudeOffset: 0)]))
        let stale = Result<PlacesAhead, Error>.success(Self.ahead(plan: "old", offsets: [10]))
        let ahead = FakeAheadSource(responses: [stale, stale])
        let search = Self.aheadSearch(source, ahead: ahead)
        await search.search(.cafe)
        #expect(await ahead.calls.count == 2)
        #expect(search.results.map(\.id) == ["near"])
        #expect(await source.requests == [.cafe])
    }

    @Test("Rotadan çıkılmışsa, bağlantı yoksa ya da konum bilinmiyorsa yakındaki aramaya düşülür")
    func aheadFailureFallsBack() async {
        for failure in [PlacesAheadError.offRoute as Error, PlaceSearchError.offline] {
            let source = FakeCategorySource(result: .success([Self.place("near", longitude: 0.04, latitudeOffset: 0)]))
            let ahead = FakeAheadSource(responses: [.failure(failure)])
            let search = Self.aheadSearch(source, ahead: ahead)
            await search.search(.atm)
            #expect(search.results.map(\.id) == ["near"])
            #expect(await source.requests == [.atm])
        }
        let source = FakeCategorySource(result: .success([]))
        let ahead = FakeAheadSource(responses: [])
        let search = RoutePlaceSearch(
            places: source, details: FakeDetailsSource(result: nil), ahead: ahead,
            route: { RouteSnapshot(geometry: Self.route, vehicleAlongMeters: 0) }, aheadContext: { nil })
        await search.search(.hotel)
        #expect(await ahead.calls.isEmpty)
        #expect(search.phase == .empty)
    }

    // MARK: - Kart

    @Test("Kartın ayrıntısı yalnızca arama sonucu için ve bir kez istenir")
    func detailsLoadOnceForResults() async throws {
        let details = FakeDetailsSource(result: Self.details(rating: 4.3, isOpenNow: true))
        let source = FakeCategorySource(result: .success([Self.place("near", longitude: 0.04, latitudeOffset: 0)]))
        let search = RoutePlaceSearch(places: source, details: details) {
            RouteSnapshot(geometry: Self.route, vehicleAlongMeters: 0)
        }
        await search.search(.pharmacy)
        let point = try #require(search.results.first?.point)
        await search.loadDetails(for: point)
        await search.loadDetails(for: point)
        #expect(await details.requests == 1)
        #expect(search.details[point.id] == .loaded(PlaceSummary(rating: 4.3, isAlwaysOpen: false, isOpenNow: true)))

        let other = RoutePoint(
            kind: .place(name: "Ev", subtitle: nil, coordinate: GeoCoordinate(latitude: 0, longitude: 0.01)))
        await search.loadDetails(for: other)
        #expect(await details.requests == 1)
        #expect(search.details[other.id] == nil)
    }

    @Test("Kartın rota bilgisi: geride, rotadan uzak, yol üzerinde yan gösterilmez")
    func routeInfoShownSide() {
        let ahead = PlaceRouteInfo(aheadMeters: 1_200, offsetMeters: 80, side: .right)
        #expect(ahead.shownSide == .right)
        #expect(!ahead.isBehind)
        #expect(PlaceRouteInfo(aheadMeters: 1_200, offsetMeters: 5, side: .left).shownSide == nil)
        #expect(PlaceRouteInfo(aheadMeters: 1_200, offsetMeters: 900, side: .left).shownSide == nil)
        #expect(PlaceRouteInfo(aheadMeters: -500, offsetMeters: 20, side: .left).isBehind)
    }

    // MARK: - Yardımcılar

    private static func search(_ source: FakeCategorySource, vehicleAt along: Double = 0) -> RoutePlaceSearch {
        RoutePlaceSearch(places: source, details: FakeDetailsSource(result: nil)) {
            RouteSnapshot(geometry: route, vehicleAlongMeters: along)
        }
    }

    private static func aheadSearch(_ source: FakeCategorySource, ahead: FakeAheadSource) -> RoutePlaceSearch {
        RoutePlaceSearch(
            places: source, details: FakeDetailsSource(result: nil), ahead: ahead,
            route: { RouteSnapshot(geometry: route, vehicleAlongMeters: 0) },
            aheadContext: {
                PlacesAheadContext(
                    journey: Journey.ID("jr_1"), planID: RoutePlan.ID("p1"),
                    location: GeoCoordinate(latitude: 0, longitude: 0))
            })
    }

    /// Rotadaki örnek sonuçlar; `offsets` sırasıyla `a0`, `a1`…, rota boyunca uzaktan yakına.
    private static func ahead(plan: String, offsets: [Double]) -> PlacesAhead {
        let places = offsets.enumerated()
            .map { index, offset in
                PlaceAhead(
                    place: place("a\(index)", longitude: 0.05, latitudeOffset: 0),
                    distanceAlongRouteMeters: Double(offsets.count - index) * 1_000, routeOffsetMeters: offset)
            }
        return PlacesAhead(places: places, planID: RoutePlan.ID(plan))
    }

    private static func place(_ id: String, longitude: Double, latitudeOffset: Double) -> NearbyPlace {
        NearbyPlace(
            id: id, name: id, address: nil, coordinate: GeoCoordinate(latitude: latitudeOffset, longitude: longitude),
            distanceKm: nil)
    }

    private static func details(rating: Double?, isOpenNow: Bool?) -> PlaceDetails {
        PlaceDetails(
            name: "near", address: nil, phone: nil, website: nil,
            hours: PlaceHours(isAlwaysOpen: false, isOpenNow: isOpenNow, weekly: nil, text: "", attribution: nil),
            rating: rating, photos: [], attributions: [])
    }
}

/// Yer türüyle aramanın sahtesi: verilen sonucu döner ve istenen türleri kaydeder.
private actor FakeCategorySource: PlaceCategorySearching {
    private var result: Result<[NearbyPlace], PlaceSearchError>
    private(set) var requests: [PlaceCategory] = []

    init(result: Result<[NearbyPlace], PlaceSearchError>) {
        self.result = result
    }

    func set(_ result: Result<[NearbyPlace], PlaceSearchError>) {
        self.result = result
    }

    func places(in category: PlaceCategory, near center: GeoCoordinate) async throws -> [NearbyPlace] {
        requests.append(category)
        return try result.get()
    }
}

/// Yer ayrıntısının sahtesi; `result` yoksa bulunamadı hatası verir.
private actor FakeDetailsSource: PlaceDetailsProviding {
    let result: PlaceDetails?
    private(set) var requests = 0

    init(result: PlaceDetails?) {
        self.result = result
    }

    func details(name: String, coordinate: GeoCoordinate) async throws -> PlaceDetails {
        requests += 1
        guard let result else { throw PlaceSearchError.notFound }
        return result
    }
}

struct PlacesAheadCall: Equatable {
    let category: PlaceCategory
    let journey: String
}

/// Rotada aramanın sahtesi: yanıtları sırayla döner (biterse bulunamadı hatası), çağrıları kaydeder.
private actor FakeAheadSource: PlacesAheadSearching {
    private var responses: [Result<PlacesAhead, Error>]
    private(set) var calls: [PlacesAheadCall] = []

    init(responses: [Result<PlacesAhead, Error>]) {
        self.responses = responses
    }

    func places(
        in category: PlaceCategory, aheadOf location: GeoCoordinate, on journey: Journey.ID
    ) async throws
        -> PlacesAhead
    {
        calls.append(PlacesAheadCall(category: category, journey: journey.rawValue))
        guard !responses.isEmpty else { throw PlacesAheadError.journeyEnded }
        return try responses.removeFirst().get()
    }
}
