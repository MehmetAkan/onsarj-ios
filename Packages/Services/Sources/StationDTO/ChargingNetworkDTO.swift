/// Şarj ağı listesi yanıtı: `{"networks": [ ... ]}`.
package struct ChargingNetworkListDTO: Decodable {
    package let networks: [ChargingNetworkDTO]

    package init(networks: [ChargingNetworkDTO]) {
        self.networks = networks
    }
}

/// Backend'in şarj ağı kaydı, JSON'daki haliyle. Alanlar isteğe bağlı çözülür; eksik alan
/// eşlemede (`ChargingNetworkMapper`) yakalanır.
package struct ChargingNetworkDTO: Codable {
    package let id: String?
    package let name: String?
    /// Logo adresi (`https`); yoksa `null`.
    package let logoUrl: String?

    package init(id: String?, name: String?, logoUrl: String?) {
        self.id = id
        self.name = name
        self.logoUrl = logoUrl
    }
}
