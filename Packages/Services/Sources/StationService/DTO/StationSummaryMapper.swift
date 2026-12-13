import Foundation
import OnsarjCore
import OnsarjDomain
import StationDTO

/// İstasyon özetini (`StationSummaryDTO`) ve harita yanıtını Domain modellerine eşler.
///
/// Zorunlu: `id`, `name`, geçerli konum ve `evse_count` (≥ 0). Tek bir kayıt eşlenemezse tüm yanıt geçersiz sayılır.
/// Eksik veya bilinmeyen değerler tahminle doldurulmaz: ağ adı yoksa ağ yok sayılır (başlıkta istasyon adı durur),
/// geçersiz logo adresi logo yok demektir, sıfır ya da eksi güç bilinmiyor sayılır, tanınmayan konnektör türü atlanır.
enum StationSummaryMapper {
    /// `StationStatus` → pin rengi: `available` yeşil; `occupied`, `reserved`, `out_of_service` kırmızı; `unknown`,
    /// eksik ve tanınmayan değerler gri. "Kısmen" durumu yoktur.
    static func availability(from status: String?) -> StationAvailability {
        switch status {
        case "available": .available
        case "occupied", "reserved", "out_of_service": .unavailable
        default: .unknown
        }
    }

    static func content(from dto: StationMapDTO, acceptsFileLogoURLs: Bool) throws -> StationMapContent {
        if dto.clustered == true {
            return .clusters(try (dto.clusters ?? []).enumerated().map(cluster))
        }
        return .stations(
            try (dto.stations ?? []).enumerated()
                .map { index, summary in
                    try station(from: summary, at: index, acceptsFileLogoURLs: acceptsFileLogoURLs)
                })
    }

    static func items(from list: StationSummaryListDTO, acceptsFileLogoURLs: Bool) throws -> [StationListItem] {
        try list.stations.enumerated()
            .map { index, summary in
                let error = { (field: String, reason: StationMappingError.Reason) in
                    StationMappingError(index: index, field: field, reason: reason)
                }
                let station = try station(from: summary, at: index, acceptsFileLogoURLs: acceptsFileLogoURLs)
                guard let units = summary.evseCount else { throw error("evse_count", .missing) }
                guard units >= 0 else { throw error("evse_count", .outOfRange) }
                if let distance = summary.distanceM, distance < 0 { throw error("distance_m", .outOfRange) }
                return StationListItem(
                    station: station, maxPowerKw: power(summary.maxPowerKw), unitCount: units,
                    distanceMeters: summary.distanceM)
            }
    }

    static func station(from dto: StationSummaryDTO, at index: Int, acceptsFileLogoURLs: Bool) throws -> Station {
        let error = { (field: String, reason: StationMappingError.Reason) in
            StationMappingError(index: index, field: field, reason: reason)
        }
        guard let id = nonEmpty(dto.id) else { throw error("id", .missing) }
        guard let name = nonEmpty(dto.name) else { throw error("name", .missing) }
        guard let latitude = dto.latitude, let longitude = dto.longitude else { throw error("coordinate", .missing) }
        let coordinate = GeoCoordinate(latitude: latitude, longitude: longitude)
        guard coordinate.isValid else { throw error("coordinate", .outOfRange) }
        return Station(
            id: Station.ID(id),
            name: name,
            network: network(from: dto, acceptsFileLogoURLs: acceptsFileLogoURLs),
            coordinate: coordinate,
            availability: availability(from: dto.status)
        )
    }

    /// Ağ yalnızca kimliği ve adı varsa kurulur.
    private static func network(from dto: StationSummaryDTO, acceptsFileLogoURLs: Bool) -> ChargingNetwork? {
        guard let id = nonEmpty(dto.networkID), let name = nonEmpty(dto.networkName) else { return nil }
        return ChargingNetwork(
            id: ChargingNetwork.ID(id), name: name,
            logoURL: MediaURL.parse(dto.networkLogoURL, acceptsFile: acceptsFileLogoURLs))
    }

    private static func cluster(_ index: Int, _ dto: StationClusterDTO) throws -> StationCluster {
        guard let count = dto.count, count > 0 else {
            throw StationMappingError(index: index, field: "count", reason: .outOfRange)
        }
        guard let latitude = dto.latitude, let longitude = dto.longitude else {
            throw StationMappingError(index: index, field: "coordinate", reason: .missing)
        }
        let coordinate = GeoCoordinate(latitude: latitude, longitude: longitude)
        guard coordinate.isValid else {
            throw StationMappingError(index: index, field: "coordinate", reason: .outOfRange)
        }
        return StationCluster(count: count, coordinate: coordinate)
    }

    /// Pozitif güç; sıfır, eksi ya da eksik değer bilinmiyor (`nil`).
    static func power(_ value: Double?) -> Double? {
        guard let value, value > 0, value.isFinite else { return nil }
        return value
    }

    static func nonEmpty(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}
