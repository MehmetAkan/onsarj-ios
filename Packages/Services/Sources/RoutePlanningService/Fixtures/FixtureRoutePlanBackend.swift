// Geçici (K-23, K-26): backend hazır olana kadar plan bu dosyadan gelir; backend bağlanınca dosya silinir.
//
// Planlar ÖRNEKTİR: yalnızca ekranın tasarımı ve demo içindir.
#if DEBUG
import Foundation
import OnsarjDomain

/// `POST /plans` uç noktasının bellekteki karşılığı: `PlanCreate` gövdesini bir backend gibi çözer, doğrular,
/// alternatifleri hesaplar (`FixtureRoutePlanCalculator`) ve bitmiş planın `Plan` gövdesini üretir. Plan çıkmazsa
/// gövde `no_feasible_plan_found` ve sebebi anlatan uyarıyı taşır.
///
/// - **Seçenekler:** her alternatif bir şarj hedefi ve yedektir (`targets`). Önerilen plan tercih edilen durak
///   sıklığının seçeneğidir (`optimal` %80, `fewer` %90, `fewest` %100 hedef; %10 yedek); diğerleri (%70 hedef ve
///   %5 yedekle "hızlı", %100 hedefle "dolu") alternatif olarak denenir. `fewest` isteğinde en çok iki alternatif
///   döner.
/// - **Alternatif rotalar:** hazır rotanın `alternativeRouteIds` rotaları varsa (Antalya → Gaziantep: kıyı yolu ve
///   iç yol) alternatifler bu rotalardır; her rota önerilen hedefle bir kez denenir.
/// - **Etiketler:** ilk plan `recommended`; diğerlerinden önerilenden kısa sürenin en kısası `fastest`, daha az
///   duraklının en azı `fewest_stops`. Aynı durak dizisini veren seçenekler bir kez sayılır.
/// - **Karşılaştırma:** `delta_duration_s` önerilene göre süre farkı; `advantage` sırasıyla daha az durak, daha az
///   enerji (en az 0,5 kWh), daha kısa süre.
/// - **Kısıtlar:** her rota isteğin durak kısıtlarıyla daraltılır (`Constraints`, `+Constraints`); hesap zorunlu
///   duraklara, çıkış yüzdelerine ve mola sürelerine uyar.
enum FixtureRoutePlanBackend {
    /// Enerji farkının avantaj sayılması için en küçük değer (kWh).
    private static let energySavingThresholdKwh: Double = 0.5

    /// İstek gövdesini işler ve yanıt gövdesini döner.
    /// - Parameters:
    ///   - jobID: İşin kimliği; önerilen planın kimliğidir, alternatifler ondan türetilir.
    ///   - vehicles: Kullanıcının araçları (backend'in araç kaydı).
    ///   - legs: Gerçek bacaklar (`legs(for:vehicles:scenario:)` ile istenenler). Bir planın bütün bacakları varsa
    ///     plan bunlarla yeniden hesaplanır ve çizgisi bacakların çizgisidir; yoksa fixture çizgisi kalır.
    static func respond(
        to body: Data,
        jobID: String,
        vehicles: [Vehicle],
        scenario: FixtureRoutePlanScenario,
        legs: [FixtureRoutePlanReplay.Leg: RouteEstimate] = [:]
    ) throws -> Data {
        let request = try validated(body, vehicles: vehicles)
        let computed: [Candidate]
        let count: Int
        do {
            (computed, count) = try candidates(for: request, scenario: scenario)
        } catch RoutePlanError.unreachable {
            return try JSONEncoder().encode(infeasiblePlanDTO(id: jobID, warning: .noReachableCharger))
        } catch RoutePlanError.noRoute(let detail) {
            return try JSONEncoder().encode(infeasiblePlanDTO(id: jobID, warning: .noRoadRoute, detail: detail))
        }
        let candidates = computed.map {
            $0.replayed(with: legs, vehicle: request.vehicle, minimumMinutes: request.constraints.minimumMinutes)
                ?? $0
        }
        guard let recommended = candidates.first else {
            return try JSONEncoder().encode(infeasiblePlanDTO(id: jobID, warning: .noReachableCharger))
        }
        let others = Array(candidates.dropFirst().sorted { $0.totalMinutes < $1.totalMinutes }.prefix(count - 1))
        let alternatives = others.enumerated()
            .map { offset, candidate in
                resultDTO(
                    candidate, planID: planID(job: jobID, index: offset + 1),
                    label: label(for: candidate, among: others, recommended: recommended),
                    comparedTo: recommended, request: request)
            }
        let result = resultDTO(
            recommended, planID: nil, label: "recommended", comparedTo: nil, request: request,
            warnings: scenario == .warnings ? [.slowChargersUsed, .weatherNotModeled] : [])
        return try JSONEncoder().encode(planDTO(id: jobID, recommended: result, alternatives: alternatives, body: body))
    }

    /// Yanıttaki planların gerçek bacak olarak istenecek durak çiftleri (tekrarsız).
    static func legs(
        for body: Data, vehicles: [Vehicle], scenario: FixtureRoutePlanScenario
    ) throws
        -> Set<FixtureRoutePlanReplay.Leg>
    {
        let request = try validated(body, vehicles: vehicles)
        let (candidates, _) = try candidates(for: request, scenario: scenario)
        return Set(candidates.flatMap { FixtureRoutePlanReplay.legs(of: $0.stops) }.filter { $0.from != $0.to })
    }

    /// Hesaplanan seçenekler (ilki önerilen) ve en çok alternatif sayısı.
    static func candidates(
        for request: ValidRequest, scenario: FixtureRoutePlanScenario
    ) throws
        -> (candidates: [Candidate], count: Int)
    {
        if scenario == .unreachable { throw RoutePlanError.unreachable }
        if scenario == .noRoute {
            throw RoutePlanError.noRoute(
                NoRoadRoute(reason: .tooFarFromRoad, pointIndex: request.coordinates.count - 1))
        }
        let routes = try routes(for: request.coordinates).map { $0.constrained(by: request.constraints) }
        let targets = targets(for: request.chargeStops)
        // Alternatif rotası olan istekte her rota bir kez (önerilen hedefle) denenir; yoksa hedefler denenir.
        let routeTargets = routes.count > 1 ? [targets.recommended] : [targets.recommended] + targets.others
        let count = routes.count > 1 ? routes.count : targets.count
        var candidates: [Candidate] = []
        for route in routes {
            for option in routeTargets {
                let calculator = FixtureRoutePlanCalculator(
                    route: route, vehicle: request.vehicle, startPercent: request.startPercent, option: option,
                    rules: request.constraints.rules)
                guard let stops = try? calculator.stops() else { continue }
                let candidate = Candidate(
                    routeID: route.id, option: option, stops: stops, energyKwh: calculator.energyKwh,
                    kwhPerKm: calculator.kwhPerKm)
                if !candidates.contains(where: { $0.signature == candidate.signature }) {
                    candidates.append(candidate)
                }
            }
        }
        return (candidates, count)
    }

    // MARK: - İstek

    struct ValidRequest {
        let coordinates: [GeoCoordinate]
        /// Noktaların istekteki adları; yanıtta aynen döner.
        let names: [String?]
        let vehicle: FixtureRoutePlanCalculator.Vehicle
        let startPercent: Int
        let departure: Date
        let chargeStops: String
        let constraints: Constraints
    }

    /// Başlangıç ve hedef dolu ve aralıkta, bilinen araç, istekteki (yoksa etkin) profili aracın profillerinden biri,
    /// 0…1 batarya ve çözülebilen kalkış zamanı. Profil aracın değilse backend'deki gibi `422`.
    /// Geçersiz istek `unavailable` (gerçek backend `422`/`404` döner; istemcide ikisi de "Rota planlanamadı").
    static func validated(_ body: Data, vehicles: [Vehicle]) throws -> ValidRequest {
        guard let dto = try? JSONDecoder().decode(PlanCreateDTO.self, from: body) else {
            throw RoutePlanError.unavailable
        }
        let waypoints = dto.waypoints
        let coordinates = waypoints.compactMap { $0?.coordinate }
        guard coordinates.count == waypoints.count,
            let vehicle = vehicles.first(where: { $0.id.rawValue == dto.userVehicleID }),
            let profile = vehicle.drivingProfiles.first(where: {
                $0.id.rawValue == dto.drivingProfileID ?? vehicle.activeProfileID.rawValue
            }),
            let startPercent = RoutePlanMapper.percent(dto.startSocFraction),
            let departure = dto.departureTime.flatMap(PlanTime.date(from:))
        else { throw RoutePlanError.unavailable }
        let constraints = try Constraints(
            dto.constraints, permanentlyAvoided: dto.preferences?.avoidedStationIDs ?? [])
        return ValidRequest(
            coordinates: coordinates, names: waypoints.map { $0?.name },
            vehicle: FixtureRoutePlanCalculator.Vehicle(
                // Kapasite sağlık uygulanmış gelir (`Vehicle.batteryCapacityKwh`); sağlık yeniden çarpılmaz.
                usableKwh: vehicle.batteryCapacityKwh,
                kwhPer100Km: profile.consumptionKwhPer100Km, maxDcPowerKw: vehicle.maxDcPowerKw),
            startPercent: startPercent, departure: departure,
            chargeStops: dto.preferences?.chargeStops ?? "optimal",
            constraints: constraints)
    }

    /// Durak sıklığına göre önerilen seçenek, denenecek diğer seçenekler ve en çok alternatif sayısı.
    struct Targets {
        let recommended: FixtureRoutePlanCalculator.Option
        let others: [FixtureRoutePlanCalculator.Option]
        let count: Int
    }

    static func targets(for chargeStops: String) -> Targets {
        let quick = FixtureRoutePlanCalculator.Option(targetPercent: 70, reservePercent: 5)
        let full = FixtureRoutePlanCalculator.Option(targetPercent: 100, reservePercent: 10)
        let balanced = FixtureRoutePlanCalculator.Option(targetPercent: 80, reservePercent: 10)
        return switch chargeStops {
        case "fewer":
            Targets(
                recommended: FixtureRoutePlanCalculator.Option(targetPercent: 90, reservePercent: 10),
                others: [quick, full], count: 3)
        case "fewest": Targets(recommended: full, others: [balanced], count: 2)
        default: Targets(recommended: balanced, others: [quick, full], count: 3)
        }
    }

    // MARK: - Alternatifler

    /// Hesaplanmış bir seçenek.
    struct Candidate {
        let routeID: String
        let option: FixtureRoutePlanCalculator.Option
        let stops: [FixtureRoutePlanCalculator.Stop]
        let energyKwh: Double
        let kwhPerKm: Double
        /// Gerçek bacakların çizgisi; `nil` ise fixture rotasının çizgisi kullanılır.
        var geometry: [GeoCoordinate]?

        /// Aynı seçenek, gerçek bacaklarla; bacaklar eksikse veya batarya yetmiyorsa `nil`.
        func replayed(
            with legs: [FixtureRoutePlanReplay.Leg: RouteEstimate],
            vehicle: FixtureRoutePlanCalculator.Vehicle,
            minimumMinutes: [String: Int]
        ) -> Candidate? {
            guard !legs.isEmpty,
                let replayed = FixtureRoutePlanReplay.replay(
                    stops, legs: legs, vehicle: vehicle, kwhPerKm: kwhPerKm, minimumMinutes: minimumMinutes)
            else { return nil }
            let distance = replayed.last?.km ?? 0
            return Candidate(
                routeID: routeID, option: option, stops: replayed, energyKwh: distance * kwhPerKm, kwhPerKm: kwhPerKm,
                geometry: FixtureRoutePlanReplay.geometry(of: stops, legs: legs))
        }

        var chargeStopCount: Int {
            stops.filter { if case .charge = $0.kind { true } else { false } }.count
        }

        var chargingMinutes: Int {
            stops.reduce(0) { sum, stop in if case .charge(_, let minutes) = stop.kind { sum + minutes } else { sum } }
        }

        var drivingMinutes: Int {
            zip(stops, stops.dropFirst()).reduce(0) { $0 + legMinutes(from: $1.0, to: $1.1) }
        }

        var totalMinutes: Int { drivingMinutes + chargingMinutes }

        /// Aynı rota ve aynı şarj durakları aynı plandır.
        var signature: String {
            ([routeID] + chargeStationIDs).joined(separator: "|")
        }

        /// Şarj duraklarının istasyon kimlikleri, sırayla.
        var chargeStationIDs: [String] {
            stops.compactMap { if case .charge(let record, _) = $0.kind { record.station.id } else { nil } }
        }
    }

    static func legMinutes(from start: FixtureRoutePlanCalculator.Stop, to end: FixtureRoutePlanCalculator.Stop) -> Int
    {
        Int(((end.arrivalMinute ?? 0) - (start.departureMinute ?? 0)).rounded())
    }

    private static func label(for candidate: Candidate, among others: [Candidate], recommended: Candidate) -> String? {
        let fastest = others.filter { $0.totalMinutes < recommended.totalMinutes }
            .min { $0.totalMinutes < $1.totalMinutes }
        if fastest?.signature == candidate.signature { return "fastest" }
        let fewest =
            others.filter { $0.chargeStopCount < recommended.chargeStopCount && $0.signature != fastest?.signature }
            .min { $0.chargeStopCount < $1.chargeStopCount }
        return fewest?.signature == candidate.signature ? "fewest_stops" : nil
    }

    static func advantage(of candidate: Candidate, over recommended: Candidate) -> String? {
        if candidate.chargeStopCount < recommended.chargeStopCount { return "fewer_stops" }
        if candidate.energyKwh < recommended.energyKwh - energySavingThresholdKwh { return "energy_saving" }
        if candidate.totalMinutes < recommended.totalMinutes { return "faster" }
        return nil
    }
}
#endif
