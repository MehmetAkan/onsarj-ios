import CoreGraphics
import OnsarjDomain

/// Haritada önizlenen rota: çizgi, nokta işaretleri, çizginin ortasındaki etiket ve (varsa) plan sonucu.
/// Dışarıya yalnızca Domain tipleri açılır (CLAUDE.md 5.3 kural 3).
public struct MapRoutePreview: Equatable {
    /// Bir noktanın haritadaki işareti.
    public struct Marker: Equatable, Sendable {
        public enum Kind: Sendable, Hashable, CaseIterable {
            /// Başlangıç (kullanıcının konumu değilse; konum noktası zaten çizilir): küçük nokta.
            case origin
            /// Ara durak: iğne.
            case stop
            /// Hedef: bayrak.
            case destination
        }

        public let coordinate: GeoCoordinate
        public let kind: Kind

        public init(coordinate: GeoCoordinate, kind: Kind) {
            self.coordinate = coordinate
            self.kind = kind
        }
    }

    /// Kameranın gideceği nokta (ör. durak listesinde bir karta dokunuldu). `revision` aynı noktaya yeniden
    /// dokunmayı ayırır: değer değişince kamera yakınlaşmayı değiştirmeden noktayı kapanmayan alanın ortasına getirir.
    public struct Focus: Equatable, Sendable {
        public let coordinate: GeoCoordinate
        public let revision: Int

        public init(coordinate: GeoCoordinate, revision: Int) {
            self.coordinate = coordinate
            self.revision = revision
        }
    }

    /// Rotanın çizgisi, başlangıçtan hedefe. Boşsa çizgi ve etiket çizilmez.
    public var geometry: [GeoCoordinate]
    public var markers: [Marker]
    /// Çizginin ortasına yakın gösterilen kısa etiket (ör. "Tahmini rota"); `nil` ise etiket yok.
    public var label: String?
    /// Haritanın altını kapatan alanın yüksekliği (ör. Hedefler sayfası). Kamera rotayı bu alanın üstünde
    /// kalan bölgeye sığdırır; değer değişirse yeniden sığdırır.
    public var obscuredBottom: CGFloat
    /// Plan sonucu (alternatifler, balonlar, şarj durakları); `nil` ise yalnızca ön rota. Plan varken kamera
    /// tüm alternatifleri sığdırır.
    public var plan: MapRoutePlan?
    /// Hedefler'de seçilebilir tahmini rotalar; `nil` ise yalnızca `geometry`. Varken kamera tüm rotaları sığdırır.
    public var estimates: MapRouteEstimates?
    /// Odaklanılan nokta; `nil` ise kamera rotayı sığdırır. Odak sürerken kapanan alt kısım değişirse nokta yeniden
    /// ortalanır.
    public var focus: Focus?

    public init(
        geometry: [GeoCoordinate],
        markers: [Marker],
        label: String? = nil,
        obscuredBottom: CGFloat = 0,
        plan: MapRoutePlan? = nil,
        estimates: MapRouteEstimates? = nil,
        focus: Focus? = nil
    ) {
        self.geometry = geometry
        self.markers = markers
        self.label = label
        self.obscuredBottom = obscuredBottom
        self.plan = plan
        self.estimates = estimates
        self.focus = focus
    }

    /// Kameranın sığdırdığı çizgi: plan varsa tüm alternatifleri, tahmini rotalar varsa hepsi, yoksa ön rota.
    var fittedGeometry: [GeoCoordinate] {
        if let plan { return plan.fittedGeometry }
        if let estimates, !estimates.routes.isEmpty { return estimates.routes.flatMap(\.geometry) }
        return geometry
    }

    /// Haritada balon var mı (plan balonları veya tahmini rota fark balonları); kamera balonlara pay bırakır.
    var hasBalloons: Bool {
        plan != nil || !(estimates?.others.isEmpty ?? true)
    }
}
