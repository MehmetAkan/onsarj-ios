// Geçici veri (K-23, K-26): backend hazır olana kadar yolculuk uç noktaları bu sunucudan gelir; backend bağlanınca
// dosya silinir.
#if DEBUG
import Foundation
import Networking
import OnsarjDomain

/// Yolculuğun başlatıldığı planın fixture'daki hali: uygulanabilirliği ve liste satırındaki özeti.
public struct FixtureJourneyPlan: Sendable {
    let isFeasible: Bool
    let originName: String?
    let destinationName: String?
    let distanceM: Double?
    let totalDurationS: Double?
    let chargeStopCount: Int?

    public init(
        isFeasible: Bool,
        originName: String?,
        destinationName: String?,
        distanceM: Double?,
        totalDurationS: Double?,
        chargeStopCount: Int?
    ) {
        self.isFeasible = isFeasible
        self.originName = originName
        self.destinationName = destinationName
        self.distanceM = distanceM
        self.totalDurationS = totalDurationS
        self.chargeStopCount = chargeStopCount
    }
}

/// Yolculuk uç noktalarının bellekteki sunucusu (`/journeys`). Backend gibi doğrular: bilinmeyen plan ya da yolculuk
/// `404`, uygulanamaz plan `409 plan_not_feasible`, geçersiz geçiş `409 invalid_transition` (tablo
/// `JourneyState.applying`), tutmayan sürüm `409 version_conflict`, `finish_charging` dışında `station_id` `422`,
/// bekleyen olmayan planın uygulanması `409 stale_plan`. Aynı plan için ikinci oluşturma aynı yolculuğu döner.
/// Konumda yalnızca en büyük sıra numaralı kayıt tutulur; bitmiş yolculukta konum etkisizdir. Haber alınmayan yolculuk
/// her istekten önce kapatılır (`end_reason: abandoned`, `abandonmentInterval`).
///
/// Canlı akış (`GET /journeys/{id}/events`): yolculuğun güncel hali (`journey`) ve tahmin varsa `forecast` olayı
/// gelir, bağlantı hemen kapanır (gerçek sunucu 5 dakika açık tutar). Olay kimliği sürüm ve konum sırasıdır;
/// `Last-Event-ID` güncel kimlikse olay gelmez. `GET /journeys/{id}` tahmini (`JourneyDetail.forecast`) de taşır.
/// Tahmin plan sunucusundan, son konuma göre hesaplanır (`forecast`); konum yoksa ya da yolculuk bittiyse yoktur.
public actor FixtureJourneyBackend {
    private let plans: @Sendable (String) async -> FixtureJourneyPlan?
    private let forecasts: @Sendable (_ planID: String, _ position: GeoCoordinate) async -> FixtureJourneyForecast?
    private let now: @Sendable () -> Date
    private var journeys: [JourneyDTO] = []
    private var count = 0

    /// - Parameters:
    ///   - plans: Plan kimliğine göre planın hali; plan yoksa `nil`.
    ///   - forecasts: Planın, konuma göre kalan kısmının tahmini; yoksa `nil`.
    public init(
        plans: @escaping @Sendable (String) async -> FixtureJourneyPlan?,
        forecasts: @escaping @Sendable (String, GeoCoordinate) async -> FixtureJourneyForecast? = { _, _ in nil }
    ) {
        self.init(plans: plans, forecasts: forecasts, now: Date.init)
    }

    init(
        plans: @escaping @Sendable (String) async -> FixtureJourneyPlan?,
        forecasts: @escaping @Sendable (String, GeoCoordinate) async -> FixtureJourneyForecast? = { _, _ in nil },
        now: @escaping @Sendable () -> Date
    ) {
        self.plans = plans
        self.forecasts = forecasts
        self.now = now
    }

    public nonisolated var routes: [FixtureTransport.Route] {
        [
            FixtureTransport.Route(.get, JourneyRequests.listPath) { await self.list($0) },
            FixtureTransport.Route(.post, JourneyRequests.listPath) { await self.create($0) },
            FixtureTransport.Route(.get, JourneyRequests.itemPath) { await self.item($0) },
            FixtureTransport.Route(.post, JourneyRequests.actionsPath) { await self.act($0) },
            FixtureTransport.Route(.post, JourneyRequests.checkpointsPath) { await self.checkpoint($0) },
            FixtureTransport.Route(.post, JourneyRequests.appliedPlanPath) { await self.applyPlan($0) },
            FixtureTransport.Route(.get, JourneyRequests.eventsPath) { await self.events($0) },
        ]
    }

    /// Yolculuğun etkin planı; yolculuk yoksa `nil` (yeniden planlama sunucusu için).
    public func activePlanID(of journeyID: String) -> String? {
        journeys.first { $0.id == journeyID }?.activePlanID
    }

    /// Bekleyen yeniden plan (yeniden planlama sunucusu ve testler için).
    public func setPendingPlan(_ planID: String?, for journeyID: String) {
        guard let index = journeys.firstIndex(where: { $0.id == journeyID }) else { return }
        journeys[index] = Self.changed(journeys[index], at: now(), pendingPlanID: .some(planID))
    }

    // MARK: - Uç noktalar

    private func list(_ request: URLRequest) -> FixtureTransport.Response {
        closeAbandoned()
        let activeOnly = Self.asksActiveOnly(request)
        let items = journeys.filter { !activeOnly || !Self.isFinished($0) }
        return Self.encoded(200, JourneyListDTO(journeys: items))
    }

    private func create(_ request: URLRequest) async -> FixtureTransport.Response {
        guard let body = Self.decoded(JourneyPlanBodyDTO.self, request) else {
            return .error(422, code: "validation_failed")
        }
        if let existing = journeys.first(where: { $0.activePlanID == body.planID }) {
            return Self.encoded(201, existing)
        }
        guard let plan = await plans(body.planID) else { return .error(404, code: "not_found") }
        guard plan.isFeasible else { return .error(409, code: "plan_not_feasible") }
        count += 1
        let date = now()
        let journey = JourneyDTO(
            id: "journey_\(count)", state: "created", activePlanID: body.planID, pendingPlanID: nil, version: 1,
            lastCheckpoint: nil, createdAt: date, updatedAt: date, endedAt: nil, endReason: nil,
            originName: plan.originName, destinationName: plan.destinationName, distanceM: plan.distanceM,
            totalDurationS: plan.totalDurationS, chargeStopCount: plan.chargeStopCount)
        journeys.insert(journey, at: 0)
        return Self.encoded(201, journey)
    }

    private func item(_ request: URLRequest) async -> FixtureTransport.Response {
        closeAbandoned()
        guard let index = index(of: request) else { return .error(404, code: "not_found") }
        let journey = journeys[index]
        return Self.encoded(200, JourneyDetailDTO(journey: journey, forecast: await forecast(of: journey)))
    }

    private func events(_ request: URLRequest) async -> FixtureTransport.Response {
        closeAbandoned()
        guard let index = index(of: request) else { return .error(404, code: "not_found") }
        let journey = journeys[index]
        let eventID = "\(journey.version ?? 0).\(journey.lastCheckpoint?.sequence ?? 0)"
        guard request.value(forHTTPHeaderField: "Last-Event-ID") != eventID else { return .eventStream([]) }
        var events = [ServerSentEvent(id: eventID, event: "journey", data: Self.json(journey))]
        if let forecast = await forecast(of: journey) {
            events.append(ServerSentEvent(id: eventID, event: "forecast", data: Self.json(forecast)))
        }
        return .eventStream(events)
    }

    /// Son konuma göre tahmin; konum yoksa ya da yolculuk bittiyse `nil`.
    private func forecast(of journey: JourneyDTO) async -> JourneyForecastDTO? {
        guard !Self.isFinished(journey), let planID = journey.activePlanID, let checkpoint = journey.lastCheckpoint,
            let latitude = checkpoint.latitude, let longitude = checkpoint.longitude
        else { return nil }
        let position = GeoCoordinate(latitude: latitude, longitude: longitude)
        return await forecasts(planID, position)?.dto(planID: planID, checkpoint: checkpoint)
    }

    private func act(_ request: URLRequest) -> FixtureTransport.Response {
        closeAbandoned()
        guard let index = index(of: request) else { return .error(404, code: "not_found") }
        guard let body = Self.decoded(JourneyActionDTO.self, request),
            let kind = JourneyMapper.actionKind(named: body.action),
            body.stationID == nil || kind == .finishCharging
        else { return .error(422, code: "validation_failed") }
        let action = JourneyAction(kind: kind, stationID: body.stationID.map(Station.ID.init))
        let journey = journeys[index]
        if let expected = body.expectedVersion, expected != journey.version {
            return .error(409, code: "version_conflict")
        }
        guard let state = journey.state.flatMap(JourneyMapper.state(from:)),
            let next = state.applying(action)
        else { return .error(409, code: "invalid_transition") }
        journeys[index] = Self.changed(journey, at: now(), state: JourneyMapper.name(of: next))
        return Self.encoded(200, journeys[index])
    }

    private func checkpoint(_ request: URLRequest) -> FixtureTransport.Response {
        closeAbandoned()
        guard let index = index(of: request) else { return .error(404, code: "not_found") }
        guard let body = Self.decoded(CheckpointDTO.self, request), let sequence = body.sequence, sequence >= 1,
            JourneyMapper.checkpoint(from: body) != nil
        else { return .error(422, code: "validation_failed") }
        let journey = journeys[index]
        guard !Self.isFinished(journey), sequence > (journey.lastCheckpoint?.sequence ?? 0) else {
            return FixtureTransport.Response(status: 204, body: Data())
        }
        journeys[index] = Self.changed(journey, at: now(), checkpoint: body)
        return FixtureTransport.Response(status: 204, body: Data())
    }

    private func applyPlan(_ request: URLRequest) -> FixtureTransport.Response {
        closeAbandoned()
        guard let index = index(of: request) else { return .error(404, code: "not_found") }
        guard let body = Self.decoded(JourneyPlanBodyDTO.self, request) else {
            return .error(422, code: "validation_failed")
        }
        let journey = journeys[index]
        guard journey.pendingPlanID == body.planID else { return .error(409, code: "stale_plan") }
        journeys[index] = Self.changed(journey, at: now(), activePlanID: body.planID, pendingPlanID: .some(nil))
        return Self.encoded(200, journeys[index])
    }

    /// Süresi dolan bitmemiş yolculukları kapatır (sunucunun zamanlanmış işinin karşılığı).
    private func closeAbandoned() {
        let date = now()
        journeys = journeys.map { Self.abandoned($0, at: date) ?? $0 }
    }

    private func index(of request: URLRequest) -> Int? {
        let segments = FixtureTransport.pathSegments(of: request)
        guard segments.count > 1 else { return nil }
        return journeys.firstIndex { $0.id == segments[1] }
    }
}
#endif
