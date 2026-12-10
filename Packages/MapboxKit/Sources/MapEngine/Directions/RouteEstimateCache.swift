import OnsarjDomain

/// Son tahmini rotaların bellek önbelleği: anahtar sıralı nokta dizisidir, dolunca en eski kullanılan düşer.
actor RouteEstimateCache {
    private let capacity: Int
    private var entries: [[GeoCoordinate]: RouteEstimateSet] = [:]
    /// Kullanım sırası; en yeni sonda.
    private var order: [[GeoCoordinate]] = []

    init(capacity: Int) {
        self.capacity = capacity
    }

    func value(for key: [GeoCoordinate]) -> RouteEstimateSet? {
        guard let value = entries[key] else { return nil }
        touch(key)
        return value
    }

    func insert(_ value: RouteEstimateSet, for key: [GeoCoordinate]) {
        entries[key] = value
        touch(key)
        while order.count > capacity {
            entries[order.removeFirst()] = nil
        }
    }

    var count: Int { entries.count }

    private func touch(_ key: [GeoCoordinate]) {
        order.removeAll { $0 == key }
        order.append(key)
    }
}
