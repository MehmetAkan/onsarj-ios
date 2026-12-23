import Foundation
import Networking
import OnsarjCore
import OnsarjDomain
import Storage

/// Yolculuklar, backend'den (`/journeys`; API-8). Bitmemiş yolculuk ve gönderilemeyen son konum cihazda saklanır
/// (`JourneyLocalStore`, CLAUDE.md 5.5).
///
/// Hata eşlemesi: `404` → `notFound`, `410` → `planExpired`; `409` koduna göre `planNotFeasible`, `stalePlan`,
/// `invalidTransition`, `versionConflict`; `403 registration_required` → `registrationRequired`; bağlantı sorunu →
/// `offline`; diğerleri `unavailable`.
public struct RemoteJourneyRepository: JourneyRepository {
    static let planNotFeasible = APIErrorCode(rawValue: "plan_not_feasible")
    static let stalePlan = APIErrorCode(rawValue: "stale_plan")
    static let invalidTransition = APIErrorCode(rawValue: "invalid_transition")
    static let versionConflict = APIErrorCode(rawValue: "version_conflict")

    /// `409` yanıtlarının koduna göre hatası.
    static let conflicts: [APIErrorCode: JourneyError] = [
        planNotFeasible: .planNotFeasible, stalePlan: .stalePlan, invalidTransition: .invalidTransition,
        versionConflict: .versionConflict,
    ]

    private let client: APIClient
    private let store: JourneyLocalStore
    private let log = Log(.journeys)

    /// - Parameters:
    ///   - client: Oturumun token'ını gönderen istemci.
    ///   - database: Bitmemiş yolculuğun ve bekleyen konumun saklandığı yerel veritabanı.
    public init(client: APIClient, database: LocalDatabase) {
        self.init(client: client, store: JourneyLocalStore(database: database))
    }

    init(client: APIClient, store: JourneyLocalStore) {
        self.client = client
        self.store = store
    }

    public func create(from planID: RoutePlan.ID) async throws -> Journey {
        try await remembered(send(try JourneyRequests.create(planID)))
    }

    public func journey(_ id: Journey.ID) async throws -> Journey {
        try await remembered(send(JourneyRequests.journey(id)))
    }

    public func journeys(activeOnly: Bool) async throws -> [JourneySummary] {
        JourneyMapper.summaries(from: try await send(JourneyRequests.list(activeOnly: activeOnly)))
    }

    public func perform(_ action: JourneyAction, on id: Journey.ID, expectedVersion: Int?) async throws -> Journey {
        try await remembered(send(try JourneyRequests.perform(action, on: id, expectedVersion: expectedVersion)))
    }

    public func applyPlan(_ planID: RoutePlan.ID, to id: Journey.ID) async throws -> Journey {
        try await remembered(send(try JourneyRequests.applyPlan(planID, to: id)))
    }

    public func report(_ position: JourneyPosition, for id: Journey.ID) async throws {
        let checkpoint = await store.checkpoint(for: position, of: id)
        do {
            try await deliver(checkpoint, for: id)
        } catch JourneyError.offline {
            await store.keepPending(checkpoint, for: id)
        }
    }

    public func sendPendingPosition(for id: Journey.ID) async throws {
        guard let pending = await store.pending(for: id) else { return }
        try await deliver(pending, for: id)
    }

    public func lastKnownActiveJourney() async -> Journey? {
        await store.activeJourney()
    }

    public func keepPendingActions(_ actions: [JourneyAction], for id: Journey.ID) async {
        await store.keepPendingActions(actions.map { JourneyMapper.dto(from: $0, expectedVersion: nil) }, for: id)
    }

    public func pendingActions(for id: Journey.ID) async -> [JourneyAction] {
        await store.pendingActions(for: id).compactMap(JourneyMapper.action(from:))
    }

    // MARK: - Yardımcılar

    private func deliver(_ checkpoint: JourneyCheckpoint, for id: Journey.ID) async throws {
        _ = try await send(try JourneyRequests.checkpoint(checkpoint, for: id))
        await store.clearPending(upTo: checkpoint.sequence, for: id)
    }

    private func remembered(_ dto: JourneyDTO) async throws -> Journey {
        guard let journey = JourneyMapper.journey(from: dto) else {
            log.notice("Yolculuk yanıtı eksik alanlı; yok sayıldı")
            throw JourneyError.unavailable
        }
        await store.remember(dto, journey: journey)
        return journey
    }

    private func send<Response>(_ request: APIRequest<Response>) async throws -> Response {
        do {
            return try await client.send(request)
        } catch let error as APIError {
            log.notice("Yolculuk isteği başarısız (\(request.pathTemplate)): \(error.logSummary)")
            throw Self.mapped(error)
        }
    }

    static func mapped(_ error: APIError) -> JourneyError {
        if error.isConnectionProblem { return .offline }
        guard case .server(let server) = error else { return .unavailable }
        switch server.httpStatus {
        case 403 where server.code == .registrationRequired: return .registrationRequired
        case 404: return .notFound
        case 410: return .planExpired
        case 409: return conflicts[server.code] ?? .unavailable
        default: return .unavailable
        }
    }
}
