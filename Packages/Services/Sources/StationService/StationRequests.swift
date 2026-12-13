import Foundation
import Networking
import OnsarjDomain
import StationDTO

/// İstasyon ve şarj ağı uç noktaları (`Docs/Backend/onsarj-api.json`, "İstasyonlar").
///
/// Harita, yakındakiler ve ağlar `security: []` (token'sız); detay oturum varsa token'la gider (`is_favorite`,
/// `my_rating` kullanıcıya göre dolar). Varsayılan değerindeki süzgeç (boş küme, `nil`, `false`) parametre üretmez.
/// Kümeler sıralanıp virgülle birleştirilir; aynı sorgu her zaman aynı adresi üretir. Sayılar yerelden bağımsızdır.
enum StationRequests {
    /// Sözleşmedeki sınırlar: yarıçap 100–100 000 m, sonuç 1–100, `ids` en çok 100.
    static let radiusRange = 100...100_000
    static let limitRange = 1...100
    static let maximumIDsPerRequest = 100

    /// `GET /stations/map?bbox=batı,güney,doğu,kuzey&zoom=` → `200 StationMap`.
    static func map(in box: GeoBoundingBox, zoom: Double) -> APIRequest<StationMapDTO> {
        let bbox = [box.southWest.longitude, box.southWest.latitude, box.northEast.longitude, box.northEast.latitude]
            .map { number($0) }
            .joined(separator: ",")
        return APIRequest(
            method: .get, path: "/stations/map",
            query: [
                URLQueryItem(name: "bbox", value: bbox),
                URLQueryItem(name: "zoom", value: number(min(max(zoom, 0), 22), fractionDigits: 2)),
            ],
            requiresAuthorization: false)
    }

    /// `GET /stations/nearby` → `200 { stations }`, her kayıt `distance_m` ile.
    static func nearby(_ query: StationQuery) -> APIRequest<StationSummaryListDTO> {
        APIRequest(method: .get, path: "/stations/nearby", query: nearbyItems(query), requiresAuthorization: false)
    }

    static func nearbyItems(_ query: StationQuery) -> [URLQueryItem] {
        let radius = min(max(Int(query.radiusMeters.rounded()), radiusRange.lowerBound), radiusRange.upperBound)
        let limit = min(max(query.limit, limitRange.lowerBound), limitRange.upperBound)
        var items = [
            URLQueryItem(name: "longitude", value: number(query.origin.longitude)),
            URLQueryItem(name: "latitude", value: number(query.origin.latitude)),
            URLQueryItem(name: "radius_m", value: String(radius)),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "sort", value: query.sort.rawValue),
        ]
        if let power = query.minimumSpeed?.minimumPowerKw {
            items.append(URLQueryItem(name: "min_power_kw", value: String(Int(power))))
        }
        if let units = query.minimumUnits {
            items.append(URLQueryItem(name: "min_evse_count", value: String(units)))
        }
        if !query.networkIDs.isEmpty {
            items.append(URLQueryItem(name: "network_ids", value: joined(query.networkIDs.map(\.rawValue))))
        }
        if query.onlyAvailable {
            items.append(URLQueryItem(name: "available_only", value: "true"))
        }
        if !query.connectorTypes.isEmpty {
            items.append(URLQueryItem(name: "connector_types", value: joined(query.connectorTypes.map(\.rawValue))))
        }
        return items
    }

    /// `GET /stations/{id}` → `200 StationDetail`; yoksa `404`.
    static func detail(_ id: Station.ID) -> APIRequest<StationDetailDTO> {
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove("/")
        let segment = id.rawValue.addingPercentEncoding(withAllowedCharacters: allowed) ?? id.rawValue
        return APIRequest(method: .get, path: "/stations/\(segment)")
    }

    /// `GET /charging-networks?query=` → ada göre sıralı ağlar. Boş sorgu parametre üretmez (tüm ağlar).
    static func networks(matching query: String) -> APIRequest<ChargingNetworkListDTO> {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return APIRequest(
            method: .get, path: "/charging-networks",
            query: trimmed.isEmpty ? [] : [URLQueryItem(name: "query", value: trimmed)],
            requiresAuthorization: false)
    }

    /// `GET /charging-networks?ids=` → istek sırasıyla ağlar; bulunmayanlar atlanır. En çok 100 kimlik.
    static func networks(withIDs ids: [ChargingNetwork.ID]) -> APIRequest<ChargingNetworkListDTO> {
        APIRequest(
            method: .get, path: "/charging-networks",
            query: [URLQueryItem(name: "ids", value: ids.map(\.rawValue).joined(separator: ","))],
            requiresAuthorization: false)
    }

    private static func joined(_ values: [String]) -> String {
        values.sorted().joined(separator: ",")
    }

    /// Yerelden bağımsız ondalık: nokta ayıraçlı, gruplamasız, gereksiz sıfırsız (`36.8969`, `25`).
    static func number(_ value: Double, fractionDigits: Int = 6) -> String {
        value.formatted(
            .number.locale(Locale(identifier: "en_US_POSIX")).grouping(.never)
                .precision(.fractionLength(0...fractionDigits)))
    }
}
