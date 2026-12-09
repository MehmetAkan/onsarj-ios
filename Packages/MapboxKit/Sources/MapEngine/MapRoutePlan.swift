import OnsarjDomain

/// Haritada gösterilen plan sonucu: alternatiflerin çizgileri, seçili alternatif, şarj durağı noktaları ve
/// balonlar. Dışarıya yalnızca Domain tipleri açılır (CLAUDE.md 5.3 kural 3). Balon metinleri ekranda
/// yerelleştirilerek verilir; harita metin üretmez.
///
/// Eşitlik kapanışları saymaz: kapanışlar her çizimde yeniden kurulabilir, harita yalnızca içerik değişince
/// güncellenir.
public struct MapRoutePlan: Equatable {
    /// Bir alternatifin çizgisi ve seçili değilken gösterilen karşılaştırma balonu.
    public struct Alternative: Equatable, Sendable {
        public let id: RoutePlan.ID
        public let geometry: [GeoCoordinate]
        /// Seçili değilken çizginin üstünde gösterilen balon ("−14 dk · Enerji tasarrufu"); yoksa `nil`.
        public let comparison: Comparison?

        public init(id: RoutePlan.ID, geometry: [GeoCoordinate], comparison: Comparison?) {
            self.id = id
            self.geometry = geometry
            self.comparison = comparison
        }
    }

    /// Karşılaştırma balonu: süre farkı ve (varsa) avantajı.
    public struct Comparison: Equatable, Sendable {
        public let delta: String
        public let advantage: PlanAdvantage?
        public let advantageText: String?

        public init(delta: String, advantage: PlanAdvantage?, advantageText: String?) {
            self.delta = delta
            self.advantage = advantage
            self.advantageText = advantageText
        }
    }

    /// Seçili alternatifin bir durağının balonu.
    public struct Balloon: Equatable, Sendable {
        public enum Kind: Equatable, Sendable {
            /// Şarj durağı: hız şimşekleri ve şarj süresi ("⚡⚡ 21 dk").
            case charge(ChargingSpeed)
            /// Ara durak: iğne ve varış yüzdesi.
            case waypoint
            /// Hedef: bayrak ve varış yüzdesi. Her zaman görünür.
            case destination
        }

        public let kind: Kind
        public let text: String
        public let coordinate: GeoCoordinate
        /// Şarj durağı balonunda istasyonun kimliği; balona dokununca o durak istenir.
        public let stationID: Station.ID?

        public init(kind: Kind, text: String, coordinate: GeoCoordinate, stationID: Station.ID? = nil) {
            self.kind = kind
            self.text = text
            self.coordinate = coordinate
            self.stationID = stationID
        }
    }

    /// Seçili alternatifin şarj durağı: yeşil daire içinde şimşek. Dokununca istasyon detayı istenir.
    public struct ChargeStop: Equatable, Sendable {
        public let station: Station
        public let coordinate: GeoCoordinate

        public init(station: Station, coordinate: GeoCoordinate) {
            self.station = station
            self.coordinate = coordinate
        }
    }

    public var alternatives: [Alternative]
    public var selectedID: RoutePlan.ID?
    public var balloons: [Balloon]
    public var chargeStops: [ChargeStop]
    /// Seçili olmayan bir alternatifin çizgisine veya karşılaştırma balonuna dokunuldu.
    public var onAlternativeTapped: (RoutePlan.ID) -> Void
    /// Bir şarj durağına (nokta veya balon) dokunuldu.
    public var onChargeStopTapped: (Station) -> Void

    public init(
        alternatives: [Alternative],
        selectedID: RoutePlan.ID?,
        balloons: [Balloon],
        chargeStops: [ChargeStop],
        onAlternativeTapped: @escaping (RoutePlan.ID) -> Void = { _ in },
        onChargeStopTapped: @escaping (Station) -> Void = { _ in }
    ) {
        self.alternatives = alternatives
        self.selectedID = selectedID
        self.balloons = balloons
        self.chargeStops = chargeStops
        self.onAlternativeTapped = onAlternativeTapped
        self.onChargeStopTapped = onChargeStopTapped
    }

    /// Kameranın sığdırdığı çizgi: tüm alternatiflerin noktaları.
    var fittedGeometry: [GeoCoordinate] {
        alternatives.flatMap(\.geometry)
    }

    public static func == (lhs: MapRoutePlan, rhs: MapRoutePlan) -> Bool {
        lhs.alternatives == rhs.alternatives && lhs.selectedID == rhs.selectedID && lhs.balloons == rhs.balloons
            && lhs.chargeStops == rhs.chargeStops
    }
}
