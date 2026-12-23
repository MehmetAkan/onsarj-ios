import Foundation
import OnsarjDomain
import StationDTO

/// Harita ve yakındakiler yanıtlarını Domain modellerine eşler. İstasyon özeti `StationSummaryMapper` kurallarıyla
/// eşlenir; yakındakilerde `evse_count` (≥ 0) da zorunludur, kümede `count` (> 0), konum ve `expansion_zoom` (1–20).
/// Tek bir kayıt eşlenemezse tüm yanıt geçersiz sayılır.
enum StationMapMapper {
    /// Kümenin açılma yakınlaşması: sözleşmede en az istekteki `zoom` + 1, en çok 20.
    static let expansionZoomRange = 1...20

    static func content(from dto: StationMapDTO, acceptsFileLogoURLs: Bool) throws -> StationMapContent {
        if dto.clustered == true {
            return .clusters(try (dto.clusters ?? []).enumerated().map(cluster))
        }
        return .stations(
            try (dto.stations ?? []).enumerated()
                .map { index, summary in
                    try StationSummaryMapper.station(
                        from: summary, at: index, acceptsFileLogoURLs: acceptsFileLogoURLs)
                })
    }

    static func items(from list: StationSummaryListDTO, acceptsFileLogoURLs: Bool) throws -> [StationListItem] {
        try list.stations.enumerated()
            .map { index, summary in
                let station = try StationSummaryMapper.station(
                    from: summary, at: index, acceptsFileLogoURLs: acceptsFileLogoURLs)
                let units = try StationSummaryMapper.units(from: summary, at: index)
                if let distance = summary.distanceM, distance < 0 {
                    throw StationMappingError(index: index, field: "distance_m", reason: .outOfRange)
                }
                return StationListItem(
                    station: station, maxPowerKw: StationSummaryMapper.power(summary.maxPowerKw),
                    unitCount: units.total, distanceMeters: summary.distanceM)
            }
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
        guard let zoom = dto.expansionZoom else {
            throw StationMappingError(index: index, field: "expansion_zoom", reason: .missing)
        }
        guard expansionZoomRange.contains(zoom) else {
            throw StationMappingError(index: index, field: "expansion_zoom", reason: .outOfRange)
        }
        return StationCluster(count: count, coordinate: coordinate, expansionZoom: Double(zoom))
    }
}
