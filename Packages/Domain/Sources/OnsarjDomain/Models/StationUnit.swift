/// Bir şarj ünitesi (backend'de `Evse`): aynı anda bir aracı şarj eden nokta. Bir ünitede birden çok konnektör
/// bulunabilir; durum ünitenin tamamı içindir.
public struct StationUnit: Sendable, Hashable {
    /// Ünitedeki bir konnektör.
    public struct Connector: Sendable, Hashable {
        public let type: ConnectorType
        /// En yüksek güç (kW); bilinmiyorsa `nil`.
        public let maxPowerKw: Double?

        public init(type: ConnectorType, maxPowerKw: Double?) {
            self.type = type
            self.maxPowerKw = maxPowerKw
        }
    }

    /// `available`, `unavailable` ya da `unknown`.
    public let availability: StationAvailability
    public let connectors: [Connector]

    public init(availability: StationAvailability, connectors: [Connector]) {
        self.availability = availability
        self.connectors = connectors
    }
}

extension [StationUnit] {
    /// Boş ünite sayısı; hiçbir ünitenin durumu bilinmiyorsa (ya da ünite yoksa) `nil`.
    public var availableCount: Int? {
        guard contains(where: { $0.availability != .unknown }) else { return nil }
        return count { $0.availability == .available }
    }

    /// Konnektörler tür ve güce göre gruplanır; her grup o konnektörü taşıyan üniteleri sayar. Sıra: güçlüden
    /// zayıfa (gücü bilinmeyen sonda), eşitlikte konnektör türünün sırası.
    public var connectorGroups: [ConnectorGroup] {
        var units: [StationUnit.Connector: [StationUnit]] = [:]
        for unit in self {
            for key in Set(unit.connectors) {
                units[key, default: []].append(unit)
            }
        }
        let order = ConnectorType.allCases
        return
            units
            .map { key, units in
                ConnectorGroup(
                    type: key.type, maxPowerKw: key.maxPowerKw, total: units.count, available: units.availableCount)
            }
            .sorted { lhs, rhs in
                let lhsPower = lhs.maxPowerKw ?? -1
                let rhsPower = rhs.maxPowerKw ?? -1
                if lhsPower != rhsPower { return lhsPower > rhsPower }
                return (order.firstIndex(of: lhs.type) ?? 0) < (order.firstIndex(of: rhs.type) ?? 0)
            }
    }
}
