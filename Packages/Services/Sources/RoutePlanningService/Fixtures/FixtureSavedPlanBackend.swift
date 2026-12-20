// Geçici veri (K-23, K-26): backend hazır olana kadar kayıtlı plan uç noktaları bu sunucudan gelir; backend
// bağlanınca dosya silinir.
#if DEBUG
import Foundation
import Networking
import OnsarjDomain

/// Kaydedilecek planın girdisi ve kayıt anındaki özeti.
struct FixtureSavedPlanSource {
    let body: PlanCreateDTO
    let distanceM: Double?
    let totalDurationS: Double?
    let chargeStopCount: Int?
}

/// Kayıtlı plan uç noktalarının bellekteki sunucusu (`/me/saved-plans`); planlar `FixtureRoutePlanServer`'dan
/// okunur. Backend gibi doğrular: ad 1–80 karakter (`422`), en çok `limit` kayıt (`409 saved_plans_full`),
/// bilinmeyen plan ya da kayıt `404`. Kayıtlar en yeni başta. Kayıtlı plandan hesap, plan sunucusunun `start`'ına
/// gider.
public actor FixtureSavedPlanBackend {
    /// Backend'in kayıt sınırı.
    static let defaultLimit = 50

    private let planServer: FixtureRoutePlanServer
    private let limit: Int
    private let now: @Sendable () -> Date
    private var plans: [SavedPlanDTO] = []
    private var count = 0

    public init(planServer: FixtureRoutePlanServer) {
        self.init(planServer: planServer, limit: Self.defaultLimit, now: Date.init)
    }

    init(planServer: FixtureRoutePlanServer, limit: Int, now: @escaping @Sendable () -> Date) {
        self.planServer = planServer
        self.limit = limit
        self.now = now
    }

    public nonisolated var routes: [FixtureTransport.Route] {
        [
            FixtureTransport.Route(.get, SavedPlanRequests.listPath) { _ in await self.list() },
            FixtureTransport.Route(.post, SavedPlanRequests.listPath) { await self.save($0) },
            FixtureTransport.Route(.patch, SavedPlanRequests.itemPath) { await self.rename($0) },
            FixtureTransport.Route(.delete, SavedPlanRequests.itemPath) { await self.delete($0) },
            FixtureTransport.Route(.post, SavedPlanRequests.runPath) { await self.run($0) },
        ]
    }

    private func list() -> FixtureTransport.Response {
        Self.encoded(200, SavedPlanListDTO(plans: plans))
    }

    private func save(_ request: URLRequest) async -> FixtureTransport.Response {
        guard let dto = Self.decoded(SavedPlanCreateDTO.self, request), Self.isValid(dto.name) else {
            return .error(422, code: "validation_failed")
        }
        guard let source = await planServer.savedPlanSource(of: dto.planID) else {
            return .error(404, code: "not_found")
        }
        guard plans.count < limit else { return .error(409, code: "saved_plans_full") }
        count += 1
        let body = source.body
        let saved = SavedPlanDTO(
            id: "saved_\(count)", name: dto.name, origin: body.origin, destination: body.destination, via: body.via,
            userVehicleID: body.userVehicleID, startSocFraction: body.startSocFraction, distanceM: source.distanceM,
            totalDurationS: source.totalDurationS, chargeStopCount: source.chargeStopCount,
            createdAt: PlanTime.string(from: now()))
        plans.insert(saved, at: 0)
        return Self.encoded(201, saved)
    }

    private func rename(_ request: URLRequest) -> FixtureTransport.Response {
        guard let index = index(of: request) else { return .error(404, code: "not_found") }
        guard let dto = Self.decoded(SavedPlanRenameDTO.self, request), Self.isValid(dto.name) else {
            return .error(422, code: "validation_failed")
        }
        let old = plans[index]
        plans[index] = SavedPlanDTO(
            id: old.id, name: dto.name, origin: old.origin, destination: old.destination, via: old.via,
            userVehicleID: old.userVehicleID, startSocFraction: old.startSocFraction, distanceM: old.distanceM,
            totalDurationS: old.totalDurationS, chargeStopCount: old.chargeStopCount, createdAt: old.createdAt)
        return Self.encoded(200, plans[index])
    }

    private func delete(_ request: URLRequest) -> FixtureTransport.Response {
        guard let index = index(of: request) else { return .error(404, code: "not_found") }
        plans.remove(at: index)
        return FixtureTransport.Response(status: 204, body: Data())
    }

    /// `POST /me/saved-plans/{id}/plans`: kayıtlı girdiyle, gövdedeki araç ve başlangıç bataryası öncelikli, şimdiki
    /// kalkışla yeni hesap. Tercih ve kısıt gönderilmez (sunucunun kayıtlı tercihleri geçerlidir).
    private func run(_ request: URLRequest) async -> FixtureTransport.Response {
        guard let index = index(of: request) else { return .error(404, code: "not_found") }
        let saved = plans[index]
        let override = Self.decoded(SavedPlanRunDTO.self, request)
        let body = PlanCreateDTO(
            origin: saved.origin, destination: saved.destination, via: saved.via ?? [],
            userVehicleID: override?.userVehicleID ?? saved.userVehicleID,
            startSocFraction: override?.startSocFraction ?? saved.startSocFraction,
            departureTime: PlanTime.string(from: now()), preferences: nil, constraints: nil)
        return await planServer.start(body)
    }

    private func index(of request: URLRequest) -> Int? {
        let segments = FixtureTransport.pathSegments(of: request)
        guard segments.count > 2 else { return nil }
        return plans.firstIndex { $0.id == segments[2] }
    }

    private static func isValid(_ name: String) -> Bool {
        (1...SavedPlan.maximumNameLength).contains(name.count)
    }

    private static func decoded<T: Decodable>(_ type: T.Type, _ request: URLRequest) -> T? {
        request.httpBody.flatMap { try? JSONDecoder().decode(type, from: $0) }
    }

    private static func encoded(_ status: Int, _ value: some Encodable) -> FixtureTransport.Response {
        FixtureTransport.Response(status: status, body: (try? JSONEncoder().encode(value)) ?? Data())
    }
}
#endif
