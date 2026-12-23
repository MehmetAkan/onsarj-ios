import OnsarjDomain

/// Navigasyonun girdisi: planın başlangıcı ve sırayla gidilecek duraklar (ara duraklar, şarj durakları, hedef).
///
/// Rota, planın durakları ara nokta (waypoint) olarak verilerek Navigation SDK'ya hesaplatılır (`POST /journeys`
/// açıklaması); planın `geometry`'si yalnızca önizleme içindir. Her durak bir bacağı (leg) bitirir; SDK her durağa
/// varışı ayrı bildirir.
public struct NavigationRequest: Sendable, Equatable {
    public struct Stop: Sendable, Equatable {
        public let name: String?
        public let coordinate: GeoCoordinate
        /// Şarj durağıysa istasyonu.
        public let stationID: Station.ID?

        public var isCharge: Bool { stationID != nil }

        public init(name: String?, coordinate: GeoCoordinate, stationID: Station.ID?) {
            self.name = name
            self.coordinate = coordinate
            self.stationID = stationID
        }
    }

    public let planID: RoutePlan.ID
    /// Planın başlangıcı; konum bilinmiyorsa (ve simülasyonda) rota buradan başlar.
    public let origin: GeoCoordinate
    /// Başlangıç dışındaki duraklar, sırayla; sonuncusu hedeftir. Boş değildir.
    public let stops: [Stop]

    /// Planın duraklarından; başlangıcı ya da hedefi olmayan plan için `nil`.
    public init?(plan: RoutePlan) {
        guard let origin = plan.stops.first(where: { $0.kind == .origin })?.coordinate else { return nil }
        let stops = plan.stops.compactMap(Self.stop(from:))
        guard !stops.isEmpty, plan.destination != nil else { return nil }
        planID = plan.id
        self.origin = origin
        self.stops = stops
    }

    /// Kalan duraklar (`fromStop` dahil); yarıda kalan yolculuğu sürdürmek içindir.
    public func remaining(fromStop index: Int) -> [Stop] {
        Array(stops.dropFirst(max(0, min(index, stops.count - 1))))
    }

    private static func stop(from stop: RoutePlanStop) -> Stop? {
        switch stop.kind {
        case .origin: nil
        case .waypoint(let point), .destination(let point):
            Stop(name: point.displayName, coordinate: stop.coordinate, stationID: nil)
        case .charge(let station):
            Stop(name: station.name, coordinate: stop.coordinate, stationID: station.id)
        }
    }
}
