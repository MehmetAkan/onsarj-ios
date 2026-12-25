import CoreLocation
import Foundation

/// Aracın hızı ve bulunduğu yolun hız sınırı, km/sa olarak tam sayıya yuvarlanmış.
///
/// Hız cihazın ham konumundan gelir; konum hızı ölçemediyse (`CLLocation.speed` negatif) `current` boştur. Sınır
/// navigasyon motorunun yol verisinden gelir ve her yolda yoktur; yoksa ya da yol sınırsızsa `limit` boştur. Sınır
/// tahmin edilmez.
public struct NavigationSpeed: Sendable, Equatable {
    public let current: Int?
    public let limit: Int?

    public init(current: Int?, limit: Int?) {
        self.current = current
        self.limit = limit
    }

    /// Yuvarlanmış hız sınırın üstünde; sınır ya da hız bilinmiyorsa `false`.
    public var isOverLimit: Bool {
        guard let current, let limit else { return false }
        return current > limit
    }

    public static let unknown = NavigationSpeed(current: nil, limit: nil)

    /// - Parameters:
    ///   - metersPerSecond: Konumun hızı; negatifse ölçülemedi.
    ///   - limit: Yolun sınırı, herhangi bir birimde; sonsuzsa (sınırsız yol) yok sayılır.
    init(metersPerSecond: CLLocationSpeed, limit: Measurement<UnitSpeed>?) {
        current =
            metersPerSecond >= 0
            ? Int(Measurement(value: metersPerSecond, unit: UnitSpeed.metersPerSecond).kilometersPerHour.rounded())
            : nil
        self.limit = limit.map(\.kilometersPerHour).flatMap { $0.isFinite && $0 > 0 ? Int($0.rounded()) : nil }
    }
}

extension Measurement where UnitType == UnitSpeed {
    fileprivate var kilometersPerHour: Double { converted(to: .kilometersPerHour).value }
}
