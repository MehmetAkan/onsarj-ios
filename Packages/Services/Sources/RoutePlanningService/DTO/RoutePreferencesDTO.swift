import OnsarjDomain

/// Rota tercihlerinin JSON biçimi: cihazdaki kayıt (`UserDefaultsRoutePreferencesStore`) ve plan isteğindeki
/// `preferences` alanı (`RoutePlanRequestDTO`). Biçim `Docs/Backend/route-preferences.md`'dedir.
struct RoutePreferencesDTO: Codable, Equatable {
    /// Tercih edilen ağ kaydı. Yeni biçim düz dizgedir; eski biçimdeki nesnenin yalnızca `id`'si okunur.
    struct Preferred: Codable, Equatable {
        let id: String

        init(id: String) {
            self.id = id
        }

        init(from decoder: Decoder) throws {
            if let id = try? decoder.singleValueContainer().decode(String.self) {
                self.id = id
            } else {
                id = try decoder.container(keyedBy: LegacyKeys.self).decode(String.self, forKey: .id)
            }
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            try container.encode(id)
        }

        private enum LegacyKeys: String, CodingKey {
            case id
        }
    }

    let chargeStops: String
    let avoid: [String]
    let preferredNetworks: [Preferred]
    let avoidedNetworks: [String]

    init(_ preferences: RoutePreferences) {
        chargeStops = Self.code(for: preferences.chargeStops)
        // Küme sırasızdır; kayıt kararlı olsun diye tanım sırasıyla yazılır.
        avoid = RouteAvoidance.allCases.filter(preferences.avoid.contains).map(Self.code(for:))
        preferredNetworks = preferences.preferredNetworks.map { Preferred(id: $0.rawValue) }
        avoidedNetworks = preferences.avoidedNetworks.map(\.rawValue)
    }

    var preferences: RoutePreferences {
        RoutePreferences(
            chargeStops: ChargeStopStrategy.allCases.first { Self.code(for: $0) == chargeStops } ?? .optimal,
            avoid: Set(avoid.compactMap { code in RouteAvoidance.allCases.first { Self.code(for: $0) == code } }),
            preferredNetworks: preferredNetworks.map { ChargingNetwork.ID($0.id) },
            avoidedNetworks: avoidedNetworks.map(ChargingNetwork.ID.init)
        )
    }

    static func code(for strategy: ChargeStopStrategy) -> String {
        switch strategy {
        case .optimal: "optimal"
        case .fewer: "fewer"
        case .fewest: "fewest"
        }
    }

    static func code(for avoidance: RouteAvoidance) -> String {
        switch avoidance {
        case .tolls: "tolls"
        case .highways: "highways"
        case .ferries: "ferries"
        case .borders: "borders"
        }
    }
}
