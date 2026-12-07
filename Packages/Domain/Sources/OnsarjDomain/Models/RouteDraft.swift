import Foundation

/// Planlanacak rotanın sıralı noktaları: ilki başlangıç, sonuncusu hedef, aradakiler duraklar.
///
/// **Değişmezler** (her yöntem korur, bozacak değişikliği uygulamaz ve `false` döner):
/// - En az iki nokta vardır.
/// - Kullanıcının konumu (`RoutePoint.Kind.currentLocation`) en çok bir kez bulunur.
public struct RouteDraft: Sendable, Hashable {
    /// Bir taslağın en az nokta sayısı: başlangıç ve hedef.
    public static let minimumPointCount = 2

    public private(set) var points: [RoutePoint]

    /// Noktalar değişmezleri sağlamıyorsa `nil`.
    public init?(points: [RoutePoint]) {
        guard Self.isValid(points) else { return nil }
        self.points = points
    }

    /// Kullanıcının konumundan bir noktaya giden taslak. Nokta kullanıcının konumuysa `nil`.
    public init?(fromCurrentLocationTo destination: RoutePoint) {
        self.init(points: [RoutePoint(kind: .currentLocation), destination])
    }

    /// Başlangıç noktası. Taslakta en az iki nokta olduğu için (değişmez) her zaman vardır.
    public var origin: RoutePoint { points[0] }
    /// Hedef noktası.
    public var destination: RoutePoint { points[points.count - 1] }

    /// Kullanıcının konumunu içeriyor mu.
    public var containsCurrentLocation: Bool {
        points.contains(where: \.isCurrentLocation)
    }

    /// Bir nokta kaldırılabilir mi: kaldırınca en az iki nokta kalmalı.
    public var canRemovePoints: Bool {
        points.count > Self.minimumPointCount
    }

    /// Kimliği verilen noktanın sırası.
    public func index(of id: RoutePoint.ID) -> Int? {
        points.firstIndex { $0.id == id }
    }

    /// Noktayı hedeften hemen önceye, son durak olarak ekler.
    @discardableResult
    public mutating func insertStop(_ point: RoutePoint) -> Bool {
        var candidate = points
        candidate.insert(point, at: candidate.count - 1)
        return apply(candidate)
    }

    /// Noktaları taşır; `toOffset`, taşımadan önceki dizide hedef konumdur (SwiftUI `onMove` anlamı).
    @discardableResult
    public mutating func move(fromOffsets source: IndexSet, toOffset destination: Int) -> Bool {
        guard source.allSatisfy(points.indices.contains), (0...points.count).contains(destination) else {
            return false
        }
        let moving = source.map { points[$0] }
        var remaining = points.enumerated().filter { !source.contains($0.offset) }.map(\.element)
        let insertion = destination - source.count(in: 0..<destination)
        remaining.insert(contentsOf: moving, at: insertion)
        return apply(remaining)
    }

    /// Noktayı kaldırır; iki nokta kaldıysa kaldırmaz.
    @discardableResult
    public mutating func remove(_ id: RoutePoint.ID) -> Bool {
        guard canRemovePoints else { return false }
        return apply(points.filter { $0.id != id })
    }

    /// Noktanın yerine başka bir nokta koyar. Yeni nokta kullanıcının konumuysa ve taslakta başka bir noktada
    /// konum zaten varsa uygulanmaz.
    @discardableResult
    public mutating func replace(_ id: RoutePoint.ID, with point: RoutePoint) -> Bool {
        guard let index = index(of: id) else { return false }
        var candidate = points
        candidate[index] = point
        return apply(candidate)
    }

    /// Ters sıralı taslak: hedef başlangıç olur.
    public func reversed() -> RouteDraft {
        var copy = self
        copy.points.reverse()
        return copy
    }

    private mutating func apply(_ candidate: [RoutePoint]) -> Bool {
        guard Self.isValid(candidate) else { return false }
        points = candidate
        return true
    }

    private static func isValid(_ points: [RoutePoint]) -> Bool {
        points.count >= minimumPointCount && points.filter(\.isCurrentLocation).count <= 1
    }
}
