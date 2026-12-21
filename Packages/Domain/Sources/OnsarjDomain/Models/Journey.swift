import Foundation

/// Bir plandan başlatılan yolculuk: navigasyonun sunucudaki kaydı (`POST /journeys`). Durumu eylemlerle ilerler
/// (`JourneyAction`); her değişiklikte `version` artar.
public struct Journey: Sendable, Hashable, Identifiable {
    public struct ID: Sendable, Hashable {
        public let rawValue: String

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }
    }

    public let id: ID
    public let state: JourneyState
    /// Navigasyonun izlediği plan.
    public let activePlanID: RoutePlan.ID
    /// Hesaplanmakta olan ya da uygulanmayı bekleyen yeniden plan.
    public let pendingPlanID: RoutePlan.ID?
    /// Eşzamanlı değişikliği yakalamak için (`expected_version`).
    public let version: Int
    /// Sunucunun bildiği son konum.
    public let lastCheckpoint: JourneyCheckpoint?
    public let createdAt: Date
    public let updatedAt: Date
    /// Bitiş (tamamlanma ya da iptal) anı.
    public let endedAt: Date?

    public init(
        id: ID,
        state: JourneyState,
        activePlanID: RoutePlan.ID,
        pendingPlanID: RoutePlan.ID?,
        version: Int,
        lastCheckpoint: JourneyCheckpoint?,
        createdAt: Date,
        updatedAt: Date,
        endedAt: Date?
    ) {
        self.id = id
        self.state = state
        self.activePlanID = activePlanID
        self.pendingPlanID = pendingPlanID
        self.version = version
        self.lastCheckpoint = lastCheckpoint
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.endedAt = endedAt
    }
}
