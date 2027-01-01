import Foundation
import OnsarjDomain

/// `PlaceDTO` → Domain. Kimliği veya adı boş öneri atlanır; alt başlık adrestir (boşsa yok), uzaklık metreden
/// kilometreye. Çözülen yerde koordinat yoksa ya da geçersizse yer bulunamamış sayılır.
enum PlaceMapper {
    static func suggestions(_ list: PlaceListDTO) -> [PlaceSuggestion] {
        list.places.compactMap { dto in
            guard let id = text(dto.id), let name = text(dto.name) else { return nil }
            return PlaceSuggestion(
                id: PlaceSuggestion.ID(id), title: name, subtitle: text(dto.address), category: text(dto.category),
                distanceKm: dto.distanceMeters.flatMap { $0 >= 0 ? $0 / 1_000 : nil })
        }
    }

    /// Kategori araması: kimliği, adı veya geçerli koordinatı olmayan yer atlanır; yakından uzağa sıralanır
    /// (uzaklığı bilinmeyen sona).
    static func nearby(_ list: PlaceListDTO) -> [NearbyPlace] {
        list.places
            .compactMap { dto -> NearbyPlace? in
                guard let id = text(dto.id), let name = text(dto.name), let latitude = dto.latitude,
                    let longitude = dto.longitude, (-90...90).contains(latitude), (-180...180).contains(longitude)
                else { return nil }
                return NearbyPlace(
                    id: id, name: name, address: text(dto.address),
                    coordinate: GeoCoordinate(latitude: latitude, longitude: longitude),
                    distanceKm: dto.distanceMeters.flatMap { $0 >= 0 ? $0 / 1_000 : nil })
            }
            .sorted { ($0.distanceKm ?? .infinity) < ($1.distanceKm ?? .infinity) }
    }

    /// Rotadaki yerler: kimliği, adı, geçerli koordinatı veya rota mesafesi olmayan yer atlanır; rota boyunca yakından
    /// uzağa. Aramanın planı yoksa yanıt çözülemez sayılır.
    static func placesAhead(_ dto: PlacesAheadDTO) throws(PlaceSearchError) -> PlacesAhead {
        guard let planID = text(dto.routeBasis?.planID) else { throw .invalidResponse }
        let places = dto.places
            .compactMap { item -> PlaceAhead? in
                guard let id = text(item.id), let name = text(item.name), let latitude = item.latitude,
                    let longitude = item.longitude, (-90...90).contains(latitude), (-180...180).contains(longitude),
                    let along = item.distanceAlongRouteMeters, along >= 0, let offset = item.routeOffsetMeters,
                    offset >= 0
                else { return nil }
                let place = NearbyPlace(
                    id: id, name: name, address: text(item.address),
                    coordinate: GeoCoordinate(latitude: latitude, longitude: longitude), distanceKm: nil)
                return PlaceAhead(place: place, distanceAlongRouteMeters: along, routeOffsetMeters: offset)
            }
            .sorted { $0.distanceAlongRouteMeters < $1.distanceAlongRouteMeters }
        return PlacesAhead(places: places, planID: RoutePlan.ID(planID))
    }

    static func routePoint(_ dto: PlaceDTO) throws(PlaceSearchError) -> RoutePoint {
        guard let name = text(dto.name) else { throw .invalidResponse }
        guard let latitude = dto.latitude, let longitude = dto.longitude,
            (-90...90).contains(latitude), (-180...180).contains(longitude)
        else { throw .notFound }
        return RoutePoint(
            kind: .place(
                name: name, subtitle: text(dto.address),
                coordinate: GeoCoordinate(latitude: latitude, longitude: longitude)))
    }

    /// Ters geocoding (`/places/reverse`): ad ve adres yanıttan, koordinat istenen noktadan (kullanıcının iğnesi
    /// adresin noktasından daha doğrudur). Adsız yanıt adres bulunamamış sayılır.
    static func address(_ dto: PlaceDTO, at coordinate: GeoCoordinate) throws(PlaceSearchError) -> RoutePoint {
        guard let name = text(dto.name) else { throw .notFound }
        return RoutePoint(kind: .place(name: name, subtitle: text(dto.address), coordinate: coordinate))
    }

    /// Baştaki ve sondaki boşluklar atılmış metin; boşsa `nil`.
    private static func text(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}
