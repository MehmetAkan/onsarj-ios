import Foundation
import OnsarjDomain

/// Rotanın çizgisi üzerinde ölçüm: bir yerin rotaya izdüşümü (baştan kaç metre), rotaya dik uzaklığı ve rotanın hangi
/// yanında kaldığı; rotada belli bir mesafedeki nokta.
///
/// Her parça kendi başlangıcında yerel düzleme açılır (boylam enlemin kosinüsüyle ölçeklenir). Birkaç yüz metrelik
/// parçalarda hata metrenin altındadır; rota uzunluğu parçaların büyük daire uzunluklarının toplamıdır.
///
/// "Hangi yanda" yalnızca geometridir: bölünmüş yolda karşı yöndeki şeritten girilebileceğini söylemez.
struct RouteGeometry: Equatable {
    /// Yerin rotaya göre konumu.
    struct Location: Equatable {
        /// Rotanın başından izdüşüme rota boyunca mesafe (m).
        let alongMeters: Double
        /// Yerin rotaya en kısa uzaklığı (m).
        let offsetMeters: Double
        /// Gidiş yönüne göre rotanın hangi yanında.
        let side: Side
    }

    enum Side: Equatable {
        case left
        case right
    }

    let points: [GeoCoordinate]
    /// Her noktaya baştan rota boyunca mesafe (m); ilki 0.
    private let cumulative: [Double]

    init(_ points: [GeoCoordinate]) {
        self.points = points
        var cumulative = [Double]()
        cumulative.reserveCapacity(points.count)
        var total = 0.0
        for (index, point) in points.enumerated() {
            if index > 0 {
                total += GeoDistance.kilometers(from: points[index - 1], to: point) * 1_000
            }
            cumulative.append(total)
        }
        self.cumulative = cumulative
    }

    /// Rotanın uzunluğu (m).
    var lengthMeters: Double { cumulative.last ?? 0 }

    /// Yerin rotaya en yakın izdüşümü; rota iki noktadan kısaysa `nil`.
    func locate(_ coordinate: GeoCoordinate) -> Location? {
        guard points.count >= 2 else { return nil }
        var best: (index: Int, segment: Segment)?
        for index in 1..<points.count {
            let segment = Segment(from: points[index - 1], to: points[index], toward: coordinate)
            if segment.distance < best?.segment.distance ?? .infinity {
                best = (index, segment)
            }
        }
        guard let (index, segment) = best else { return nil }
        let along = cumulative[index - 1] + segment.fraction * (cumulative[index] - cumulative[index - 1])
        return Location(
            alongMeters: along, offsetMeters: segment.distance, side: segment.cross > 0 ? .left : .right)
    }

    /// Rotada baştan `meters` uzaklıktaki nokta; rotanın dışındaki değer uca çekilir. Rota boşsa `nil`.
    func coordinate(atMeters meters: Double) -> GeoCoordinate? {
        guard let first = points.first else { return nil }
        guard points.count >= 2, meters > 0 else { return first }
        guard meters < lengthMeters, let index = cumulative.firstIndex(where: { $0 >= meters }), index > 0 else {
            return points.last
        }
        let start = points[index - 1]
        let end = points[index]
        let length = cumulative[index] - cumulative[index - 1]
        let fraction = length > 0 ? (meters - cumulative[index - 1]) / length : 0
        return GeoCoordinate(
            latitude: start.latitude + (end.latitude - start.latitude) * fraction,
            longitude: start.longitude + (end.longitude - start.longitude) * fraction)
    }
}

/// Bir parçanın yerel düzlemdeki ölçümü: noktanın parçaya en yakın yeri (0…1), uzaklığı ve yönlü alan (pozitifse
/// nokta gidiş yönünün solunda).
private struct Segment {
    let fraction: Double
    let distance: Double
    let cross: Double

    init(from start: GeoCoordinate, to end: GeoCoordinate, toward point: GeoCoordinate) {
        let metersPerDegree = GeoDistance.earthRadiusKm * 1_000 * .pi / 180
        let scaleX = cos(start.latitude * .pi / 180) * metersPerDegree
        let dx = (end.longitude - start.longitude) * scaleX
        let dy = (end.latitude - start.latitude) * metersPerDegree
        let px = (point.longitude - start.longitude) * scaleX
        let py = (point.latitude - start.latitude) * metersPerDegree
        let lengthSquared = dx * dx + dy * dy
        let fraction = lengthSquared > 0 ? min(max((px * dx + py * dy) / lengthSquared, 0), 1) : 0
        self.fraction = fraction
        distance = hypot(px - fraction * dx, py - fraction * dy)
        cross = dx * py - dy * px
    }
}
