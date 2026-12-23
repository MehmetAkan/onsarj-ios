// Şema: `RoutePreferences` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import OnsarjDomain

/// `PUT /me/route-preferences` gövdesi ve `GET`/`PUT` yanıtının tercih alanları (`StoredRoutePreferencesDTO`):
/// kullanıcının hesabındaki rota tercihleri. `PUT` nesnenin tamamını gönderir; eksik alan varsayılana döner, bu yüzden
/// kalıcı kaçınılan istasyonlar (`avoided_station_ids`) her istekte gönderilir (göndermeyen istek başka cihazın
/// kaydettiği istasyonları silerdi).
///
/// Plan isteğinin (`PlanCreate.preferences`) `preferences` alanı da bu biçimdir. Cihazdaki eski kaydın biçimi ayrıdır
/// (`RoutePreferencesDTO`).
struct UserRoutePreferencesDTO: Codable, Equatable {
    let chargeStops: String
    let avoid: [String]
    let preferredNetworkIDs: [String]
    let avoidedNetworkIDs: [String]
    let avoidedStationIDs: [String]

    enum CodingKeys: String, CodingKey {
        case chargeStops = "charge_stops"
        case avoid
        case preferredNetworkIDs = "preferred_network_ids"
        case avoidedNetworkIDs = "avoided_network_ids"
        case avoidedStationIDs = "avoided_station_ids"
    }

    init(
        chargeStops: String,
        avoid: [String],
        preferredNetworkIDs: [String],
        avoidedNetworkIDs: [String],
        avoidedStationIDs: [String] = []
    ) {
        self.chargeStops = chargeStops
        self.avoid = avoid
        self.preferredNetworkIDs = preferredNetworkIDs
        self.avoidedNetworkIDs = avoidedNetworkIDs
        self.avoidedStationIDs = avoidedStationIDs
    }

    init(_ preferences: RoutePreferences) {
        chargeStops = RoutePreferencesDTO.code(for: preferences.chargeStops)
        // Küme sırasızdır; istek kararlı olsun diye tanım sırasıyla yazılır.
        avoid = RouteAvoidance.allCases.filter(preferences.avoid.contains).map(RoutePreferencesDTO.code(for:))
        preferredNetworkIDs = preferences.preferredNetworks.map(\.rawValue)
        avoidedNetworkIDs = preferences.avoidedNetworks.map(\.rawValue)
        avoidedStationIDs = preferences.avoidedStationIDs.map(\.rawValue)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        chargeStops = try container.decodeIfPresent(String.self, forKey: .chargeStops) ?? ""
        avoid = try container.decodeIfPresent([String].self, forKey: .avoid) ?? []
        preferredNetworkIDs = try container.decodeIfPresent([String].self, forKey: .preferredNetworkIDs) ?? []
        avoidedNetworkIDs = try container.decodeIfPresent([String].self, forKey: .avoidedNetworkIDs) ?? []
        avoidedStationIDs = try container.decodeIfPresent([String].self, forKey: .avoidedStationIDs) ?? []
    }

    /// Tanınmayan durak stratejisi varsayılana (`optimal`) düşer, tanınmayan kaçınma atlanır (sunucu yeni değer
    /// ekleyebilir).
    var preferences: RoutePreferences {
        RoutePreferences(
            chargeStops: ChargeStopStrategy.allCases.first { RoutePreferencesDTO.code(for: $0) == chargeStops }
                ?? .optimal,
            avoid: Set(
                avoid.compactMap { code in RouteAvoidance.allCases.first { RoutePreferencesDTO.code(for: $0) == code } }
            ),
            preferredNetworks: preferredNetworkIDs.map(ChargingNetwork.ID.init),
            avoidedNetworks: avoidedNetworkIDs.map(ChargingNetwork.ID.init),
            avoidedStationIDs: avoidedStationIDs.map(Station.ID.init)
        )
    }
}
