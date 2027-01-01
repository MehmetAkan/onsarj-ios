import Foundation
import NavigationEngine
import Observation
import OnsarjCore
import OnsarjDomain

/// Navigasyon sürerken yer türüyle arama ("Eczaneler"): sonuçlar liste olarak değil haritada, rotaya göre gösterilir.
///
/// Önce sunucuya yolculuğun planında aracın önündeki yerler sorulur (`GET /journeys/{id}/places-ahead`): sunucu
/// rotanın tamamını bilir, geride kalanları ve rotadan uzakları kendisi çıkarır. Yanıtın planı navigasyonun izlediği
/// plandan farklıysa bir kez yeniden sorulur. Bu arama yapılamazsa (bağlantı yok, araç rotadan çıkmış, planın süresi
/// dolmuş, plan yine tutmuyor ya da başka bir hata) aracın biraz önündeki noktanın çevresinde aranır
/// (`GET /places/categories/{category}`) ve sonuçlar cihazdaki rotaya göre süzülür (`RoutePlaceRanking`). Rotanın
/// üzerindekiler öne çıkar. Sonuçlar bellekte kalır, cihazda saklanmaz (K-29 ek notu).
///
/// Pine dokununca açılan yer kartı için yerin puanı ve açık/kapalı bilgisi ayrıca istenir (`GET /places/details`,
/// yalnızca arama sonucunda, kart her açıldığında bir istek). Alınamazsa kart bu bilgiler olmadan kalır.
@MainActor
@Observable
public final class RoutePlaceSearch {
    enum Phase: Equatable {
        case idle
        case loading
        /// Sonuç var; `hasOnRoute` ise en az biri rotanın üzerinde.
        case loaded(hasOnRoute: Bool)
        /// Rotanın önünde bu türde yer yok.
        case empty
        case failed(isOffline: Bool)
    }

    /// Kartın ayrıntı bilgisi.
    enum Details: Equatable {
        case loading
        case loaded(PlaceSummary)
        case unavailable
    }

    private(set) var category: PlaceCategory?
    private(set) var phase = Phase.idle
    private(set) var results: [RoutePlaceResult] = []
    private(set) var details: [RoutePoint.ID: Details] = [:]

    @ObservationIgnored private let places: any PlaceCategorySearching
    @ObservationIgnored private let detailsSource: any PlaceDetailsProviding
    @ObservationIgnored private let ahead: (any PlacesAheadSearching)?
    @ObservationIgnored private let route: @MainActor () -> RouteSnapshot?
    @ObservationIgnored private let aheadContext: @MainActor () -> PlacesAheadContext?
    @ObservationIgnored private let log = Log(.places)
    /// Her aramada artar; temizlenen ya da yerine yenisi başlayan aramanın sonucu yok sayılır.
    @ObservationIgnored private var generation = 0

    /// - Parameters:
    ///   - sources: Yer aramaları ve yer kartının ayrıntısı.
    ///   - session: Rotanın çizgisi, aracın rotadaki yeri ve konumu buradan okunur.
    ///   - journey: Sürmekte olan yolculuk; navigasyonun izlediği plan buradan okunur.
    convenience init(
        sources: NavigationPlaceSources, session: NavigationSession, journey: @escaping @MainActor () -> Journey
    ) {
        let cache = RouteGeometryCache()
        self.init(
            places: sources.places, details: sources.details, ahead: sources.ahead,
            route: { cache.snapshot(of: session) },
            aheadContext: {
                session.status.location.map {
                    PlacesAheadContext(journey: journey().id, planID: journey().activePlanID, location: $0)
                }
            })
    }

    init(
        places: any PlaceCategorySearching,
        details: any PlaceDetailsProviding,
        ahead: (any PlacesAheadSearching)? = nil,
        route: @escaping @MainActor () -> RouteSnapshot?,
        aheadContext: @escaping @MainActor () -> PlacesAheadContext? = { nil }
    ) {
        self.places = places
        detailsSource = details
        self.ahead = ahead
        self.route = route
        self.aheadContext = aheadContext
    }

    /// Aramanın sonucu haritada gösteriliyor ya da bekleniyor.
    var isActive: Bool { category != nil }

    /// Aracın şu anki yerine göre noktanın rotadaki yeri; rota yoksa `nil`.
    func routeInfo(for coordinate: GeoCoordinate) -> PlaceRouteInfo? {
        guard let snapshot = route(), let location = snapshot.geometry.locate(coordinate) else { return nil }
        return PlaceRouteInfo(
            aheadMeters: location.alongMeters - snapshot.vehicleAlongMeters, offsetMeters: location.offsetMeters,
            side: location.side)
    }

    /// Aracın rotadaki noktası; sonuçlar ekrana sığdırılırken araç da görünür kalır.
    var vehicleCoordinate: GeoCoordinate? {
        route()?.vehicleCoordinate
    }

    // MARK: - Arama

    func search(_ category: PlaceCategory) async {
        generation += 1
        let current = generation
        self.category = category
        phase = .loading
        results = []
        details = [:]
        guard let snapshot = route(), let center = RoutePlaceRanking.searchCenter(on: snapshot) else {
            phase = .failed(isOffline: false)
            return
        }
        do {
            let found: [RoutePlaceResult]
            if let onRoute = try await placesAhead(category) {
                found = onRoute
            } else {
                found = RoutePlaceRanking.rank(
                    try await places.places(in: category, near: center), on: route() ?? snapshot)
            }
            guard current == generation else { return }
            results = found
            phase = results.isEmpty ? .empty : .loaded(hasOnRoute: results.contains(where: \.isOnRoute))
        } catch is CancellationError {
            return
        } catch {
            guard current == generation else { return }
            phase = .failed(isOffline: error as? PlaceSearchError == .offline)
        }
    }

    /// Sunucunun rotadaki sonuçları; aranamazsa `nil` (yakındaki aramaya düşülür). Yanıtın planı navigasyonun
    /// izlediği plan değilse bir kez yeniden sorulur.
    private func placesAhead(_ category: PlaceCategory) async throws(CancellationError) -> [RoutePlaceResult]? {
        guard let ahead else { return nil }
        for _ in 0..<Self.aheadAttempts {
            guard let context = aheadContext() else { return nil }
            do {
                let found = try await ahead.places(in: category, aheadOf: context.location, on: context.journey)
                if found.planID == aheadContext()?.planID { return RoutePlaceRanking.results(found.places) }
                log.notice("Rotada yer araması başka bir plana göre yanıtlandı")
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                log.notice("Rotada yer araması yapılamadı; yakındaki aramaya geçildi")
                return nil
            }
        }
        return nil
    }

    /// Yanıtın planı tutmazsa yapılan en çok deneme.
    private static let aheadAttempts = 2

    func retry() async {
        guard let category else { return }
        await search(category)
    }

    /// Arama kapanır, pinler kalkar.
    func clear() {
        generation += 1
        category = nil
        phase = .idle
        results = []
        details = [:]
    }

    func result(withID id: String) -> RoutePlaceResult? {
        results.first { $0.id == id }
    }

    /// Noktanın arama sonucu olup olmadığı (kartta ayrıntı yalnızca arama sonucu için istenir).
    func isResult(_ point: RoutePoint) -> Bool {
        results.contains { $0.point.id == point.id }
    }

    // MARK: - Kart ayrıntısı

    /// Arama sonucunun puanını ve açık/kapalı bilgisini ister; daha önce istendiyse yinelemez.
    func loadDetails(for point: RoutePoint) async {
        guard isResult(point), details[point.id] == nil, let name = point.displayName,
            let coordinate = point.coordinate
        else { return }
        details[point.id] = .loading
        do {
            let found = try await detailsSource.details(name: name, coordinate: coordinate)
            guard details[point.id] == .loading else { return }
            let summary = PlaceSummary(details: found)
            details[point.id] = summary.isEmpty ? .unavailable : .loaded(summary)
        } catch {
            guard details[point.id] == .loading else { return }
            details[point.id] = .unavailable
        }
    }
}

/// Kartın rota bilgisi: araçtan yere rota boyunca mesafe ve yerin rotanın hangi yanında olduğu.
struct PlaceRouteInfo: Equatable {
    /// Negatifse yer geride kaldı.
    let aheadMeters: Double
    let offsetMeters: Double
    let side: RouteGeometry.Side

    /// Yan, rotaya bu kadar yakın yerde anlamsızdır (yolun üstünde).
    static let sideThresholdMeters = 15.0

    var isBehind: Bool { aheadMeters < -RoutePlaceRanking.behindToleranceMeters }
    var isOnRoute: Bool { offsetMeters <= RoutePlaceRanking.onRouteMeters }
    /// Gösterilecek yan; yol üzerindeyse ya da rotadan uzaksa `nil`.
    var shownSide: RouteGeometry.Side? {
        isOnRoute && offsetMeters >= Self.sideThresholdMeters ? side : nil
    }
}

/// Yer kartının özeti: puan ve açık/kapalı.
struct PlaceSummary: Equatable {
    let rating: Double?
    let isAlwaysOpen: Bool
    let isOpenNow: Bool?

    init(details: PlaceDetails) {
        rating = details.rating
        isAlwaysOpen = details.hours?.isAlwaysOpen ?? false
        isOpenNow = details.hours?.isOpenNow
    }

    init(rating: Double?, isAlwaysOpen: Bool, isOpenNow: Bool?) {
        self.rating = rating
        self.isAlwaysOpen = isAlwaysOpen
        self.isOpenNow = isOpenNow
    }

    var isEmpty: Bool { rating == nil && !isAlwaysOpen && isOpenNow == nil }
}

/// Rotanın ölçüm yapısını rota değişene kadar tutar; her konum güncellemesinde yeniden kurulmaz.
@MainActor
private final class RouteGeometryCache {
    private var geometry: RouteGeometry?

    func snapshot(of session: NavigationSession) -> RouteSnapshot? {
        let shape = session.routeShape
        guard shape.count >= 2 else { return nil }
        if geometry?.points != shape { geometry = RouteGeometry(shape) }
        guard let geometry else { return nil }
        let along: Double
        if let remaining = session.status.distanceRemainingMeters {
            along = max(geometry.lengthMeters - remaining, 0)
        } else if let location = session.status.location, let located = geometry.locate(location) {
            along = located.alongMeters
        } else {
            along = 0
        }
        return RouteSnapshot(geometry: geometry, vehicleAlongMeters: along)
    }
}

/// Rotada yer aramasının bağlamı: yolculuk, navigasyonun izlediği plan ve aracın konumu.
struct PlacesAheadContext: Equatable {
    let journey: Journey.ID
    let planID: RoutePlan.ID
    let location: GeoCoordinate
}

/// Navigasyondaki yer aramasının kaynakları; somut uygulamaları uygulama katmanı bağlar (CLAUDE.md 5.3 kural 2).
public struct NavigationPlaceSources {
    /// Yer türüyle arama (`GET /places/categories/{category}`); rotada arama yapılamazsa kullanılır.
    public let places: any PlaceCategorySearching
    /// Yer kartının puanı ve çalışma saati (`GET /places/details`).
    public let details: any PlaceDetailsProviding
    /// Yolculuğun planında aracın önündeki yerler (`GET /journeys/{id}/places-ahead`).
    public let ahead: any PlacesAheadSearching

    public init(
        places: any PlaceCategorySearching, details: any PlaceDetailsProviding, ahead: any PlacesAheadSearching
    ) {
        self.places = places
        self.details = details
        self.ahead = ahead
    }
}
