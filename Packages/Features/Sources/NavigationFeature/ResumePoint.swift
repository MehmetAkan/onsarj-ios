import Foundation
import OnsarjDomain

/// Yarıda kalan yolculukta sıradaki durak: konumun planın hangi bacağında olduğu. Her bacak, önceki duraktan
/// (ilki için başlangıçtan) durağa düz bir parça sayılır; konuma en yakın parçanın durağı sıradakidir. Plan
/// geometrisi bilinmese de, uygulama silinip kurulsa da çalışır.
enum ResumePoint {
    /// - Parameters:
    ///   - points: Başlangıç ve ardından duraklar, sırayla.
    ///   - location: Sürücünün konumu.
    /// - Returns: `points`'in başlangıç dışındaki sırası (0 ilk durak); nokta yoksa 0.
    static func nextStopIndex(points: [GeoCoordinate], location: GeoCoordinate) -> Int {
        guard points.count > 1 else { return 0 }
        var distances: [Double] = []
        for index in 1..<points.count {
            distances.append(distance(from: location, toSegment: points[index - 1], points[index]))
        }
        return distances.indices.min { distances[$0] < distances[$1] } ?? 0
    }

    /// Noktanın parçaya uzaklığı, yerel düzlemde (eşdikdörtgen izdüşüm); karşılaştırma içindir.
    static func distance(from point: GeoCoordinate, toSegment start: GeoCoordinate, _ end: GeoCoordinate) -> Double {
        let scale = cos(point.latitude * .pi / 180)
        let (px, py) = (point.longitude * scale, point.latitude)
        let (ax, ay) = (start.longitude * scale, start.latitude)
        let (bx, by) = (end.longitude * scale, end.latitude)
        let (dx, dy) = (bx - ax, by - ay)
        let length = dx * dx + dy * dy
        let ratio = length == 0 ? 0 : min(1, max(0, ((px - ax) * dx + (py - ay) * dy) / length))
        let (cx, cy) = (ax + ratio * dx, ay + ratio * dy)
        return ((px - cx) * (px - cx) + (py - cy) * (py - cy)).squareRoot()
    }
}
