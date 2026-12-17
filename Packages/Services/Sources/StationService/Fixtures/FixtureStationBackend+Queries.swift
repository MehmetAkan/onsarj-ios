#if DEBUG
import Foundation
import Networking
import OnsarjDomain
import StationDTO

/// Harita ve yakındakiler: sözleşmedeki parametreler, süzme, sıralama ve kümeleme.
extension FixtureStationBackend {
    // MARK: - Harita

    /// `bbox` ve `zoom` zorunlu; geçersizse `422`. Eşleşme eşiği aşarsa ızgara kümeleri.
    func map(_ request: URLRequest) -> FixtureTransport.Response {
        let query = Self.query(of: request)
        let box = query["bbox"]?.split(separator: ",").compactMap { Double($0) } ?? []
        guard box.count == 4, box[0] <= box[2], box[1] <= box[3],
            let zoom = query["zoom"].flatMap(Double.init), (0...22).contains(zoom)
        else { return .error(422, code: "validation_failed") }
        let matches = records.map(\.summary)
            .filter { summary in
                guard let longitude = summary.longitude, let latitude = summary.latitude else { return false }
                return (box[0]...box[2]).contains(longitude) && (box[1]...box[3]).contains(latitude)
            }
        guard matches.count > Self.clusterThreshold else {
            return Self.encoded(StationMapDTO(stations: matches, clusters: [], clustered: false, total: matches.count))
        }
        return Self.encoded(
            StationMapDTO(stations: [], clusters: clusters(matches, zoom: zoom), clustered: true, total: matches.count))
    }

    /// Izgara kümeleri: hücre ~80 pt (512 pt'lik döşemede), konum hücredeki istasyonların ortalaması.
    private func clusters(_ summaries: [StationSummaryDTO], zoom: Double) -> [StationClusterDTO] {
        let cell = 80 * 360 / (512 * pow(2, zoom))
        var cells: [[Int]: [StationSummaryDTO]] = [:]
        for summary in summaries {
            guard let longitude = summary.longitude, let latitude = summary.latitude else { continue }
            cells[[Int((longitude / cell).rounded(.down)), Int((latitude / cell).rounded(.down))], default: []]
                .append(summary)
        }
        return cells.keys.sorted { $0.lexicographicallyPrecedes($1) }
            .compactMap { key in
                guard let members = cells[key], !members.isEmpty else { return nil }
                let count = Double(members.count)
                return StationClusterDTO(
                    count: members.count,
                    longitude: members.compactMap(\.longitude).reduce(0, +) / count,
                    latitude: members.compactMap(\.latitude).reduce(0, +) / count,
                    expansionZoom: expansionZoom(of: members, requestedZoom: zoom))
            }
    }

    /// Backend gibi: üyelerin kutusunun ~390 pt genişliğe (512 pt'lik döşemede) sığdığı yakınlaşma; en az istekteki
    /// yakınlaşmanın bir üstü, en çok 20.
    private func expansionZoom(of members: [StationSummaryDTO], requestedZoom: Double) -> Int {
        let longitudes = members.compactMap(\.longitude)
        let latitudes = members.compactMap(\.latitude)
        let span = max(
            (longitudes.max() ?? 0) - (longitudes.min() ?? 0), (latitudes.max() ?? 0) - (latitudes.min() ?? 0))
        let lowest = Int(requestedZoom.rounded(.down)) + 1
        guard span > 0 else { return 20 }
        let fitting = Int(log2(390 * 360 / (512 * span)).rounded(.down))
        return min(max(fitting, lowest), 20)
    }

    // MARK: - Yakındakiler

    /// Sözleşmedeki varsayılanlar: yarıçap 5000 m, sonuç 30, sıra `distance`.
    func nearby(_ request: URLRequest) -> FixtureTransport.Response {
        let query = Self.query(of: request)
        guard let longitude = query["longitude"].flatMap(Double.init),
            let latitude = query["latitude"].flatMap(Double.init),
            let radius = Self.integer(query["radius_m"], default: 5000, in: StationRequests.radiusRange),
            let limit = Self.integer(query["limit"], default: 30, in: StationRequests.limitRange),
            let minimumUnits = Self.integer(query["min_evse_count"], default: 0, in: 0...100),
            let minimumPower = Self.integer(query["min_power_kw"], default: 0, in: 0...1000),
            let sort = StationSort(rawValue: query["sort"] ?? StationSort.distance.rawValue)
        else { return .error(422, code: "validation_failed") }
        let origin = GeoCoordinate(latitude: latitude, longitude: longitude)
        let networks = Self.set(query["network_ids"])
        let connectors = Self.set(query["connector_types"])
        let availableOnly = query["available_only"] == "true"
        let matches = records.compactMap { record -> StationSummaryDTO? in
            var summary = record.summary
            guard let stationLatitude = summary.latitude, let stationLongitude = summary.longitude else { return nil }
            let station = GeoCoordinate(latitude: stationLatitude, longitude: stationLongitude)
            let distance = (GeoDistance.kilometers(from: origin, to: station) * 1000).rounded()
            guard distance <= Double(radius), (summary.evseCount ?? 0) >= minimumUnits,
                (summary.maxPowerKw ?? 0) >= Double(minimumPower),
                networks.isEmpty || networks.contains(summary.networkID ?? ""),
                connectors.isEmpty || !connectors.isDisjoint(with: summary.connectorTypes ?? []),
                !availableOnly || record.evses?.contains(where: { $0.status == "available" }) == true
            else { return nil }
            summary.distanceM = distance
            return summary
        }
        let sorted = matches.sorted { Self.precedes($0, $1, by: sort) }
        return Self.encoded(StationSummaryListDTO(stations: Array(sorted.prefix(limit))))
    }

    /// Sözleşmedeki sıra: `power` en güçlüden, `availability` boş ünitesi olanlar önce; eşitlikte yakınlık, sonra
    /// kimlik (sonuç her çağrıda aynı).
    private static func precedes(_ lhs: StationSummaryDTO, _ rhs: StationSummaryDTO, by sort: StationSort) -> Bool {
        switch sort {
        case .distance:
            break
        case .power:
            let lhsPower = lhs.maxPowerKw ?? 0
            let rhsPower = rhs.maxPowerKw ?? 0
            if lhsPower != rhsPower { return lhsPower > rhsPower }
        case .availability:
            let lhsFree = lhs.status == "available"
            let rhsFree = rhs.status == "available"
            if lhsFree != rhsFree { return lhsFree }
        }
        let lhsDistance = lhs.distanceM ?? .infinity
        let rhsDistance = rhs.distanceM ?? .infinity
        if lhsDistance != rhsDistance { return lhsDistance < rhsDistance }
        return (lhs.id ?? "") < (rhs.id ?? "")
    }

    /// Yoksa varsayılan; varsa tamsayı ve aralıkta olmalı, değilse `nil` (`422`).
    private static func integer(_ text: String?, default value: Int, in range: ClosedRange<Int>) -> Int? {
        guard let text else { return value }
        guard let number = Int(text), range.contains(number) else { return nil }
        return number
    }

    private static func set(_ text: String?) -> Set<String> {
        Set(text?.split(separator: ",").map(String.init) ?? [])
    }
}
#endif
