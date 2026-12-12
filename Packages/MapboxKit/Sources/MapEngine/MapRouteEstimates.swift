import OnsarjDomain

/// Hedefler haritasındaki seçilebilir tahmini rotalar. Seçili rota ön rota çizgisi olarak çizilir
/// (`MapRoutePreview.geometry`, "Tahmini rota" etiketiyle); diğerleri daha açık ve ince çizilir, ortalarına yakın
/// fark balonu taşır. Çizgiye veya balona dokununca `onSelect`. Metinler ekranda yerelleştirilerek verilir.
///
/// Eşitlik kapanışı saymaz: kapanış her çizimde yeniden kurulabilir, harita yalnızca içerik değişince güncellenir.
public struct MapRouteEstimates: Equatable {
    public struct Route: Equatable, Sendable {
        public let geometry: [GeoCoordinate]
        /// Seçili rotaya göre fark ("+11 dk · +12 km"); seçili rotada kullanılmaz.
        public let difference: String
        /// VoiceOver etiketi ("Alternatif rota, +11 dk · +12 km").
        public let accessibilityLabel: String

        public init(geometry: [GeoCoordinate], difference: String, accessibilityLabel: String) {
            self.geometry = geometry
            self.difference = difference
            self.accessibilityLabel = accessibilityLabel
        }
    }

    /// Tüm rotalar, kaynağın sırasıyla (seçim değişince sıra değişmez; kamera yeniden sığdırmaz).
    public var routes: [Route]
    public var selectedIndex: Int
    public var onSelect: (Int) -> Void

    public init(routes: [Route], selectedIndex: Int, onSelect: @escaping (Int) -> Void = { _ in }) {
        self.routes = routes
        self.selectedIndex = selectedIndex
        self.onSelect = onSelect
    }

    /// Uzaklık karşılaştırmasında rota başına bakılan en çok nokta; uzun rotalarda hesap hafif kalsın.
    static let balloonSampleCount = 120

    /// Seçili olmayan rotalar, kaynaktaki sıralarıyla.
    var others: [(index: Int, route: Route)] {
        routes.enumerated().filter { $0.offset != selectedIndex }.map { (index: $0.offset, route: $0.element) }
    }

    /// Alternatifin balon noktası: çizgisinin diğer tüm rotalardan (seçili rota ve öteki alternatifler) en uzak
    /// noktası. Alternatifler çoğu zaman yolun bir kısmını paylaşır; ortadaki nokta başka bir rotanın veya balonun
    /// üstüne düşebilir. Çizgi başka bir rotayla tümüyle örtüşürse orta noktası.
    func balloonCoordinate(for route: Route) -> GeoCoordinate? {
        let others = routes.filter { $0 != route }.map { Self.sample($0.geometry) }
        let separation = { (point: GeoCoordinate) in others.map { Self.distance(from: point, to: $0) }.min() ?? 0 }
        let farthest = Self.sample(route.geometry).max { separation($0) < separation($1) }
        guard let farthest, separation(farthest) > 0 else { return RouteLayer.midpoint(of: route.geometry) }
        return farthest
    }

    /// Çizgiden eşit aralıklı en çok `balloonSampleCount` nokta.
    private static func sample(_ line: [GeoCoordinate]) -> [GeoCoordinate] {
        guard line.count > balloonSampleCount else { return line }
        let step = Double(line.count - 1) / Double(balloonSampleCount - 1)
        return (0..<balloonSampleCount).map { line[Int((Double($0) * step).rounded())] }
    }

    /// Noktanın çizginin noktalarına en kısa uzaklığı (km).
    private static func distance(from point: GeoCoordinate, to line: [GeoCoordinate]) -> Double {
        line.map { GeoDistance.kilometers(from: point, to: $0) }.min() ?? 0
    }

    public static func == (lhs: MapRouteEstimates, rhs: MapRouteEstimates) -> Bool {
        lhs.routes == rhs.routes && lhs.selectedIndex == rhs.selectedIndex
    }
}
