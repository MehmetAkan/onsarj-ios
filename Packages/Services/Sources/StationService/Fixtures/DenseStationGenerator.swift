// Debug fixture'ı (K-23): kümeleme ve performans sınaması için. Yalnızca Debug derlemesinde var.
#if DEBUG
import Foundation
import StationDTO

/// `dense` senaryosunun kayıtlarını üretir: Antalya çevresinde 1000, doğusunda (Manavgat–Alanya iç kesimi) 1400 kayıt.
/// Üretim sabit tohumludur; her çağrı aynı listeyi verir. Adlar, konumlar ve üniteler örnektir. İlk 1000 kaydın konumu
/// önceki fixture'la aynıdır (UI testleri bu istasyonlara dayanır).
enum DenseStationGenerator {
    static let cityCount = 1000
    static let regionCount = 1400
    /// Antalya ve çevresi (Konyaaltı'ndan Aksu'ya, sahilden Döşemealtı'na).
    private static let cityLatitudes = 36.80...37.10
    private static let cityLongitudes = 30.45...30.95
    /// Antalya'nın doğusu; şehirle birlikte görünürken eşleşme backend'in kümeleme eşiğini aşar.
    private static let regionLatitudes = 36.50...37.40
    private static let regionLongitudes = 31.10...32.60
    private static let seed: UInt64 = 0x6F6E_7361_726A

    /// Ağ tablosundaki sıra numaraları (`FixtureChargingNetworks`): Trugo, ZES, Eşarj, Shell Recharge.
    private static let networks = [2, 1, 4, 3]

    /// Üretilen istasyonun hali. Sıra önceki fixture'la aynıdır; tohum dizisi değişmez.
    private enum Kind: CaseIterable {
        /// Bütün üniteler boş.
        case available
        /// İlk ünite boş, diğerleri dolu.
        case mixed
        /// Bütün üniteler dolu ya da arızalı.
        case unavailable
        /// Canlı veri yok.
        case unknown
    }

    private static let fastPowers: [Double] = [60, 120, 180, 300]
    private static let fastTypes = ["ccs2", "chademo", "nacs"]

    static func records() -> [StationDetailDTO] {
        var random = SplitMix64(seed: seed)
        return (1...(cityCount + regionCount))
            .map { number in
                let network = FixtureChargingNetworks.all[networks[random.next(below: networks.count)] - 1]
                let kind = Kind.allCases[random.next(below: Kind.allCases.count)]
                let isCity = number <= cityCount
                let latitude = random.unit(in: isCity ? cityLatitudes : regionLatitudes)
                let longitude = random.unit(in: isCity ? cityLongitudes : regionLongitudes)
                let suffix = String(format: "%04d", number)
                var summary = StationSummaryDTO()
                summary.id = "st_dense_\(suffix)"
                summary.name = "\(network.name ?? "") \(suffix)"
                summary.networkID = network.id
                summary.latitude = latitude
                summary.longitude = longitude
                var record = StationDetailDTO(summary: summary)
                var detailRandom = SplitMix64(seeding: summary.id ?? "")
                record.address = "Örnek Sokak No: \(1 + detailRandom.next(below: 150))"
                record.city = "Antalya"
                record.accessType = detailRandom.next(below: 6) == 0 ? "restricted" : "public"
                record.evses = evses(kind, &detailRandom)
                record.lastVerifiedAt = "2026-12-10T07:30:00Z"
                return record
            }
    }

    private static func evses(_ kind: Kind, _ random: inout SplitMix64) -> [EvseDTO] {
        let fastType = fastTypes[random.next(below: fastTypes.count)]
        let fastPower = fastPowers[random.next(below: fastPowers.count)]
        let count = (kind == .mixed ? 2 : 1) + random.next(below: 4)
        return (0..<count)
            .map { index in
                let status: String =
                    switch kind {
                    case .available: "available"
                    case .mixed: index == 0 ? "available" : "occupied"
                    case .unavailable: random.next(below: 3) == 0 ? "out_of_service" : "occupied"
                    case .unknown: "unknown"
                    }
                return EvseDTO(
                    status: status,
                    connectors: [ConnectorDTO(connectorType: fastType, currentType: "dc", maxPowerKw: fastPower)])
            }
    }
}
#endif
