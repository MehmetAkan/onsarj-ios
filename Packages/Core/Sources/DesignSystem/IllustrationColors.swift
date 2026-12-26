import SwiftUI

/// Ekranlardaki çizimlerin (izin açıklama ekranının telefon görselleri gibi) renkleri.
///
/// Çizimler gerçek haritanın ya da sistem ekranının kopyası değildir; harita ve kilit ekranı sade biçimde, kendi
/// token'larımızla çizilir. Bu yüzden harita stilinden bağımsızdır ve temayla birlikte değişir.
extension Theme {
    /// Telefon çizimindeki cihazın çerçevesi ve ön kamera adası. Koyu temada siyah zeminden ayrılması için açılır.
    public static let illustrationDevice = Color(light: Palette.gray900, dark: Palette.ink4)

    /// Harita çiziminde kara (yapılaşma) zemini.
    public static let illustrationLand = Color(light: Palette.gray100, dark: Palette.ink2)

    /// Harita çiziminde yollar; zeminden ayrılır.
    public static let illustrationRoad = Color(light: .white, dark: Palette.ink4)

    /// Harita çiziminde deniz.
    public static let illustrationWater = Color(light: Palette.blue100, dark: Palette.blue950)

    /// Harita çiziminde park.
    public static let illustrationPark = Color(light: Palette.green100, dark: Palette.green950)

    /// Harita çizimindeki kullanıcı konumu noktası ve çevresindeki hale.
    public static let illustrationUserLocation = Color(light: Palette.blue500, dark: Palette.blue500)

    /// Konum noktasının çerçevesi.
    public static let onIllustrationUserLocation = Color(light: .white, dark: .white)

    /// Kilit ekranı çiziminin üstündeki marka tonu; aşağı doğru sayfa zeminine solar.
    public static let illustrationScreenTint = Color(light: Palette.green50, dark: Palette.green950)
}
