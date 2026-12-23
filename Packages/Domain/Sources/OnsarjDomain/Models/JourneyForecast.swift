import Foundation

/// Yolculuğun son konuma göre kalan kısmının sunucu tahmini (`JourneyForecast`). Şarj duraklarında planlanan seviyeye
/// kadar şarj edileceği varsayılır; son konum bataryayı taşıyorsa ona, taşımıyorsa planın enerji modeline dayanır.
public struct JourneyForecast: Sendable, Hashable {
    /// Tahminin dayandığı plan; navigasyondaki planla aynı değilse kullanılmaz.
    public let planID: RoutePlan.ID
    /// Tahminin dayandığı konum kaydının sıra numarası.
    public let sequence: Int64
    /// Araç planın rotasında (500 m içinde) mı.
    public let isOnRoute: Bool
    /// Güncel batarya ölçülmüş (sürücünün ya da aracın verdiği) mi, tahmin mi.
    public let isBatteryMeasured: Bool
    public let currentBattery: BatteryLevel
    public let remainingDistanceKm: Double
    /// Kalan sürüş ve durak süresi.
    public let remainingDuration: TimeInterval
    /// Kalan şarj durakları (içinde bulunulan hariç), sırayla.
    public let chargeStops: [Point]
    public let destination: Point

    /// Kalan bir durak ya da hedef.
    public struct Point: Sendable, Hashable {
        /// Hedefte `nil`.
        public let stationID: Station.ID?
        /// Planın noktaları içindeki yeri (başlangıç 0).
        public let waypointIndex: Int
        public let arrivalBattery: BatteryLevel
        public let arrival: Date
        /// Varışta istenen en düşük seviyenin altına iniliyor; yeniden plan önerilir.
        public let isBelowReserve: Bool

        public init(
            stationID: Station.ID?,
            waypointIndex: Int,
            arrivalBattery: BatteryLevel,
            arrival: Date,
            isBelowReserve: Bool
        ) {
            self.stationID = stationID
            self.waypointIndex = waypointIndex
            self.arrivalBattery = arrivalBattery
            self.arrival = arrival
            self.isBelowReserve = isBelowReserve
        }
    }

    public init(
        planID: RoutePlan.ID,
        sequence: Int64,
        isOnRoute: Bool,
        isBatteryMeasured: Bool,
        currentBattery: BatteryLevel,
        remainingDistanceKm: Double,
        remainingDuration: TimeInterval,
        chargeStops: [Point],
        destination: Point
    ) {
        self.planID = planID
        self.sequence = sequence
        self.isOnRoute = isOnRoute
        self.isBatteryMeasured = isBatteryMeasured
        self.currentBattery = currentBattery
        self.remainingDistanceKm = remainingDistanceKm
        self.remainingDuration = remainingDuration
        self.chargeStops = chargeStops
        self.destination = destination
    }

    /// Planın `waypointIndex`'teki noktasının tahmini (şarj durağı ya da hedef); kalan noktalarda yoksa `nil`.
    public func point(at waypointIndex: Int) -> Point? {
        destination.waypointIndex == waypointIndex
            ? destination : chargeStops.first { $0.waypointIndex == waypointIndex }
    }
}
