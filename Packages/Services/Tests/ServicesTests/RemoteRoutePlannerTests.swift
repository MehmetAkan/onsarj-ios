import Foundation
import Networking
import OnsarjDomain
import Testing
import os

@testable import RoutePlanningService

/// Planlayıcının sahte sunucusu: yanıtlar "YÖNTEM yol" başına sırayla verilir (son yanıt tekrarlanır), istekler
/// kaydedilir. Tanımlı olmayan uç nokta `404 not_found` döner.
private actor PlanServer {
    struct Request: Equatable {
        let method: String
        let path: String
        let query: [String: String]
        let idempotencyKey: String?
    }

    private(set) var requests: [Request] = []
    private var replies: [String: [FixtureTransport.Response]]
    private let delays: [String: Duration]

    init(_ replies: [String: [FixtureTransport.Response]], delays: [String: Duration] = [:]) {
        self.replies = replies
        self.delays = delays
    }

    func respond(to request: URLRequest) async -> FixtureTransport.Response {
        let method = request.httpMethod ?? "GET"
        let path = String(request.url?.path().dropFirst("/v1".count) ?? "")
        let items = request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems } ?? []
        requests.append(
            Request(
                method: method, path: path,
                query: Dictionary(items.map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { _, last in last }),
                idempotencyKey: request.value(forHTTPHeaderField: IdempotencyKey.headerName)))
        let key = "\(method) \(path)"
        if let delay = delays[key] { try? await Task.sleep(for: delay) }
        guard var queue = replies[key], let first = queue.first else { return .error(404, code: "not_found") }
        if queue.count > 1 { queue.removeFirst() }
        replies[key] = queue
        return first
    }

    /// Yöntemi ve yolu eşleşen istekler.
    func requests(_ method: String, _ path: String) -> [Request] {
        requests.filter { $0.method == method && $0.path == path }
    }

    var transport: FixtureTransport {
        let paths = [
            "/plans", "/plans/{id}", "/plans/{id}/events", "/plans/{id}/cancel",
            "/plans/{id}/charge-stops/{waypoint_index}/alternatives",
        ]
        let methods: [APIRequest<EmptyResponse>.Method] = [.get, .post]
        var routes: [FixtureTransport.Route] = []
        for path in paths {
            for method in methods {
                routes.append(FixtureTransport.Route(method, path) { request in await self.respond(to: request) })
            }
        }
        return FixtureTransport(routes: routes)
    }
}

/// İlk `drops` isteği sunucuya iletir ama yanıtını "kaybeder": bağlantı koptu (`URLError`).
private struct DroppingTransport: HTTPTransport {
    let base: FixtureTransport
    let drops: OSAllocatedUnfairLock<Int>

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let response = try await base.send(request)
        let drop = drops.withLock { count in
            defer { count = max(0, count - 1) }
            return count > 0
        }
        if drop { throw URLError(.networkConnectionLost) }
        return response
    }
}

/// Bildirilen aşamaları tutar.
private actor Stages {
    private(set) var values: [RoutePlanStage] = []

    func append(_ stage: RoutePlanStage) {
        values.append(stage)
    }
}

@Suite("Plan: backend istemcisi (POST, SSE, GET)")
struct RemoteRoutePlannerTests {
    private static let queued = FixtureTransport.Response.json(202, #"{"id": "plan_1", "status": "queued"}"#)
    private static let running = FixtureTransport.Response.json(200, #"{"id": "plan_1", "status": "running"}"#)
    private static let finished = FixtureTransport.Response(status: 200, body: PlanJSON.plan())
    private static let fast = RemoteRoutePlanner.Timing(
        pollInterval: .milliseconds(10), deadline: .seconds(5), busyRetryCap: .milliseconds(10),
        streamPolicy: EventStreamPolicy(maxReconnectAttempts: 0, reconnectDelay: .zero) {
            PlanEvent.terminalNames.contains($0.event)
        })

    private static func events(_ names: [(String, String)]) -> FixtureTransport.Response {
        var events: [ServerSentEvent] = []
        for (index, event) in names.enumerated() {
            events.append(ServerSentEvent(id: "\(index + 1)", event: event.0, data: event.1))
        }
        return .eventStream(events)
    }

    private static let allStages = events([
        ("queued", #"{"job_status":"queued"}"#),
        ("stage", #"{"job_status":"running","stage":"routing"}"#),
        ("stage", #"{"job_status":"running","stage":"optimizing"}"#),
        ("stage", #"{"job_status":"running","stage":"future_stage"}"#),
        ("stage", #"{"job_status":"running","stage":"verifying"}"#),
        ("completed", #"{"job_status":"succeeded","feasibility":"feasible","plan_id":"plan_1"}"#),
    ])

    private static func request() throws -> RoutePlanRequest {
        let points = [
            RoutePoint(kind: .currentLocation),
            RoutePoint(
                kind: .place(
                    name: "Karaman", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.18, longitude: 33.21))),
            RoutePoint(
                kind: .place(
                    name: "Gaziantep", subtitle: nil, coordinate: GeoCoordinate(latitude: 37.07, longitude: 37.38))),
        ]
        return RoutePlanRequest(
            draft: try #require(RouteDraft(points: points)),
            currentLocation: GeoCoordinate(latitude: 36.88, longitude: 30.70), vehicleID: Vehicle.ID("veh_1"),
            drivingProfileID: DrivingProfile.ID("prof_1"), startBattery: BatteryLevel(percent: 80),
            preferences: .default, departureTime: Date(timeIntervalSince1970: 1_796_817_600))
    }

    private static func planner(_ server: PlanServer, drops: Int = 0) async -> RemoteRoutePlanner {
        let base = await server.transport
        let transport = DroppingTransport(base: base, drops: OSAllocatedUnfairLock(initialState: drops))
        let client = APIClient(
            configuration: FixtureTransport.configuration, transport: transport, tokens: StaticTokens())
        return RemoteRoutePlanner(client: client, timing: fast)
    }

    @Test("Mutlu yol: POST, olay akışı, tam GET; aşamalar sırayla ve birer kez, tanınmayan aşama atlanır")
    func happyPath() async throws {
        let server = PlanServer([
            "POST /plans": [Self.queued], "GET /plans/plan_1/events": [Self.allStages],
            "GET /plans/plan_1": [Self.finished],
        ])
        let stages = Stages()
        let plans = try await Self.planner(server).plan(try Self.request()) { await stages.append($0) }
        #expect(plans.map(\.id.rawValue) == ["plan_1"])
        #expect(await stages.values == RoutePlanStage.allCases)
        let post = try #require(await server.requests("POST", "/plans").first)
        #expect(post.query["geometry"] == "none" && post.idempotencyKey?.isEmpty == false)
        #expect(await server.requests("GET", "/plans/plan_1").map { $0.query["geometry"] } == ["simplified"])
        #expect(await server.requests("POST", "/plans/plan_1/cancel").isEmpty)
    }

    @Test("Hesap başarısız: failure.retryable hataya taşınır")
    func failedJob() async throws {
        for retryable in [true, false] {
            let failed = FixtureTransport.Response.json(
                200,
                #"{"id": "plan_1", "status": "failed", "failure": {"reason": "timeout", "retryable": \#(retryable)}}"#)
            let server = PlanServer([
                "POST /plans": [Self.queued],
                "GET /plans/plan_1/events": [Self.events([("failed", #"{"job_status":"failed"}"#)])],
                "GET /plans/plan_1": [failed],
            ])
            await #expect(throws: RoutePlanError.failed(retryable: retryable)) {
                try await Self.planner(server).plan(try Self.request())
            }
        }
    }

    @Test("Akış uç olaysız biterse durum yoklanır; bitince tam plan alınır")
    func pollsAfterStreamEnds() async throws {
        let server = PlanServer([
            "POST /plans": [Self.queued], "GET /plans/plan_1/events": [Self.events([])],
            "GET /plans/plan_1": [Self.running, Self.running, Self.finished],
        ])
        let plans = try await Self.planner(server).plan(try Self.request())
        #expect(!plans.isEmpty)
        let geometries = await server.requests("GET", "/plans/plan_1").map { $0.query["geometry"] }
        #expect(geometries == ["none", "none", "none", "simplified"])
    }

    @Test("Yanıtı kaybolan POST aynı Idempotency-Key ile bir kez yeniden gönderilir")
    func retriesLostCreate() async throws {
        let server = PlanServer([
            "POST /plans": [Self.queued], "GET /plans/plan_1/events": [Self.allStages],
            "GET /plans/plan_1": [Self.finished],
        ])
        _ = try await Self.planner(server, drops: 1).plan(try Self.request())
        let keys = await server.requests("POST", "/plans").map(\.idempotencyKey)
        #expect(keys.count == 2 && keys[0] == keys[1])
    }

    @Test("429: eşzamanlı sınır bir kez beklenip yeniden denenir; istek sınırı rateLimited olur")
    func rateLimits() async throws {
        let busy = FixtureTransport.Response.error(429, code: "too_many_active_plans", headers: ["Retry-After": "5"])
        let server = PlanServer([
            "POST /plans": [busy, Self.queued], "GET /plans/plan_1/events": [Self.allStages],
            "GET /plans/plan_1": [Self.finished],
        ])
        _ = try await Self.planner(server).plan(try Self.request())
        #expect(await server.requests("POST", "/plans").count == 2)

        let limited = FixtureTransport.Response.error(429, code: "rate_limited", headers: ["Retry-After": "7"])
        let blocked = PlanServer(["POST /plans": [limited]])
        await #expect(throws: RoutePlanError.rateLimited(retryAfter: .seconds(7))) {
            try await Self.planner(blocked).plan(try Self.request())
        }
        let stillBusy = PlanServer(["POST /plans": [busy]])
        await #expect(throws: RoutePlanError.rateLimited(retryAfter: .seconds(5))) {
            try await Self.planner(stillBusy).plan(try Self.request())
        }
    }

    @Test("Hata eşlemesi: 503 yeniden denenebilir, 410 süresi dolmuş, bağlantı yok offline")
    func errorMapping() async throws {
        let busy = PlanServer(["POST /plans": [.error(503, code: "planner_busy")]])
        await #expect(throws: RoutePlanError.failed(retryable: true)) {
            try await Self.planner(busy).plan(try Self.request())
        }
        let gone = PlanServer([
            "POST /plans": [Self.queued], "GET /plans/plan_1/events": [Self.allStages],
            "GET /plans/plan_1": [.error(410, code: "plan_expired")],
        ])
        await #expect(throws: RoutePlanError.expired) { try await Self.planner(gone).plan(try Self.request()) }
        let offline = PlanServer(["POST /plans": [Self.queued]])
        await #expect(throws: RoutePlanError.offline) {
            try await Self.planner(offline, drops: 2).plan(try Self.request())
        }
    }

    @Test("Görev iptal edilince sunucudaki hesap iptal edilir")
    func cancelsRemotely() async throws {
        let server = PlanServer(
            ["POST /plans": [Self.queued], "GET /plans/plan_1/events": [Self.allStages]],
            delays: ["GET /plans/plan_1/events": .seconds(10)])
        let planner = await Self.planner(server)
        let request = try Self.request()
        let task = Task { try await planner.plan(request) }
        while await server.requests("GET", "/plans/plan_1/events").isEmpty { await Task.yield() }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        let deadline = ContinuousClock.now + .seconds(2)
        while await server.requests("POST", "/plans/plan_1/cancel").isEmpty, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(await server.requests("POST", "/plans/plan_1/cancel").count == 1)
    }

    @Test("Alternatifler planın kendi kimliği ve durağın sırasıyla istenir; şarj durağı değilse istek gitmez")
    func alternatives() async throws {
        let alternatives = """
            {"alternatives": [{"station": \(PlanJSON.station), "trip_delta_s": 180, "detour_s": 240,
              "road_side": "same_side", "position": "earlier", "arrive_soc_fraction": 0.23, "power_kw": 150}]}
            """
        let server = PlanServer([
            "POST /plans": [Self.queued], "GET /plans/plan_1/events": [Self.allStages],
            "GET /plans/plan_1": [Self.finished],
            "GET /plans/plan_1/charge-stops/1/alternatives": [.json(200, alternatives)],
        ])
        let planner = await Self.planner(server)
        let request = try Self.request()
        let plan = try #require(try await planner.plan(request).first)
        let result = try await planner.alternatives(for: 1, in: plan, request: request)
        #expect(result.map(\.station.id.rawValue) == ["st_050"] && result[0].tripDeltaMinutes == 3)
        #expect(
            await server.requests("GET", "/plans/plan_1/charge-stops/1/alternatives").map { $0.query["limit"] }
                == ["8"])
        await #expect(throws: RoutePlanError.unavailable) {
            try await planner.alternatives(for: 0, in: plan, request: request)
        }
    }
}
