#if DEBUG
import Foundation
import Networking
import OnsarjCore
import OnsarjDomain
import StationDTO

/// İstasyon ve şarj ağı uç noktalarının Debug fixture'ı (K-23, K-26): bir backend gibi davranır. Yanıtlar sözleşmedeki
/// şemalardır (`StationMap`, `StationSummary`, `StationDetail`, `ChargingNetwork`, `Error`); sorgu parametreleri
/// sözleşmedeki kurallarla doğrulanır. Yalnızca `-onsarjBackend fixture` kipinde (UI testleri) `FixtureTransport`
/// üzerinden kullanılır; gerçek depo ve eşleme kodu böylece testlerde de çalışır.
///
/// - Özetin türetilen alanları kayıttan hesaplanır: ağ adı ve logosu ağ tablosundan, en yüksek güç, konnektör
///   türleri, ünite sayısı ve durum ünitelerden. Durum: bir ünite boşsa `available`, değilse bilinen ilk durum, hiçbiri
///   bilinmiyorsa `unknown`.
/// - Harita: kutudaki eşleşme `clusterThreshold`'u aşarsa yakınlaşmaya göre ızgara kümeleri döner.
/// - Logolar ağ tablosundaki addan `resourceLookup` ile yerel dosya adresine (`file://`) çevrilir.
public final class FixtureStationBackend: Sendable {
    /// Sözleşmedeki kümeleme eşiği ("1500'ü geçiyorsa `clustered` true").
    static let clusterThreshold = 1500

    let records: [StationDetailDTO]
    let networks: [ChargingNetworkDTO]
    /// Favoriler ve kullanıcının oyları (`+User`).
    let userState = FixtureStationUserState()

    /// - Parameters:
    ///   - scenario: Yoğunluk (`-onsarjStationScenario`).
    ///   - resourceLookup: Logo adını yerel dosya adresine çevirir; çözemezse `nil` (pin şimşek gösterir).
    public init(scenario: FixtureStationScenario, resourceLookup: @escaping (String) -> URL?) {
        networks = FixtureChargingNetworks.all.map { network in
            ChargingNetworkDTO(
                id: network.id, name: network.name,
                logoURL: network.logoURL.flatMap(resourceLookup)?.absoluteString)
        }
        let byID = Dictionary(networks.map { ($0.id ?? "", $0) }) { first, _ in first }
        records = FixtureStationRecords.records(for: scenario).map { Self.completed($0, networks: byID) }
    }

    public var routes: [FixtureTransport.Route] {
        [
            .init(.get, "/stations/map") { self.map($0) },
            .init(.get, "/stations/nearby") { self.nearby($0) },
            .init(.get, "/stations/{id}") { await self.detail($0) },
            .init(.get, "/charging-networks") { self.chargingNetworks($0) },
        ] + userRoutes
    }

    // MARK: - Detay

    private func detail(_ request: URLRequest) async -> FixtureTransport.Response {
        let id = FixtureTransport.pathSegments(of: request).last
        guard let record = records.first(where: { $0.summary.id == id }) else { return .error(404, code: "not_found") }
        return Self.encoded(await personalized(record))
    }

    // MARK: - Ağlar

    /// `ids` verilirse istek sırasıyla (bulunmayanlar atlanır), yoksa `query` ile ada göre aranır.
    private func chargingNetworks(_ request: URLRequest) -> FixtureTransport.Response {
        let query = Self.query(of: request)
        if let ids = query["ids"] {
            let list = ids.split(separator: ",").map(String.init)
            guard list.count <= StationRequests.maximumIDsPerRequest else {
                return .error(422, code: "validation_failed")
            }
            let found = list.compactMap { id in networks.first { $0.id == id } }
            return Self.encoded(ChargingNetworkListDTO(networks: found))
        }
        let text = query["query"] ?? ""
        let turkish = Locale(identifier: "tr_TR")
        let matches =
            networks
            .filter { SearchText.matches($0.name ?? "", query: text) }
            .sorted {
                ($0.name ?? "").compare($1.name ?? "", options: .caseInsensitive, locale: turkish) == .orderedAscending
            }
        return Self.encoded(ChargingNetworkListDTO(networks: matches))
    }

    // MARK: - Yardımcılar

    /// Kaydın özetini ve kimliklerini backend gibi tamamlar.
    private static func completed(
        _ record: StationDetailDTO, networks: [String: ChargingNetworkDTO]
    ) -> StationDetailDTO {
        var record = record
        let stationID = record.summary.id ?? ""
        let network = record.summary.networkID.flatMap { networks[$0] }
        record.summary.networkName = network?.name
        record.summary.networkLogoURL = network?.logoURL
        let evses = (record.evses ?? []).enumerated()
            .map { index, evse in
                var evse = evse
                evse.id = uuid("\(stationID)/evse/\(index)")
                evse.connectors = evse.connectors?.enumerated()
                    .map { connectorIndex, connector in
                        var connector = connector
                        connector.id = uuid("\(stationID)/evse/\(index)/\(connectorIndex)")
                        return connector
                    }
                return evse
            }
        let connectors = evses.flatMap { $0.connectors ?? [] }
        record.evses = evses
        record.summary.maxPowerKw = connectors.compactMap(\.maxPowerKw).max()
        record.summary.connectorTypes = Array(Set(connectors.compactMap(\.connectorType))).sorted()
        record.summary.evseCount = evses.count
        record.summary.status = status(of: evses)
        record.countryCode = "TR"
        record.timeZone = "Europe/Istanbul"
        record.isFavorite = false
        record.source = "fixture"
        record.updatedAt = "2026-12-12T06:00:00Z"
        return record
    }

    private static func status(of evses: [EvseDTO]) -> String {
        let statuses = evses.compactMap(\.status)
        if statuses.contains("available") { return "available" }
        return statuses.first { $0 != "unknown" } ?? "unknown"
    }

    /// Metinden sabit, UUID biçiminde kimlik.
    private static func uuid(_ text: String) -> String {
        var random = SplitMix64(seeding: text)
        let hex = (0..<2).map { _ in String(format: "%016llx", random.next()) }.joined()
        let characters = Array(hex)
        return [0..<8, 8..<12, 12..<16, 16..<20, 20..<32].map { String(characters[$0]) }.joined(separator: "-")
    }

    static func query(of request: URLRequest) -> [String: String] {
        guard let url = request.url, let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        else { return [:] }
        return Dictionary(items.compactMap { item in item.value.map { (item.name, $0) } }) { _, last in last }
    }

    static func encoded(_ value: some Encodable) -> FixtureTransport.Response {
        // Fixture DTO'ları her zaman kodlanabilir; kodlanamıyorsa fixture'ın kendisi bozuktur.
        // swiftlint:disable:next force_try
        FixtureTransport.Response(status: 200, body: try! JSONEncoder().encode(value))
    }
}
#endif
