import Foundation

/// Rotanın yolculuk çubuğu için özeti: baştan sona trafik yoğunluğu parçaları ve ara durakların yeri. Konumlar rotanın
/// uzunluğuna oranla verilir (0 başlangıç, 1 hedef). Dışarıya Mapbox tipi açılmaz (CLAUDE.md 5.3 kural 3).
///
/// Trafik, rotayla birlikte Mapbox Directions'tan (`driving-traffic` profili) gelir; SDK rotayı bağlantı varken
/// tazeledikçe özet yeniden kurulur. Bağlantı yoksa son bilinen değer kalır.
public struct NavigationRouteOverview: Sendable, Equatable {
    /// Bir yol parçasının trafik yoğunluğu.
    public enum Traffic: Sendable, Equatable, CaseIterable {
        case unknown
        case low
        case moderate
        case heavy
        case severe
    }

    /// Aynı yoğunluktaki ardışık yol parçası.
    public struct Span: Sendable, Equatable {
        public let start: Double
        public let end: Double
        public let traffic: Traffic

        public init(start: Double, end: Double, traffic: Traffic) {
            self.start = start
            self.end = end
            self.traffic = traffic
        }
    }

    /// Ara durağın (şarj ya da kullanıcı durağı) rotadaki yeri; `stopIndex` `NavigationRequest.stops` sırası.
    public struct StopMarker: Sendable, Equatable {
        public let stopIndex: Int
        public let position: Double
        /// Şarj durağı mı (`NavigationRequest.Stop.isCharge`).
        public let isCharge: Bool

        public init(stopIndex: Int, position: Double, isCharge: Bool) {
            self.stopIndex = stopIndex
            self.position = position
            self.isCharge = isCharge
        }
    }

    /// Kalan yolun yoğunluğu bu oranı geçerse o yoğunluk sayılır (`remainingTraffic`).
    static let significantShare = 0.1
    /// Kalan yolun en az bu kadarının trafik bilgisi yoksa genel yoğunluk söylenmez (`remainingTraffic`); şehirlerarası
    /// yollarda çoğu parçanın bilgisi gelmez ve birkaç bilinen parça tüm yolu temsil etmez.
    static let minimumKnownShare = 0.2

    public let spans: [Span]
    public let stopMarkers: [StopMarker]

    public init(spans: [Span], stopMarkers: [StopMarker]) {
        self.spans = spans
        self.stopMarkers = stopMarkers
    }

    /// Rotanın bacakları; her bacak yol parçalarının uzunluğu ve yoğunluğuyla.
    struct Leg {
        let segments: [(meters: Double, traffic: Traffic)]
    }

    /// Bacaklardan özeti kurar: ardışık aynı yoğunluktaki parçalar birleşir, bacak sonları durak işaretidir
    /// (sonuncusu hedef olduğu için işaret değildir). `firstStopIndex` rotanın ilk bacağının vardığı durak;
    /// `chargeStopIndices` şarj duraklarının `NavigationRequest.stops` sıraları.
    init?(legs: [Leg], firstStopIndex: Int, chargeStopIndices: Set<Int> = []) {
        let total = legs.flatMap(\.segments).reduce(0) { $0 + $1.meters }
        guard total > 0 else { return nil }
        var spans: [Span] = []
        var markers: [StopMarker] = []
        var covered = 0.0
        for (legIndex, leg) in legs.enumerated() {
            for segment in leg.segments where segment.meters > 0 {
                let start = covered / total
                covered += segment.meters
                let end = covered / total
                if let last = spans.last, last.traffic == segment.traffic {
                    spans[spans.count - 1] = Span(start: last.start, end: end, traffic: last.traffic)
                } else {
                    spans.append(Span(start: start, end: end, traffic: segment.traffic))
                }
            }
            if legIndex < legs.count - 1 {
                let stopIndex = firstStopIndex + legIndex
                markers.append(
                    StopMarker(
                        stopIndex: stopIndex, position: covered / total,
                        isCharge: chargeStopIndices.contains(stopIndex)))
            }
        }
        self.init(spans: spans, stopMarkers: markers)
    }

    /// `position`'dan sonraki yolun genel yoğunluğu: yoğun ya da çok yoğun kısım bilinen yolun `significantShare`'ini
    /// geçerse `.heavy`, orta ve üstü geçerse `.moderate`, yoksa `.low`. Kalan yolun `minimumKnownShare`'inden azının
    /// trafik bilgisi varsa `nil`.
    public func remainingTraffic(after position: Double) -> Traffic? {
        var lengths: [Traffic: Double] = [:]
        for span in spans where span.end > position && span.traffic != .unknown {
            lengths[span.traffic, default: 0] += span.end - max(span.start, position)
        }
        let known = lengths.values.reduce(0, +)
        guard known > 0, known / (1 - min(position, 1)) >= Self.minimumKnownShare else { return nil }
        let heavy = (lengths[.heavy] ?? 0) + (lengths[.severe] ?? 0)
        if heavy / known >= Self.significantShare { return .heavy }
        if (heavy + (lengths[.moderate] ?? 0)) / known >= Self.significantShare { return .moderate }
        return .low
    }
}
