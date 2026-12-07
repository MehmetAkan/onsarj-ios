import CoreGraphics

/// Haritanın üst kenarındaki buton sırası; Mapbox'ın kendi öğeleri bu sıraya göre yerleşir.
///
/// Ekran, harita üstüne koyduğu buton sırasını tarif eder: sağ üstte bir buton (ör. menü). `MapView` Mapbox
/// öğelerini onunla çakışmayacak biçimde dizer:
/// - **Kaynak gösterimi (logo + bilgi butonu):** sol üstte, sıranın içinde, sağdaki butonla aynı yatay hizada.
///   Logo sıranın dikey ortasında, bilgi butonu logonun hemen sağında. Mapbox'ın bilgi butonu 44pt karedir;
///   sıra yüksekliği `Spacing.minTapTarget` olduğunda sağdaki butonla tam aynı hizada durur. Alt sayfanın
///   kademesinden bağımsız olarak her zaman görünür kalır (CLAUDE.md bölüm 7).
/// - **Ölçek çubuğu:** sol üstte, kaynak gösteriminin altında. Yalnızca yakınlaştırırken görünür.
/// - **Pusula:** sağ üstte, sağdaki butonun altında. Yalnızca harita döndürülünce görünür.
///
/// Tüm uzunluklar güvenli alana göredir.
public struct MapControlsLayout: Equatable, Sendable {
    /// Sıranın güvenli alanın üst kenarından uzaklığı.
    public var top: CGFloat
    /// Sıranın ekranın sol ve sağ kenarından uzaklığı.
    public var horizontalMargin: CGFloat
    /// Sıradaki butonların yüksekliği; sağ üstteki butonun genişliği de budur.
    public var rowHeight: CGFloat
    /// Sıra ile altına yerleşen Mapbox öğesi (pusula, ölçek çubuğu) arasındaki boşluk.
    public var spacing: CGFloat

    public init(top: CGFloat, horizontalMargin: CGFloat, rowHeight: CGFloat, spacing: CGFloat) {
        self.top = top
        self.horizontalMargin = horizontalMargin
        self.rowHeight = rowHeight
        self.spacing = spacing
    }

    /// Mapbox öğelerinin kenar uzaklıkları (güvenli alana göre). Logo ve bilgi butonu ile ölçek çubuğu sol
    /// üst köşeden, pusula sağ üst köşeden ölçülür.
    struct OrnamentMargins: Equatable {
        var logo: CGPoint
        var attributionButton: CGPoint
        var scaleBar: CGPoint
        var compass: CGPoint
    }

    /// - Parameter logoSize: Mapbox logosunun çizildiği boyut.
    func ornamentMargins(logoSize: CGSize) -> OrnamentMargins {
        let belowRow = top + rowHeight + spacing
        return OrnamentMargins(
            logo: CGPoint(x: horizontalMargin, y: top + (rowHeight - logoSize.height) / 2),
            attributionButton: CGPoint(x: horizontalMargin + logoSize.width, y: top),
            scaleBar: CGPoint(x: horizontalMargin, y: belowRow),
            compass: CGPoint(x: horizontalMargin, y: belowRow)
        )
    }
}
