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
    /// dokunmayı ayırır: değer değişince kamera noktayı kapanmayan alanın ortasına getirir. `zoom` verilmezse
    /// yakınlaşma değişmez; verilirse kamera o düzeye yumuşakça yakınlaşır ("Hareketi azalt" açıkken animasyonsuz).
    public struct Focus: Equatable, Sendable {
        /// Sokak düzeyi: bölünmüş yolun iki yönü ve yol kenarındaki tesis ayrı seçilir (iOS 27, 37° enlemde
        /// ~2,4 m/pt; 30 m genişliğindeki çift yönlü yol ~12 pt). Konum izleme yakınlığından (15) bir düzey yakın.
        public static let streetZoom: Double = 16

        public let coordinate: GeoCoordinate
        public let revision: Int
        public let zoom: Double?

        public init(coordinate: GeoCoordinate, revision: Int, zoom: Double? = nil) {
            self.coordinate = coordinate
            self.revision = revision
            self.zoom = zoom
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
    /// Haritanın üstünü, solunu ve sağını kapatan alan (ör. araç ekranında gezinme çubuğu ve yolculuk kartı). Kamera
    /// rotayı bunların dışına sığdırır; telefonda 0'dır (üstteki düğme sırası ayrıca hesaba katılır).
    public var obscuredTop: CGFloat
    public var obscuredLeading: CGFloat
    public var obscuredTrailing: CGFloat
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
        obscuredTop: CGFloat = 0,
        obscuredLeading: CGFloat = 0,
        obscuredTrailing: CGFloat = 0,
        plan: MapRoutePlan? = nil,
        estimates: MapRouteEstimates? = nil,
        focus: Focus? = nil
    ) {
        self.geometry = geometry
        self.markers = markers
        self.label = label
        self.obscuredBottom = obscuredBottom
        self.obscuredTop = obscuredTop
        self.obscuredLeading = obscuredLeading
        self.obscuredTrailing = obscuredTrailing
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
