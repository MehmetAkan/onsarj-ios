// Şema: `RoutePreferences` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import OnsarjDomain

/// `GET`/`PUT /me/route-preferences` gövdesi: kullanıcının hesabındaki rota tercihleri. `PUT` nesnenin tamamını
/// gönderir; eksik alan varsayılana döner.
///
/// Kalıcı kaçınılan istasyonlar sözleşmede yoktur; cihazda kalır (`UserDefaultsRoutePreferencesStore`). Cihazdaki
/// kaydın ve plan isteğinin biçimi ayrıdır (`RoutePreferencesDTO`).
struct UserRoutePreferencesDTO: Codable, Equatable {
    let chargeStops: String
    let avoid: [String]
    let preferredNetworkIDs: [String]
    let avoidedNetworkIDs: [String]

    enum CodingKeys: String, CodingKey {
        case chargeStops = "charge_stops"
        case avoid
        case preferredNetworkIDs = "preferred_network_ids"
        case avoidedNetworkIDs = "avoided_network_ids"
    }

    init(chargeStops: String, avoid: [String], preferredNetworkIDs: [String], avoidedNetworkIDs: [String]) {
        self.chargeStops = chargeStops
        self.avoid = avoid
        self.preferredNetworkIDs = preferredNetworkIDs
        self.avoidedNetworkIDs = avoidedNetworkIDs
    }

    /// Kaçınılan istasyonlar gönderilmez.
    init(_ preferences: RoutePreferences) {
        chargeStops = RoutePreferencesDTO.code(for: preferences.chargeStops)
        // Küme sırasızdır; istek kararlı olsun diye tanım sırasıyla yazılır.
        avoid = RouteAvoidance.allCases.filter(preferences.avoid.contains).map(RoutePreferencesDTO.code(for:))
        preferredNetworkIDs = preferences.preferredNetworks.map(\.rawValue)
        avoidedNetworkIDs = preferences.avoidedNetworks.map(\.rawValue)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        chargeStops = try container.decodeIfPresent(String.self, forKey: .chargeStops) ?? ""
        avoid = try container.decodeIfPresent([String].self, forKey: .avoid) ?? []
        preferredNetworkIDs = try container.decodeIfPresent([String].self, forKey: .preferredNetworkIDs) ?? []
        avoidedNetworkIDs = try container.decodeIfPresent([String].self, forKey: .avoidedNetworkIDs) ?? []
    }

    /// Tanınmayan durak stratejisi varsayılana (`optimal`) düşer, tanınmayan kaçınma atlanır (sunucu yeni değer
    /// ekleyebilir). İstasyonlar boştur; depo cihazdakilerle birleştirir.
    var preferences: RoutePreferences {
        RoutePreferences(
            chargeStops: ChargeStopStrategy.allCases.first { RoutePreferencesDTO.code(for: $0) == chargeStops }
                ?? .optimal,
            avoid: Set(
                avoid.compactMap { code in RouteAvoidance.allCases.first { RoutePreferencesDTO.code(for: $0) == code } }
            ),
            preferredNetworks: preferredNetworkIDs.map(ChargingNetwork.ID.init),
            avoidedNetworks: avoidedNetworkIDs.map(ChargingNetwork.ID.init)
        )
    }
}
