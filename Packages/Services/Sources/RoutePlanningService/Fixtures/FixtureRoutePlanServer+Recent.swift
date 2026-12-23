// Geçici veri (K-23, K-26): backend hazır olana kadar son planlar bu sunucudan gelir; backend bağlanınca dosya
// silinir.
#if DEBUG
import Foundation
import OnsarjDomain

/// Son planlar (`/me/recent-plans`): kullanıcının başlattığı hesaplar, en yeni başta, en çok `recentLimit` satır.
/// Aynı noktalarla yapılan plan tek satırdır ve en son haliyle başa çıkar (başlangıçta `sameOriginKm`, diğer
/// noktalarda `samePointKm` içindeki farklar aynı sayılır). Yolda yeniden planlar girmez (`start(_:recent:)`).
extension FixtureRoutePlanServer {
    static let recentLimit = 20
    static let sameOriginKm = 0.1
    static let samePointKm = 0.01

    /// Yeni hesabı listenin başına alır; aynı noktalı eski satır çıkar.
    func remember(_ id: String, body: PlanCreateDTO) {
        recentIDs.removeAll { old in job(old).map { Self.samePoints($0.body, body) } ?? true }
        recentIDs.insert(id, at: 0)
        recentIDs = Array(recentIDs.prefix(Self.recentLimit))
    }

    /// Satırlar, sözleşme biçiminde.
    func recentPlans(limit: Int) -> [RecentPlanDTO] {
        recentIDs.prefix(limit)
            .compactMap { id in
                guard let (body, plan) = job(id) else { return nil }
                let summary = plan.result?.summary
                return RecentPlanDTO(
                    planID: id, origin: body.origin, destination: body.destination, via: body.via,
                    userVehicleID: body.userVehicleID, drivingProfileID: nil, startSocFraction: body.startSocFraction,
                    distanceM: summary?.distanceM, totalDurationS: summary?.totalDurationS,
                    chargeStopCount: plan.result.map { ($0.chargeStops ?? []).count },
                    createdAt: body.departureTime)
            }
    }

    /// Satırı listeden kaldırır; satır yoksa `false`.
    func forgetRecent(_ id: String) -> Bool {
        guard recentIDs.contains(id) else { return false }
        recentIDs.removeAll { $0 == id }
        return true
    }

    private static func samePoints(_ lhs: PlanCreateDTO, _ rhs: PlanCreateDTO) -> Bool {
        let left = [lhs.origin] + lhs.via + [lhs.destination]
        let right = [rhs.origin] + rhs.via + [rhs.destination]
        guard left.count == right.count else { return false }
        return zip(left, right).enumerated()
            .allSatisfy { index, pair in
                guard let first = pair.0?.coordinate, let second = pair.1?.coordinate else { return false }
                let limit = index == 0 ? sameOriginKm : samePointKm
                return GeoDistance.kilometers(from: first, to: second) <= limit
            }
    }
}
#endif
