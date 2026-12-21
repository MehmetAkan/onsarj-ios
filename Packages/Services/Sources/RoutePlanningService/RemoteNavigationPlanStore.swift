import Foundation
import Networking
import OnsarjCore
import OnsarjDomain
import Storage

/// Navigasyondaki planın cihazdaki kopyası: `GET /plans/{id}` yanıtı olduğu gibi (`PlanDTO`) yerel veritabanında
/// tutulur ve okunurken gerçek eşleme yolundan geçer (`RoutePlanMapper.storedPlan`). Yalnızca son plan saklanır.
///
/// Veritabanı hatası navigasyonu durdurmaz: günlüğe yazılır, okuma `nil` döner.
public final class RemoteNavigationPlanStore: NavigationPlanStore {
    private static let kind = "navigation.plan"

    private let client: APIClient
    private let database: LocalDatabase
    private let log = Log(.routePlanning)

    public init(client: APIClient, database: LocalDatabase) {
        self.client = client
        self.database = database
    }

    public func storedPlan(_ id: RoutePlan.ID) async -> RoutePlan? {
        let document: LocalDatabase.Document?
        do throws(LocalDatabaseError) {
            document = try await database.document(kind: Self.kind, id: id.rawValue)
        } catch {
            log.error("Navigasyon planı okunamadı: \(error.summary)")
            return nil
        }
        guard let document else { return nil }
        do {
            let dto = try APIJSON.decoder().decode(PlanDTO.self, from: document.payload)
            return try RoutePlanMapper.storedPlan(from: dto, id: id.rawValue)
        } catch {
            log.error("Navigasyon planı çözülemedi: \(error)")
            return nil
        }
    }

    public func refreshPlan(_ id: RoutePlan.ID) async throws -> RoutePlan {
        let dto: PlanDTO
        do {
            dto = try await client.send(PlanRequests.plan(id.rawValue, geometry: .simplified))
        } catch let error as APIError {
            log.error("Navigasyon planı alınamadı: \(error.logSummary)")
            throw RemoteRoutePlanner.mapped(error, missingPlan: .expired)
        }
        let plan = try RoutePlanMapper.storedPlan(from: dto, id: id.rawValue)
        await keep(dto, id: id)
        return plan
    }

    public func discardPlans() async {
        do throws(LocalDatabaseError) {
            try await database.deleteDocuments(kind: Self.kind)
        } catch {
            log.error("Navigasyon planı silinemedi: \(error.summary)")
        }
    }

    /// Yanıtı önceki kopyanın yerine yazar.
    private func keep(_ dto: PlanDTO, id: RoutePlan.ID) async {
        do {
            let payload = try APIJSON.encoder().encode(dto)
            try await database.deleteDocuments(kind: Self.kind)
            try await database.save(
                LocalDatabase.Document(id: id.rawValue, payload: payload, updatedAt: .now), kind: Self.kind)
        } catch {
            log.error("Navigasyon planı saklanamadı: \(error)")
        }
    }
}
