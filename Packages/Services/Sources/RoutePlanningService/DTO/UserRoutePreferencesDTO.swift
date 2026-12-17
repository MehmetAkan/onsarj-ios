// Şema: `RoutePreferences` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).
import OnsarjDomain

/// `GET`/`PUT /me/route-preferences` gövdesi: kullanıcının hesabındaki rota tercihleri. `PUT` nesnenin tamamını
/// gönderir; eksik alan varsayılana döner.
///
/// Plan isteğinin (`PlanCreate.preferences`) `preferences` alanı da bu biçimdir. Kalıcı kaçınılan istasyonlar
/// (`avoided_station_ids`) yalnızca plan isteğinde gönderilir; hesaptaki kayıt cihazda kalır
/// (`UserDefaultsRoutePreferencesStore`), cihazdaki kaydın biçimi ayrıdır (`RoutePreferencesDTO`).
struct UserRoutePreferencesDTO: Codable, Equatable {
    let chargeStops: String
    let avoid: [String]
    let preferredNetworkIDs: [String]
    let avoidedNetworkIDs: [String]
    /// Kalıcı kaçınılan istasyonlar; `nil` ise alan gönderilmez.
    let avoidedStationIDs: [String]?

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
        avoidedStationIDs: [String]? = nil
    ) {
        self.chargeStops = chargeStops
        self.avoid = avoid
        self.preferredNetworkIDs = preferredNetworkIDs
        self.avoidedNetworkIDs = avoidedNetworkIDs
        self.avoidedStationIDs = avoidedStationIDs
    }

    /// - Parameter includingStations: Kalıcı kaçınılan istasyonlar gönderilsin mi (yalnızca plan isteğinde).
    init(_ preferences: RoutePreferences, includingStations: Bool = false) {
        chargeStops = RoutePreferencesDTO.code(for: preferences.chargeStops)
        // Küme sırasızdır; istek kararlı olsun diye tanım sırasıyla yazılır.
        avoid = RouteAvoidance.allCases.filter(preferences.avoid.contains).map(RoutePreferencesDTO.code(for:))
        preferredNetworkIDs = preferences.preferredNetworks.map(\.rawValue)
        avoidedNetworkIDs = preferences.avoidedNetworks.map(\.rawValue)
        avoidedStationIDs = includingStations ? preferences.avoidedStationIDs.map(\.rawValue) : nil
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        chargeStops = try container.decodeIfPresent(String.self, forKey: .chargeStops) ?? ""
        avoid = try container.decodeIfPresent([String].self, forKey: .avoid) ?? []
        preferredNetworkIDs = try container.decodeIfPresent([String].self, forKey: .preferredNetworkIDs) ?? []
        avoidedNetworkIDs = try container.decodeIfPresent([String].self, forKey: .avoidedNetworkIDs) ?? []
        avoidedStationIDs = try container.decodeIfPresent([String].self, forKey: .avoidedStationIDs)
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
