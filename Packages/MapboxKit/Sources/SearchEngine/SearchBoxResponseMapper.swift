import Foundation
import OnsarjDomain

/// Search Box yanıtlarını Domain tiplerine çevirir. Yalnızca kullanılan alanlar çözülür; bilinmeyen alanlar
/// yok sayılır.
///
/// - **Öneri:** `name_preferred` yoksa `name`; alt başlık işletmede `full_address`, diğerlerinde
///   `place_formatted`; `poi_category[0]`; `distance` metreden kilometreye. Kimliği veya adı boş öneri ile
///   `category`/`brand` türündeki öneriler atlanır.
/// - **Yer:** ilk özellik; koordinat `properties.coordinates`'tan, yoksa `geometry.coordinates`'tan
///   (`[boylam, enlem]`). Geçersiz koordinat `invalidResponse`, boş liste `notFound`.
enum SearchBoxResponseMapper {
    static func suggestions(from data: Data, response: URLResponse) throws -> [PlaceSuggestion] {
        try check(response)
        let dto = try decode(SuggestResponseDTO.self, from: data)
        return dto.suggestions.compactMap(suggestion)
    }

    static func place(from data: Data, response: URLResponse) throws -> RoutePoint {
        try check(response)
        let dto = try decode(RetrieveResponseDTO.self, from: data)
        guard let feature = dto.features.first else { throw PlaceSearchError.notFound }
        let properties = feature.properties
        let coordinate =
            properties.coordinates.map { GeoCoordinate(latitude: $0.latitude, longitude: $0.longitude) }
            ?? feature.geometry.flatMap(\.coordinate)
        guard let coordinate, coordinate.isValid,
            let name = title(preferred: properties.namePreferred, name: properties.name)
        else { throw PlaceSearchError.invalidResponse }
        let subtitle = self.subtitle(
            featureType: properties.featureType, fullAddress: properties.fullAddress,
            placeFormatted: properties.placeFormatted)
        return RoutePoint(kind: .place(name: name, subtitle: subtitle, coordinate: coordinate))
    }

    // MARK: - Ortak

    /// Atlanan öneri türleri: `/retrieve` ile değil `/category` ile çözülürler.
    static let skippedFeatureTypes: Set<String> = ["category", "brand"]

    private static func suggestion(_ dto: SuggestionDTO) -> PlaceSuggestion? {
        guard let id = dto.mapboxID?.trimmed, !id.isEmpty,
            !skippedFeatureTypes.contains(dto.featureType ?? ""),
            let title = title(preferred: dto.namePreferred, name: dto.name)
        else { return nil }
        return PlaceSuggestion(
            id: PlaceSuggestion.ID(id), title: title,
            subtitle: subtitle(
                featureType: dto.featureType, fullAddress: dto.fullAddress, placeFormatted: dto.placeFormatted),
            category: dto.poiCategory?.first?.trimmed.nonEmpty,
            distanceKm: dto.distance.flatMap { $0 >= 0 ? $0 / 1_000 : nil })
    }

    private static func title(preferred: String?, name: String?) -> String? {
        preferred?.trimmed.nonEmpty ?? name?.trimmed.nonEmpty
    }

    private static func subtitle(featureType: String?, fullAddress: String?, placeFormatted: String?) -> String? {
        let place = placeFormatted?.trimmed.nonEmpty
        return featureType == "poi" ? fullAddress?.trimmed.nonEmpty ?? place : place
    }

    private static func check(_ response: URLResponse) throws {
        guard let status = (response as? HTTPURLResponse)?.statusCode else {
            throw PlaceSearchError.invalidResponse
        }
        switch status {
        case 200..<300: return
        case 401, 403: throw PlaceSearchError.unauthorized
        case 404: throw PlaceSearchError.notFound
        case 429: throw PlaceSearchError.rateLimited
        case 400, 422: throw PlaceSearchError.invalidRequest
        default: throw PlaceSearchError.unavailable
        }
    }

    private static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw PlaceSearchError.invalidResponse
        }
    }
}

// MARK: - DTO

private struct SuggestResponseDTO: Decodable {
    let suggestions: [SuggestionDTO]
}

private struct SuggestionDTO: Decodable {
    let mapboxID: String?
    let name: String?
    let namePreferred: String?
    let fullAddress: String?
    let placeFormatted: String?
    let featureType: String?
    let poiCategory: [String]?
    let distance: Double?

    enum CodingKeys: String, CodingKey {
        case mapboxID = "mapbox_id"
        case name
        case namePreferred = "name_preferred"
        case fullAddress = "full_address"
        case placeFormatted = "place_formatted"
        case featureType = "feature_type"
        case poiCategory = "poi_category"
        case distance
    }
}

private struct RetrieveResponseDTO: Decodable {
    let features: [FeatureDTO]
}

private struct FeatureDTO: Decodable {
    let geometry: GeometryDTO?
    let properties: PropertiesDTO
}

private struct GeometryDTO: Decodable {
    let coordinates: [Double]?

    /// GeoJSON sırası `[boylam, enlem]`.
    var coordinate: GeoCoordinate? {
        guard let coordinates, coordinates.count >= 2 else { return nil }
        return GeoCoordinate(latitude: coordinates[1], longitude: coordinates[0])
    }
}

private struct PropertiesDTO: Decodable {
    let name: String?
    let namePreferred: String?
    let fullAddress: String?
    let placeFormatted: String?
    let featureType: String?
    let coordinates: CoordinatesDTO?

    enum CodingKeys: String, CodingKey {
        case name
        case namePreferred = "name_preferred"
        case fullAddress = "full_address"
        case placeFormatted = "place_formatted"
        case featureType = "feature_type"
        case coordinates
    }
}

private struct CoordinatesDTO: Decodable {
    let latitude: Double
    let longitude: Double
}

extension String {
    fileprivate var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    fileprivate var nonEmpty: String? { isEmpty ? nil : self }
}
