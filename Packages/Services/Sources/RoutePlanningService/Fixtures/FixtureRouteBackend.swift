// Geçici veri (K-23, K-26): backend hazır olana kadar ön rota bu dosyadan gelir; backend bağlanınca dosya
// silinir.
//
// Değerler ÖRNEKTİR: hazır geometriler gerçek yolların kaba taslağıdır, diğer noktalar arasındaki çizgi yol ağını
// bilmeyen yumuşak bir eğridir. Mesafe çizginin uzunluğu, süre sabit bir ortalama hızdır; ikisi de tahmin bile
// sayılmaz, yalnızca ekranın tasarımı ve demo içindir.
#if DEBUG
import Foundation
import OnsarjDomain

/// `POST /routes/estimate` uç noktasının bellekteki karşılığı: istek gövdesini bir backend gibi çözer, doğrular
/// ve yanıt gövdesini üretir.
///
/// - **Hazır rotalar** (`knownRoutesJSON`): istenen noktalar bir hazır rotanın duraklarıyla (sırasıyla veya ters
///   sırayla) `matchRadiusKm` içinde örtüşürse o geometri döner; çizgi istenen uçlarda başlar ve biter.
/// - **Diğerleri:** ardışık noktalar arasında ara noktalı, hafif kavisli bir çizgi üretilir.
/// - **Alternatifler:** her istekte iki tane (`alternativeShapes`), aynı noktalardan geçen ve aynı yana farklı
///   ölçüde (üretilen çizgiden fazla) bükülen kavisler; birbirinden ve birincilden belirgin ayrılırlar. Ortalama
///   hızları farklıdır, böylece biri daha kısa, biri daha uzun sürebilir. Deterministiktir.
enum FixtureRouteBackend {
    /// Alternatif çizginin kavis oranı (işaret yanı seçer) ve ortalama hızı (km/sa).
    static let alternativeShapes: [(bulge: Double, speedKmh: Double)] = [(0.15, 95), (0.55, 75)]

    /// Hazır rotanın bir durağıyla istenen noktanın örtüşmesi için en büyük uzaklık (km).
    static let matchRadiusKm: Double = 25
    /// Sürenin hesaplandığı ortalama hız (km/sa).
    static let averageSpeedKmh: Double = 80
    /// Üretilen çizgide iki nokta arasındaki ara nokta sayısı.
    static let pointsPerSegment = 32
    /// Üretilen çizginin kavisi: kontrol noktasının, parçanın uzunluğuna oranla yana kayması.
    static let bulgeRatio: Double = 0.08
    /// Çizginin ucuna istenen noktanın eklenmesini gerektiren en küçük uzaklık (km).
    private static let endpointToleranceKm: Double = 0.5

    /// İstek gövdesini işler ve yanıt gövdesini döner.
    static func respond(to body: Data) throws -> Data {
        let request: RouteEstimateRequestDTO
        do {
            request = try JSONDecoder().decode(RouteEstimateRequestDTO.self, from: body)
        } catch {
            throw RouteEstimateError.invalidRequest
        }
        let coordinates = try validated(request)
        let geometry = try knownGeometry(for: coordinates) ?? smoothLine(through: coordinates)
        var response = route(geometry, speedKmh: averageSpeedKmh)
        response.alternatives = alternativeShapes.map { shape in
            route(smoothLine(through: coordinates, bulge: shape.bulge), speedKmh: shape.speedKmh)
        }
        return try JSONEncoder().encode(response)
    }

    /// Çizginin yanıt biçimi: mesafe çizginin uzunluğu, süre verilen ortalama hızla.
    private static func route(_ geometry: [GeoCoordinate], speedKmh: Double) -> RouteEstimateDTO {
        let distanceKm = length(of: geometry)
        return RouteEstimateDTO(
            geometry: LineStringDTO(
                type: LineStringDTO.type, coordinates: geometry.map { [$0.longitude, $0.latitude] }),
            distanceKm: distanceKm,
            durationMinutes: distanceKm / speedKmh * 60
        )
    }

    /// En az iki nokta, hepsi dolu ve aralıkta.
    private static func validated(_ request: RouteEstimateRequestDTO) throws -> [GeoCoordinate] {
        let coordinates = request.coordinates.compactMap { dto -> GeoCoordinate? in
            guard let latitude = dto.latitude, let longitude = dto.longitude else { return nil }
            let coordinate = GeoCoordinate(latitude: latitude, longitude: longitude)
            return coordinate.isValid ? coordinate : nil
        }
        guard coordinates.count == request.coordinates.count, coordinates.count >= 2 else {
            throw RouteEstimateError.invalidRequest
        }
        return coordinates
    }

    // MARK: - Hazır rotalar

    private struct KnownRoutes: Decodable {
        struct Route: Decodable {
            let id: String
            let stops: [RouteCoordinateDTO]
            let geometry: LineStringDTO
        }

        let routes: [Route]
    }

    /// İstenen noktalarla örtüşen hazır rotanın geometrisi; yoksa `nil`.
    static func knownGeometry(for coordinates: [GeoCoordinate]) throws -> [GeoCoordinate]? {
        try knownRoute(for: coordinates)?.geometry
    }

    /// İstenen noktalarla örtüşen hazır rota: kimliği ve uçları istenen noktalara bağlanmış çizgisi. Ters sırayla
    /// örtüşürse çizgi de ters çevrilir. Yoksa `nil`.
    static func knownRoute(for coordinates: [GeoCoordinate]) throws -> (id: String, geometry: [GeoCoordinate])? {
        for route in try knownRoutes() {
            if matches(coordinates, route.stops) {
                return (route.id, attaching(coordinates, to: route.line))
            }
            if matches(coordinates, route.stops.reversed()) {
                return (route.id, attaching(coordinates, to: route.line.reversed()))
            }
        }
        return nil
    }

    /// Kimliği verilen hazır rotanın çizgisi, `from` noktasından başlayacak yönde ve uçları istenen noktalara
    /// bağlanmış. Rota yoksa `nil`.
    static func knownRoute(id: String, from start: GeoCoordinate, to end: GeoCoordinate) throws -> [GeoCoordinate]? {
        guard let route = try knownRoutes().first(where: { $0.id == id }), let first = route.line.first,
            let last = route.line.last
        else { return nil }
        let forward = GeoDistance.kilometers(from: start, to: first) <= GeoDistance.kilometers(from: start, to: last)
        return attaching([start, end], to: forward ? route.line : route.line.reversed())
    }

    /// Hazır rota: kimlik, istenen noktalar ve çizgi.
    private struct ResolvedRoute {
        let id: String
        let stops: [GeoCoordinate]
        let line: [GeoCoordinate]
    }

    private static func knownRoutes() throws -> [ResolvedRoute] {
        let known = try JSONDecoder().decode(KnownRoutes.self, from: Data(knownRoutesJSON.utf8))
        return try known.routes.map { route in
            let stops = route.stops.compactMap { dto in
                dto.latitude.flatMap { latitude in
                    dto.longitude.map { GeoCoordinate(latitude: latitude, longitude: $0) }
                }
            }
            let line =
                try RouteEstimateMapper.estimate(
                    from: RouteEstimateDTO(geometry: route.geometry, distanceKm: 0, durationMinutes: 0)
                )
                .geometry
            return ResolvedRoute(id: route.id, stops: stops, line: line)
        }
    }

    private static func matches(_ coordinates: [GeoCoordinate], _ stops: [GeoCoordinate]) -> Bool {
        coordinates.count == stops.count
            && zip(coordinates, stops).allSatisfy { GeoDistance.kilometers(from: $0, to: $1) <= matchRadiusKm }
    }

    /// Çizgi istenen uçlarda başlar ve biter: uca yakın köşe istenen noktaya taşınır, uzaksa istenen nokta
    /// çizgiye eklenir.
    private static func attaching(_ coordinates: [GeoCoordinate], to line: [GeoCoordinate]) -> [GeoCoordinate] {
        guard let start = coordinates.first, let end = coordinates.last, let first = line.first, let last = line.last
        else { return line }
        var line = line
        if GeoDistance.kilometers(from: start, to: first) > endpointToleranceKm {
            line.insert(start, at: 0)
        } else {
            line[0] = start
        }
        if GeoDistance.kilometers(from: end, to: last) > endpointToleranceKm {
            line.append(end)
        } else {
            line[line.count - 1] = end
        }
        return line
    }

    // MARK: - Üretilen çizgi

    /// Ardışık noktalar arasında ikinci dereceden Bézier eğrileri. Kavis parçadan parçaya yön değiştirir; çizgi
    /// her istenen noktadan geçer. `bulge` kavis oranıdır, eksi değer ilk parçayı karşı yana büker.
    static func smoothLine(through coordinates: [GeoCoordinate], bulge: Double = bulgeRatio) -> [GeoCoordinate] {
        guard let first = coordinates.first else { return [] }
        var line = [first]
        for (index, (start, end)) in zip(coordinates, coordinates.dropFirst()).enumerated() {
            let side: Double = index.isMultiple(of: 2) ? 1 : -1
            let deltaLat = end.latitude - start.latitude
            let deltaLon = end.longitude - start.longitude
            let control = GeoCoordinate(
                latitude: (start.latitude + end.latitude) / 2 + side * bulge * deltaLon,
                longitude: (start.longitude + end.longitude) / 2 - side * bulge * deltaLat
            )
            for step in 1...pointsPerSegment {
                let progress = Double(step) / Double(pointsPerSegment)
                line.append(bezierPoint(start: start, control: control, end: end, progress: progress))
            }
        }
        return line
    }

    /// İkinci dereceden Bézier eğrisinin `progress` (0...1) noktası.
    private static func bezierPoint(
        start: GeoCoordinate, control: GeoCoordinate, end: GeoCoordinate, progress: Double
    ) -> GeoCoordinate {
        let inverse = 1 - progress
        let startWeight = inverse * inverse
        let controlWeight = 2 * inverse * progress
        let endWeight = progress * progress
        return GeoCoordinate(
            latitude: startWeight * start.latitude + controlWeight * control.latitude + endWeight * end.latitude,
            longitude: startWeight * start.longitude + controlWeight * control.longitude + endWeight * end.longitude
        )
    }

    /// Çizginin uzunluğu (km): ardışık noktalar arasındaki büyük daire uzaklıklarının toplamı.
    static func length(of line: [GeoCoordinate]) -> Double {
        zip(line, line.dropFirst()).reduce(0) { $0 + GeoDistance.kilometers(from: $1.0, to: $1.1) }
    }
}
#endif
