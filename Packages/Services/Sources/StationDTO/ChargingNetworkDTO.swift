// Şema: `ChargingNetwork` (`Docs/Backend/onsarj-api.json`, K-10 ek notu).

/// `GET /charging-networks` yanıtı: `{"networks": [ ... ]}`.
package struct ChargingNetworkListDTO: Codable {
    package let networks: [ChargingNetworkDTO]

    package init(networks: [ChargingNetworkDTO]) {
        self.networks = networks
    }
}

/// `ChargingNetwork`: şarj ağı. Alanlar isteğe bağlı çözülür; eksik alan eşlemede (`ChargingNetworkMapper`)
/// yakalanır.
package struct ChargingNetworkDTO: Codable {
    package let id: String?
    package let name: String?
    /// Logo adresi (`https`); yoksa `null`.
    package let logoURL: String?

    enum CodingKeys: String, CodingKey {
        case id, name
        case logoURL = "logo_url"
    }

    package init(id: String?, name: String?, logoURL: String?) {
        self.id = id
        self.name = name
        self.logoURL = logoURL
    }
}
