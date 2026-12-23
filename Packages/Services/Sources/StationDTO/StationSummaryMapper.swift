import Foundation
import OnsarjCore
import OnsarjDomain

/// İstasyon özetini (`StationSummaryDTO`) Domain modellerine eşleyen ortak kurallar; istasyon ekranları
/// (`StationService`) ve plan durakları (`RoutePlanningService`) aynı kuralı kullanır.
///
/// Zorunlu: `id`, `name` ve geçerli konum. Eksik veya bilinmeyen değerler tahminle doldurulmaz: ağ adı yoksa ağ yok
/// sayılır (başlıkta istasyon adı durur), geçersiz logo adresi logo yok demektir, sıfır ya da eksi güç bilinmiyor
/// sayılır, tanınmayan konnektör türü ve olanak atlanır.
package enum StationSummaryMapper {
    /// `StationStatus` → pin rengi: `available` yeşil; `occupied`, `reserved`, `out_of_service` kırmızı; `unknown`,
    /// eksik ve tanınmayan değerler gri. "Kısmen" durumu yoktur.
    package static func availability(from status: String?) -> StationAvailability {
        switch status {
        case "available": .available
        case "occupied", "reserved", "out_of_service": .unavailable
        default: .unknown
        }
    }

    package static func station(
        from dto: StationSummaryDTO, at index: Int, acceptsFileLogoURLs: Bool
    ) throws -> Station {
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

    /// Ünite sayıları: toplam zorunlu (≥ 0); müsait sayı varsa 0…toplam.
    package static func units(
        from dto: StationSummaryDTO, at index: Int
    ) throws -> (total: Int, available: Int?) {
        guard let total = dto.evseCount else {
            throw StationMappingError(index: index, field: "evse_count", reason: .missing)
        }
        guard total >= 0 else { throw StationMappingError(index: index, field: "evse_count", reason: .outOfRange) }
        if let available = dto.availableEvseCount, !(0...total).contains(available) {
            throw StationMappingError(index: index, field: "available_evse_count", reason: .outOfRange)
        }
        return (total, dto.availableEvseCount)
    }

    /// Tanınmayan olanak atlanır (backend yeni değer ekleyebilir).
    package static func amenities(from values: [String]?) -> [Amenity] {
        (values ?? []).compactMap(Amenity.init(rawValue:))
    }

    /// Ortalama ve sayı ikisi de varsa puan; yoksa `nil`.
    package static func rating(from dto: RatingBriefDTO?) -> RatingSummary? {
        guard let average = dto?.average, let count = dto?.count else { return nil }
        return RatingSummary(average: average, count: count)
    }

    /// Ağ yalnızca kimliği ve adı varsa kurulur.
    private static func network(from dto: StationSummaryDTO, acceptsFileLogoURLs: Bool) -> ChargingNetwork? {
        guard let id = nonEmpty(dto.networkID), let name = nonEmpty(dto.networkName) else { return nil }
        return ChargingNetwork(
            id: ChargingNetwork.ID(id), name: name,
            logoURL: MediaURL.parse(dto.networkLogoURL, acceptsFile: acceptsFileLogoURLs))
    }

    /// Pozitif güç; sıfır, eksi ya da eksik değer bilinmiyor (`nil`).
    package static func power(_ value: Double?) -> Double? {
        guard let value, value > 0, value.isFinite else { return nil }
        return value
    }

    package static func nonEmpty(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}

/// İstasyon eşleme hatası: hangi kaydın hangi alanında ne sorun olduğunu söyler.
package struct StationMappingError: Error, Equatable {
    package enum Reason: Equatable {
        case missing
        case outOfRange
    }

    package let index: Int
    package let field: String
    package let reason: Reason

    package init(index: Int, field: String, reason: Reason) {
        self.index = index
        self.field = field
        self.reason = reason
    }
}
