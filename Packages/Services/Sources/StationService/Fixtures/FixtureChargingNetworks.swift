// Debug fixture'ı (K-23, K-26): `-onsarjBackend fixture` kipinde şarj ağları bu tablodan gelir. Kimlikler sabit
// UUID'lerdir (sözleşmede `uuid`); plan fixture'ı (`RoutePlanningService`) aynı kimlikleri kullanır. Logo adları
// adres değildir; `FixtureStationBackend` onları yerel dosya adresine çevirir. Logosu olmayan ağların pini şimşektir.
#if DEBUG
import StationDTO

enum FixtureChargingNetworks {
    static let all: [ChargingNetworkDTO] = [
        network(1, "ZES", logo: "operator-zes"),
        network(2, "Trugo", logo: "operator-togg"),
        network(3, "Shell Recharge", logo: "operator-shell"),
        network(4, "Eşarj", logo: "operator-esarj"),
        network(5, "Voltrun"),
        network(6, "Sharz.net"),
        network(7, "Astor Şarj"),
        network(8, "Beefull"),
        network(9, "Tesla Supercharger"),
        network(10, "En Yakıt"),
        network(11, "Otojet"),
        network(12, "Aksa Şarj"),
        network(13, "TotalEnergies"),
        network(14, "CHARGING TOGETHER SL"),
        network(15, "WCCC Edgbaston"),
        network(16, "EDEKA"),
    ]

    /// Sıra numarasından sabit kimlik: `4e0c7a10-0000-4000-8000-0000000000NN`.
    static func id(_ number: Int) -> String {
        "4e0c7a10-0000-4000-8000-" + String(format: "%012d", number)
    }

    private static func network(_ number: Int, _ name: String, logo: String? = nil) -> ChargingNetworkDTO {
        ChargingNetworkDTO(id: id(number), name: name, logoURL: logo)
    }
}
#endif
