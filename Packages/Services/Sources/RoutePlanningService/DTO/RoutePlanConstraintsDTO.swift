import OnsarjDomain

/// Plan isteğindeki `constraints` alanı: kullanıcının bu yolculuktaki durak kısıtları ("Durağı düzenle"). Biçim
/// `Docs/Backend/routes.md`'dedir. Kümeler ve sözlükler kararlı olsun diye kimliğe göre sıralı yazılır.
struct RoutePlanConstraintsDTO: Codable, Equatable {
    struct Replacement: Codable, Equatable {
        let originalStationId: String
        let replacementStationId: String
    }

    let replacedStops: [Replacement]
    let avoidedStationIds: [String]
    let pinnedStationIds: [String]
    /// İstasyon kimliği → en az mola süresi (dk).
    let minimumStopMinutes: [String: Int]
    /// İstasyon kimliği → çıkış yüzdesi (0…100).
    let departureTargetPercent: [String: Int]
    let sameSideOnly: Bool

    init(
        replacedStops: [Replacement],
        avoidedStationIds: [String],
        pinnedStationIds: [String],
        minimumStopMinutes: [String: Int],
        departureTargetPercent: [String: Int],
        sameSideOnly: Bool
    ) {
        self.replacedStops = replacedStops
        self.avoidedStationIds = avoidedStationIds
        self.pinnedStationIds = pinnedStationIds
        self.minimumStopMinutes = minimumStopMinutes
        self.departureTargetPercent = departureTargetPercent
        self.sameSideOnly = sameSideOnly
    }

    init(_ constraints: RoutePlanConstraints) {
        self.init(
            replacedStops: constraints.replacedStops.map {
                Replacement(
                    originalStationId: $0.originalStationID.rawValue,
                    replacementStationId: $0.replacementStationID.rawValue)
            },
            avoidedStationIds: constraints.avoidedStationIDs.map(\.rawValue).sorted(),
            pinnedStationIds: constraints.pinnedStationIDs.map(\.rawValue).sorted(),
            minimumStopMinutes: Dictionary(
                uniqueKeysWithValues: constraints.minimumStopMinutes.map { ($0.key.rawValue, $0.value) }),
            departureTargetPercent: Dictionary(
                uniqueKeysWithValues: constraints.departureTargetPercent.map { ($0.key.rawValue, $0.value) }),
            sameSideOnly: constraints.sameSideOnly
        )
    }
}
