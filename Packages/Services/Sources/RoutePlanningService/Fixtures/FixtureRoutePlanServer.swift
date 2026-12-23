// Geçici veri (K-23, K-26): backend hazır olana kadar plan uç noktaları bu sunucudan gelir; backend bağlanınca dosya
// silinir. Planlar ÖRNEKTİR.
#if DEBUG
import Foundation
import Networking
import OnsarjDomain

/// Plan uç noktalarının bellekteki sunucusu; `RemoteRoutePlanner` fixture istemcisiyle (`FixtureTransport`) buna
/// bağlanır, böylece Debug ve UI testleri gerçek istemcinin yolundan geçer.
///
/// - `POST /plans`: gövdeyi çözer, planı hemen hesaplar (`FixtureRoutePlanBackend`) ve saklar; `202 queued` döner.
///   Durakları belli olan planların bacakları tahmini rota kaynağından (Debug'da Mapbox Directions) istenir ve plan
///   bu gerçek bacaklarla yeniden hesaplanır (`FixtureRoutePlanReplay`); kaynak hata verirse fixture çizgisi kalır.
/// - `GET /plans/{id}/events`: `queued`, üç `stage` ve `completed` olayları bir seferde; `slow` senaryosunda
///   olaylar `slowStageInterval` aralıklarla.
/// - `GET /plans/{id}`: saklanan bitmiş plan; `geometry` sorgusu yok sayılır.
/// - `POST /plans/{id}/cancel`: işi iptal edilmiş sayar.
/// - Alternatifler: planın saklanan isteğinden ve şarj duraklarından hesaplanır (`+Alternatives`).
///
/// Backend'in araç kaydı yerine araç deposu kullanılır (aracın kapasitesi ve etkin profilin tüketimi). Senaryolar
/// `FixtureRoutePlanScenario`'dadır.
public actor FixtureRoutePlanServer {
    private struct Job {
        /// Planı üreten istek (senaryoya göre düzenlenmiş).
        let body: Data
        /// Bitmiş plan (`Plan`).
        let response: Data
        /// Plan kimliği (önerilen ve alternatifler) → noktaların şarj istasyonu, sırayla; şarj durağı olmayan `nil`.
        let stations: [String: [String?]]
        var cancelled = false
    }

    private let vehicles: any VehicleRepository
    private let estimator: any RouteEstimating
    private let scenario: FixtureRoutePlanScenario
    private let timeZone: TimeZone
    private var jobs: [String: Job] = [:]
    private var jobCount = 0
    /// Son planların satırları (iş kimliği), en yeni başta (`+Recent`).
    var recentIDs: [String] = []

    /// - Parameters:
    ///   - vehicles: İstekteki aracın ve etkin profilin kaynağı.
    ///   - estimator: Bacakların çizgisi, mesafesi ve süresi.
    ///   - scenario: Denenecek hal.
    ///   - timeZone: `evening` senaryosunda akşam saatinin hesaplandığı saat dilimi.
    public init(
        vehicles: any VehicleRepository,
        estimator: any RouteEstimating,
        scenario: FixtureRoutePlanScenario = .default,
        timeZone: TimeZone = .current
    ) {
        self.vehicles = vehicles
        self.estimator = estimator
        self.scenario = scenario
        self.timeZone = timeZone
    }

    /// Plan uç noktalarının fixture rotaları.
    public nonisolated var routes: [FixtureTransport.Route] {
        [
            FixtureTransport.Route(.post, PlanCreateDTO.path) { await self.create($0) },
            FixtureTransport.Route(.get, "/plans/{id}") { await self.plan($0) },
            FixtureTransport.Route(.get, "/plans/{id}/events") { await self.events($0) },
            FixtureTransport.Route(.post, "/plans/{id}/cancel") { await self.cancel($0) },
            FixtureTransport.Route(.get, ChargeStopAlternativesDTO.path) { await self.alternatives($0) },
        ]
    }

    // MARK: - Uç noktalar

    private func create(_ request: URLRequest) async -> FixtureTransport.Response {
        guard let data = request.httpBody, let dto = try? JSONDecoder().decode(PlanCreateDTO.self, from: data) else {
            return .error(422, code: "validation_failed")
        }
        return await start(dto)
    }

    /// Hesabı başlatır: `POST /plans` ve kayıtlı plandan hesap (`FixtureSavedPlanBackend`) aynı yoldan geçer.
    /// - Parameter recent: Plan son planlara girer mi; yolda yeniden planlar girmez.
    func start(_ dto: PlanCreateDTO, recent: Bool = true) async -> FixtureTransport.Response {
        if scenario == .rateLimited {
            return .error(429, code: "rate_limited", headers: ["Retry-After": "\(Self.retryAfterSeconds)"])
        }
        if scenario == .offline { return .notConnected }
        guard let body = try? JSONEncoder().encode(departing(dto)) else {
            return .error(422, code: "validation_failed")
        }
        let list = (try? await vehicles.vehicles()) ?? []
        let needed = (try? FixtureRoutePlanBackend.legs(for: body, vehicles: list, scenario: scenario)) ?? []
        let legs = await estimates(for: needed)
        jobCount += 1
        let id = "plan_\(jobCount)"
        guard
            let response = try? FixtureRoutePlanBackend.respond(
                to: body, jobID: id, vehicles: list, scenario: scenario, legs: legs)
        else { return .error(422, code: "validation_failed") }
        jobs[id] = Job(body: body, response: response, stations: Self.stations(in: response))
        if recent { remember(id, body: departing(dto)) }
        return Self.status(id, PlanDTO.queued, code: 202)
    }

    private func plan(_ request: URLRequest) -> FixtureTransport.Response {
        let id = Self.segment(1, of: request)
        // Alternatifin kimliği de planı döner (B-03); istemci kimliği tutan sonucu seçer.
        guard let job = jobs[id] ?? jobs.values.first(where: { $0.stations[id] != nil }) else {
            return .error(404, code: "not_found")
        }
        if job.cancelled { return Self.status(id, PlanDTO.cancelled) }
        if scenario == .failed {
            return .json(
                200,
                #"{"id": "\#(id)", "status": "failed", "failure": {"reason": "timeout", "retryable": true}}"#)
        }
        return FixtureTransport.Response(status: 200, body: job.response)
    }

    private func events(_ request: URLRequest) async -> FixtureTransport.Response {
        let id = Self.segment(1, of: request)
        guard jobs[id] != nil else { return .error(404, code: "not_found") }
        if jobs[id]?.cancelled == true { return .eventStream([Self.event(1, "cancelled", "cancelled")]) }
        var events = [Self.event(1, "queued", "queued")]
        let stages = scenario == .failed ? ["routing"] : ["routing", "optimizing", "verifying"]
        for stage in stages {
            events.append(
                ServerSentEvent(
                    id: "\(events.count + 1)", event: "stage",
                    data: #"{"job_status":"running","stage":"\#(stage)"}"#))
        }
        let end = scenario == .failed ? ("failed", "failed") : ("completed", "succeeded")
        events.append(Self.event(events.count + 1, end.0, end.1))
        return .eventStream(events, interval: scenario == .slow ? FixtureRoutePlanScenario.slowStageInterval : nil)
    }

    private func cancel(_ request: URLRequest) -> FixtureTransport.Response {
        let id = Self.segment(1, of: request)
        guard jobs[id] != nil else { return .error(404, code: "not_found") }
        jobs[id]?.cancelled = true
        return Self.status(id, PlanDTO.cancelled)
    }

    /// Alternatifleri istenen planın kendisi ya da ait olduğu işin bir alternatifi olabilir.
    private func alternatives(_ request: URLRequest) async -> FixtureTransport.Response {
        let planID = Self.segment(1, of: request)
        guard let job = jobs.values.first(where: { $0.stations[planID] != nil }),
            let stations = job.stations[planID], let index = Int(Self.segment(3, of: request)),
            stations.indices.contains(index), let stationID = stations[index]
        else { return .error(404, code: "not_found") }
        if scenario == .slow { try? await Task.sleep(for: FixtureRoutePlanScenario.slowResponseDelay) }
        let list = (try? await vehicles.vehicles()) ?? []
        guard
            let body = try? FixtureRoutePlanBackend.alternatives(
                for: job.body, planStationIDs: stations.compactMap { $0 }, stationID: stationID, vehicles: list)
        else { return .error(422, code: "validation_failed") }
        return FixtureTransport.Response(status: 200, body: body)
    }

    // MARK: - Kayıtlı planlar

    /// İşin isteği ve bitmiş planı (`+Recent`); iş yoksa `nil`.
    func job(_ id: String) -> (body: PlanCreateDTO, plan: PlanDTO)? {
        guard let job = jobs[id], let body = try? JSONDecoder().decode(PlanCreateDTO.self, from: job.body),
            let plan = try? JSONDecoder().decode(PlanDTO.self, from: job.response)
        else { return nil }
        return (body, plan)
    }

    /// Kaydedilecek planın girdisi ve özeti (`FixtureSavedPlanBackend`); plan önerilen ya da bir alternatif
    /// olabilir. Plan yoksa ya da iptal edildiyse `nil`.
    func savedPlanSource(of planID: String) -> FixtureSavedPlanSource? {
        guard let job = jobs.values.first(where: { $0.stations[planID] != nil }), !job.cancelled,
            let body = try? JSONDecoder().decode(PlanCreateDTO.self, from: job.body),
            let plan = try? JSONDecoder().decode(PlanDTO.self, from: job.response)
        else { return nil }
        let result = plan.id == planID ? plan.result : plan.alternatives?.first { $0.planID == planID }
        return FixtureSavedPlanSource(
            body: body, distanceM: result?.summary?.distanceM, totalDurationS: result?.summary?.totalDurationS,
            chargeStopCount: result.map { ($0.chargeStops ?? []).count })
    }

    // MARK: - Yolculuklar

    /// `POST /journeys/{id}/replans`: yolculuğun etkin planının isteği (araç, tercihler, hedef) güncel konum, batarya
    /// ve kalan ara noktalarla yeniden hesaplanır; `destination` verilirse yeni hedefe gidilir ("Buraya"). Batarya
    /// verilmezse fixture tahmin eder (`FixtureReplanBattery`); edemezse `422` (alan `soc_fraction`). Plan
    /// yolculuğun bekleyen planı olur. Yolculuk fixture'ı ayrı olduğu için etkin plan ve bekleyen planın yazılması
    /// dışarıdan verilir.
    /// - Parameters:
    ///   - activePlan: Yolculuğun etkin planının kimliği; yolculuk yoksa `nil`.
    ///   - onPending: Yeni hesap başladı: (plan, yolculuk).
    public nonisolated func replanRoutes(
        activePlan: @escaping @Sendable (String) async -> String?,
        onPending: @escaping @Sendable (_ planID: String, _ journeyID: String) async -> Void
    ) -> [FixtureTransport.Route] {
        [
            FixtureTransport.Route(.post, JourneyReplanDTO.path) { request in
                await self.replan(request, activePlan: activePlan, onPending: onPending)
            }
        ]
    }

    private func replan(
        _ request: URLRequest,
        activePlan: @Sendable (String) async -> String?,
        onPending: @Sendable (String, String) async -> Void
    ) async -> FixtureTransport.Response {
        let journeyID = Self.segment(1, of: request)
        guard let data = request.httpBody, let body = try? JSONDecoder().decode(JourneyReplanDTO.self, from: data),
            body.socFraction.map((0...1).contains) ?? true,
            (body.via ?? []).count <= JourneyReplanDTO.maximumViaCount
        else { return .error(422, code: "validation_failed") }
        guard let planID = await activePlan(journeyID),
            let job = jobs.values.first(where: { $0.stations[planID] != nil }),
            let base = try? JSONDecoder().decode(PlanCreateDTO.self, from: job.body)
        else { return .error(404, code: "not_found") }
        let position = GeoCoordinate(latitude: body.latitude, longitude: body.longitude)
        guard
            let battery = body.socFraction
                ?? FixtureReplanBattery.estimate(in: job.response, planID: planID, at: position)
        else { return Self.batteryRequired }
        let origin = WaypointDTO(longitude: body.longitude, latitude: body.latitude, name: nil)
        let response = await start(
            PlanCreateDTO(
                origin: origin, destination: body.destination ?? base.destination, via: body.via ?? [],
                userVehicleID: base.userVehicleID, drivingProfileID: base.drivingProfileID, startSocFraction: battery,
                departureTime: PlanTime.string(from: .now), preferences: base.preferences,
                constraints: base.constraints),
            recent: false)
        if response.status == 202, let id = try? JSONDecoder().decode(PlanDTO.self, from: response.body).id {
            await onPending(id, journeyID)
        }
        return response
    }

    /// Batarya tahmin edilemedi; istemci sürücüye sorar.
    private static let batteryRequired = FixtureTransport.Response.json(
        422,
        #"{"error":{"code":"validation_failed","message":"fixture","request_id":"fixture","#
            + #""fields":{"soc_fraction":"estimate_unavailable"}}}"#)

    /// Yolculuk fixture'ı için planın özeti; plan önerilen ya da bir alternatif olabilir. Plan yoksa ya da iptal
    /// edildiyse `nil`.
    public func journeySummary(of planID: String) -> FixturePlanJourneySummary? {
        guard let job = jobs.values.first(where: { $0.stations[planID] != nil }), !job.cancelled,
            let plan = try? JSONDecoder().decode(PlanDTO.self, from: job.response)
        else { return nil }
        let result = plan.id == planID ? plan.result : plan.alternatives?.first { $0.planID == planID }
        return FixturePlanJourneySummary(
            isFeasible: plan.feasibility == PlanDTO.feasible && result != nil,
            originName: result?.waypoints?.first?.name, destinationName: result?.waypoints?.last?.name,
            distanceM: result?.summary?.distanceM, totalDurationS: result?.summary?.totalDurationS,
            chargeStopCount: result.map { ($0.chargeStops ?? []).count })
    }

    /// Yolculuk fixture'ı için planın, konuma göre kalan kısmının tahmini; plan yoksa ya da konum rotadan uzaksa
    /// `nil` (`FixturePlanForecast`).
    public func forecast(of planID: String, at position: GeoCoordinate) -> FixturePlanForecast? {
        guard let job = jobs.values.first(where: { $0.stations[planID] != nil }), !job.cancelled else { return nil }
        return FixturePlanForecast.make(from: job.response, planID: planID, at: position, now: .now)
    }

    // MARK: - Yardımcılar

    private static let retryAfterSeconds = 30

    /// `evening` senaryosunda kalkışı akşama alır; diğerlerinde gövde aynen kalır.
    private func departing(_ body: PlanCreateDTO) -> PlanCreateDTO {
        guard scenario == .evening,
            let requested = body.departureTime.flatMap(PlanTime.date(from:)),
            let departure = FixtureRoutePlanScenario.eveningDeparture(on: requested, timeZone: timeZone)
        else { return body }
        return PlanCreateDTO(
            origin: body.origin, destination: body.destination, via: body.via, userVehicleID: body.userVehicleID,
            drivingProfileID: body.drivingProfileID, startSocFraction: body.startSocFraction,
            departureTime: PlanTime.string(from: departure),
            preferences: body.preferences, constraints: body.constraints)
    }

    /// Bacakların tahmini rotaları, eşzamanlı. Alınamayan bacak sonuçta yoktur; o bacağı içeren plan fixture
    /// çizgisiyle kalır.
    private func estimates(
        for legs: Set<FixtureRoutePlanReplay.Leg>
    ) async -> [FixtureRoutePlanReplay.Leg: RouteEstimate] {
        await withTaskGroup(of: (FixtureRoutePlanReplay.Leg, RouteEstimate?).self) { group in
            for leg in legs {
                group.addTask { [estimator] in (leg, try? await estimator.estimate([leg.from, leg.to]).primary) }
            }
            var result: [FixtureRoutePlanReplay.Leg: RouteEstimate] = [:]
            for await (leg, estimate) in group {
                result[leg] = estimate
            }
            return result
        }
    }

    /// Bitmiş plandaki her planın (önerilen ve alternatifler) noktalarının şarj istasyonları.
    private static func stations(in response: Data) -> [String: [String?]] {
        guard let dto = try? JSONDecoder().decode(PlanDTO.self, from: response), let id = dto.id else { return [:] }
        var stations: [String: [String?]] = [:]
        if let result = dto.result { stations[id] = (result.waypoints ?? []).map(\.stationID) }
        for alternative in dto.alternatives ?? [] {
            if let planID = alternative.planID { stations[planID] = (alternative.waypoints ?? []).map(\.stationID) }
        }
        return stations
    }

    private static func status(_ id: String, _ status: String, code: Int = 200) -> FixtureTransport.Response {
        .json(code, #"{"id": "\#(id)", "status": "\#(status)"}"#)
    }

    private static func event(_ number: Int, _ name: String, _ status: String) -> ServerSentEvent {
        ServerSentEvent(id: "\(number)", event: name, data: #"{"job_status":"\#(status)"}"#)
    }

    private static func segment(_ index: Int, of request: URLRequest) -> String {
        let segments = FixtureTransport.pathSegments(of: request)
        return segments.indices.contains(index) ? segments[index] : ""
    }
}
#endif
