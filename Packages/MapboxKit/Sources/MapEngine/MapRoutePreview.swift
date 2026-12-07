import CoreGraphics
import OnsarjDomain

/// Haritada önizlenen rota: çizgi, nokta işaretleri ve çizginin ortasındaki etiket. Dışarıya yalnızca Domain
/// tipleri açılır (CLAUDE.md 5.3 kural 3).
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

    /// Rotanın çizgisi, başlangıçtan hedefe. Boşsa çizgi ve etiket çizilmez.
    public var geometry: [GeoCoordinate]
    public var markers: [Marker]
    /// Çizginin ortasına yakın gösterilen kısa etiket (ör. "Tahmini rota"); `nil` ise etiket yok.
    public var label: String?
    /// Haritanın altını kapatan alanın yüksekliği (ör. Hedefler sayfası). Kamera rotayı bu alanın üstünde
    /// kalan bölgeye sığdırır; değer değişirse yeniden sığdırır.
    public var obscuredBottom: CGFloat

    public init(geometry: [GeoCoordinate], markers: [Marker], label: String? = nil, obscuredBottom: CGFloat = 0) {
        self.geometry = geometry
        self.markers = markers
        self.label = label
        self.obscuredBottom = obscuredBottom
    }
}
