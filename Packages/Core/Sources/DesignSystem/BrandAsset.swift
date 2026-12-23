import SwiftUI

/// Marka görsellerine erişim noktası.
///
/// Görseller `DesignSystem` modülünün kaynaklarında durur. Özellik modülleri
/// görsele adıyla ve paket bilgisiyle değil, bu tip üzerinden erişir.
public enum BrandAsset {

    /// Marka logosu. Açık ve koyu tema için ayrı varyantı vardır; tema değişince
    /// kendiliğinden doğru varyant seçilir.
    public static var logo: Image { Image("brand-logo", bundle: .module) }

    /// Logonun yalnızca simgesi (halka ve şimşek), tek renkli şablon: rengi çizildiği yerden alır. Desenlerde
    /// kullanılır (`BrandPatternBackdrop`).
    public static var mark: Image { Image("brand-mark", bundle: .module) }

    /// Logonun gösterim yüksekliği. Genişlik en-boy oranından kendiliğinden hesaplanır.
    ///
    /// Görselin doğal boyutu (291×82 pt) ekranda fazla yer kaplar; logo her yerde
    /// bu yükseklikle gösterilir.
    public static let logoHeight: CGFloat = 35
}
