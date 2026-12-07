import CoreGraphics

/// Ekranın harita üstündeki butonları; Mapbox'ın kendi öğeleri bunlara göre yerleşir.
///
/// Ekran, harita üstüne koyduğu butonları tarif eder: sağ üstte bir buton (ör. menü) ve isteğe bağlı olarak
/// sağ altta, alt sayfayla kayan bir buton (ör. konumuma dön). `MapView` Mapbox öğelerini onlarla çakışmayacak
/// biçimde dizer:
/// - **Logo:** Mapbox'ın varsayılan yerinde, sol altta. Sabittir; ekranın alt sayfası onu örtebilir.
/// - **Bilgi (attribution) butonu:** `attributionBottomY` verilirse sol kenarda, alt kenarı o yükseklikte; sağ
///   alttaki butonla aynı hizada durur ve değer değiştikçe (sayfa kaydıkça) onunla birlikte kayar. Mapbox'ın
///   butonu 44pt karedir; sağdaki buton `Spacing.minTapTarget` olduğunda ortaları aynı yükseklikte olur.
///   Verilmezse Mapbox'ın varsayılan yerindedir.
/// - **Ölçek çubuğu:** sol üstte, sağ üstteki butonla aynı üst hizada. Yalnızca yakınlaştırırken görünür.
/// - **Pusula:** sağ üstte, sağ üstteki butonun altında. Yalnızca harita döndürülünce görünür.
///
/// `top` güvenli alana göredir; `attributionBottomY` pencere (SwiftUI `.global`) koordinatındadır.
public struct MapControlsLayout: Equatable, Sendable {
    /// Üst sıranın güvenli alanın üst kenarından uzaklığı.
    public var top: CGFloat
    /// Butonların ekranın sol ve sağ kenarından uzaklığı.
    public var horizontalMargin: CGFloat
    /// Üst sıradaki butonun yüksekliği.
    public var rowHeight: CGFloat
    /// Üst sıra ile altına yerleşen pusula arasındaki boşluk.
    public var spacing: CGFloat
    /// Bilgi butonunun alt kenarı, pencere koordinatında (ör. hizalanacak butonun `.global` çerçevesinin
    /// `maxY`'si); `nil` ise buton Mapbox'ın varsayılan yerindedir.
    public var attributionBottomY: CGFloat?

    public init(
        top: CGFloat,
        horizontalMargin: CGFloat,
        rowHeight: CGFloat,
        spacing: CGFloat,
        attributionBottomY: CGFloat? = nil
    ) {
        self.top = top
        self.horizontalMargin = horizontalMargin
        self.rowHeight = rowHeight
        self.spacing = spacing
        self.attributionBottomY = attributionBottomY
    }

    /// Mapbox öğelerinin kenar uzaklıkları (güvenli alana göre). Bilgi butonu sol alt, ölçek çubuğu sol üst,
    /// pusula sağ üst köşeden ölçülür.
    struct OrnamentMargins: Equatable {
        /// `nil` ise bilgi butonu Mapbox'ın varsayılan yerinde kalır.
        var attributionButton: CGPoint?
        var scaleBar: CGPoint
        var compass: CGPoint
    }

    /// - Parameter safeAreaBottomY: Haritanın güvenli alan kılavuzunun alt kenarı, pencere koordinatında;
    ///   Mapbox alt uzaklıkları ondan ölçer.
    func ornamentMargins(safeAreaBottomY: CGFloat) -> OrnamentMargins {
        OrnamentMargins(
            attributionButton: attributionBottomY.map {
                CGPoint(x: horizontalMargin, y: max(0, safeAreaBottomY - $0))
            },
            scaleBar: CGPoint(x: horizontalMargin, y: top),
            compass: CGPoint(x: horizontalMargin, y: top + rowHeight + spacing)
        )
    }
}
