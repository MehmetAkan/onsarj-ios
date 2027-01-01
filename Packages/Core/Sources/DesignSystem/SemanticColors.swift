import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Anlamsal renk token'ları (semantic layer).
///
/// Tasarım sisteminin ikinci katmanı. Her token bir **işlevi** adlandırır
/// (`actionPrimary`), rengi değil (`green500`). Ekranların kullandığı renk kaynağı budur.
///
/// Her token'ın açık ve koyu tema karşılığı birlikte tanımlanır. Tek temalı token
/// eklenmez — sonradan ikinci temayı eklemek tüm ekranları gezmek demektir.
///
/// Koyu tema değerleri `Palette.ink` merdiveninden gelir: saf siyahtan (`ink0`)
/// yukarı doğru, her katman bir basamak açılır. Mantık yükselmedir — bir öğe
/// kullanıcıya ne kadar yakınsa o kadar açıktır.
public enum Theme {

    // MARK: - Yüzeyler

    /// Ekranın ana arka planı.
    public static let backgroundPrimary = Color(light: .white, dark: Palette.ink0)

    /// Ana arka planın üzerinde yükselen yüzey: kartlar, alt sayfalar.
    public static let backgroundElevated = Color(light: .white, dark: Palette.ink1)

    /// Alt sayfanın ve sayfa olarak açılan ekranların zemini.
    ///
    /// Açık temada beyaz, içindeki kartlar açık gri: kartlar gölgeyle değil, tonla zeminden ayrılır.
    public static let backgroundSheet = Color(light: .white, dark: Palette.ink1)

    /// Alt sayfanın üzerindeki kartlar, gruplanmış satırlar, arama alanı, çipler ve butonlar.
    ///
    /// Açık temada beyaz zeminin üzerinde açık gri durur. Koyu temada zeminden bir
    /// basamak açıktır; aksi halde (`backgroundElevated` gibi) ikisi aynı tona düşer
    /// ve kartlar görünmez olur. Kartın içindeki yuvarlak simge zemini
    /// `backgroundSheet` kullanır.
    public static let backgroundCard = Color(light: Palette.gray100, dark: Palette.ink2)

    /// Açık gri yüzeyin üstünde bir ton koyu öğe: arama sayfasındaki kayıtlı yer kapsülünün simge dairesi.
    public static let backgroundCardStrong = Color(light: Palette.gray200, dark: Palette.ink3)

    /// Hafif vurgulu yüzey: giriş alanları, pasif çipler, gruplanmış liste blokları.
    public static let backgroundSubtle = Color(light: Palette.gray100, dark: Palette.ink1)

    /// İnce ayırıcı çizgiler ve kenarlıklar.
    public static let borderSubtle = Color(light: Palette.gray200, dark: Palette.ink3)

    /// Hatalı girdi taşıyan alanın kenarlığı.
    public static let borderError = Color(light: Palette.red500, dark: Palette.red400)

    /// Harita üzerinde yüzen öğelerin gölgesi.
    ///
    /// Koyu temada daha koyu ve daha belirgin: siyaha yakın bir zeminde hafif gölge
    /// görünmez olur, oysa butonun haritadan ayrıldığının anlaşılması gerekir.
    public static let shadowFloating = Color(
        light: .black.opacity(0.16),
        dark: .black.opacity(0.48)
    )

    /// Sayfanın üstünde açılan menünün arkasındaki karartma; arkadaki içeriğin etkileşime kapalı olduğunu gösterir.
    public static let scrim = Color(
        light: .black.opacity(0.24),
        dark: .black.opacity(0.56)
    )

    // MARK: - Metin

    /// Başlıklar ve birincil metin.
    public static let textPrimary = Color(light: Palette.gray950, dark: .white)

    /// Açıklama satırları, ikincil bilgi.
    public static let textSecondary = Color(light: Palette.gray500, dark: Palette.ink5)

    /// İkincil metinden bir ton koyu: aramadaki "Son arananlar" satırında istasyonun güç şimşekleri.
    public static let textSecondaryStrong = Color(light: Palette.gray600, dark: Palette.gray300)

    /// Pasif veya devre dışı metin.
    public static let textDisabled = Color(light: Palette.gray400, dark: Palette.ink4)

    /// Hata mesajları.
    ///
    /// Koyu temada bir basamak açılır; koyu zemin üzerinde `red500` okunurluğunu kaybeder.
    public static let textError = Color(light: Palette.red600, dark: Palette.red400)

    /// Boş giriş alanlarındaki yer tutucu metin.
    ///
    /// `textSecondary`'den açıktır: yer tutucu gerçek içerik değil, doldurulacak
    /// alanın ipucudur ve okunduğunda girilmiş veriyle karışmamalıdır.
    public static let textPlaceholder = Color(light: Palette.gray400, dark: Palette.ink4)

    // MARK: - Eylem

    /// Birincil buton arka planı.
    ///
    /// Koyu temada açık renge döner: koyu zemin üzerinde koyu buton görünmez olurdu.
    public static let actionPrimary = Color(light: Palette.gray950, dark: .white)

    /// Birincil buton üzerindeki metin ve simgeler.
    public static let onActionPrimary = Color(light: Palette.gray50, dark: Palette.ink0)

    /// Basılı durumdaki birincil buton.
    public static let actionPrimaryPressed = Color(light: Palette.gray800, dark: Palette.gray200)

    /// Devre dışı birincil butonun üzerindeki metin.
    ///
    /// Ayrı bir token gerekiyor: koyu temada etkin buton beyaz zemin üzerine siyah
    /// metin taşır, devre dışı buton ise koyu zemine döner ve aynı siyah metin
    /// okunamaz hale gelir.
    public static let onActionPrimaryDisabled = Color(light: Palette.gray300, dark: Palette.ink5)

    /// Devre dışı birincil buton.
    ///
    /// Butonu gizlemez, yalnızca vurgusunu düşürür. Kullanıcı butonun orada olduğunu
    /// ve neyi tamamlayınca etkinleşeceğini görebilmelidir. Üzerindeki metin
    /// `onActionPrimaryDisabled` kullanır.
    public static let actionPrimaryDisabled = Color(light: Palette.gray700, dark: Palette.ink2)

    /// Marka vurgusu: seçili durumlar, aktif simgeler, logo eşliği.
    ///
    /// Koyu temada bir basamak açılır. Koyu zemin üzerinde aynı yeşil fazla parlak
    /// görünür ve gözü yorar.
    public static let brandPrimary = Color(light: Palette.green500, dark: Palette.green400)

    // MARK: - Batarya

    /// Batarya çubuğunun dolgusu, düşük bant. Bant eşikleri `BatteryLevel`'dadır.
    public static let batteryLow = Color(light: Palette.red500, dark: Palette.red500)

    /// Batarya çubuğunun dolgusu, orta bant.
    public static let batteryMedium = Color(light: Palette.yellow500, dark: Palette.yellow500)

    /// Batarya çubuğunun dolgusu, yüksek bant.
    public static let batteryHigh = Color(light: Palette.green500, dark: Palette.green500)

    /// Batarya çubuğunun dolmamış yolu. `backgroundCard` üzerinde durur.
    public static let batteryTrack = Color(light: Palette.gray200, dark: Palette.ink3)

    /// Batarya çubuğunun tutamacı: iki temada da beyaz, gölgesiyle yoldan ayrılır.
    public static let batteryThumb = Color(light: .white, dark: .white)

    // MARK: - Sayfa göstergesi

    /// Aktif sayfa noktası.
    public static let indicatorActive = Color(light: Palette.gray950, dark: .white)

    /// Pasif sayfa noktaları.
    public static let indicatorInactive = Color(light: Palette.gray300, dark: Palette.ink3)

    // MARK: - Rozetler

    /// Olumlu bilgi rozetinin zemini (ör. "Tüm EV'lere açık"). Açık temada yeşilin en açık tonu, koyu temada
    /// en koyu tonu: rozet zeminden ayrılır ama göz yormaz.
    public static let positiveSubtle = Color(light: Palette.green50, dark: Palette.green950)

    /// `positiveSubtle` üzerindeki yazı ve simge.
    public static let onPositiveSubtle = Color(light: Palette.green800, dark: Palette.green300)

    /// Dikkat rozetinin zemini (ör. kısıtlı erişim notu).
    public static let cautionSubtle = Color(light: Palette.amber50, dark: Palette.amber950)

    /// `cautionSubtle` üzerindeki yazı ve simge.
    public static let onCautionSubtle = Color(light: Palette.amber800, dark: Palette.amber300)

    /// Yumuşak kırmızı zemin: sorun bildiren düğme (ör. şarjdan sonra "Sorun vardı"). Açık temada açık, koyu temada
    /// koyu bir kırmızı; düğme dikkat çeker ama uyarı kadar bağırmaz.
    public static let dangerSubtle = Color(light: Palette.red100, dark: Palette.red950)

    /// `dangerSubtle` üzerindeki yazı ve simge; iki temada da zeminle en az 4.5:1 karşıtlık.
    public static let onDangerSubtle = Color(light: Palette.red700, dark: Palette.red300)

    // MARK: - Harita: istasyon pinleri ve kümeler

    /// İstasyonun tüm soketleri boş. Pinin altındaki nokta ve halesi. İki temada aynı: harita stili
    /// temaya göre değişse de müsaitlik renkleri sabit kalır.
    public static let availabilityAvailable = Color(light: Palette.green500, dark: Palette.green500)

    /// En az bir soket dolu, en az biri boş.
    public static let availabilityPartial = Color(light: Palette.amber500, dark: Palette.amber500)

    /// Tüm soketler dolu veya arızalı.
    public static let availabilityUnavailable = Color(light: Palette.red500, dark: Palette.red500)

    /// Canlı müsaitlik verisi yok.
    public static let availabilityUnknown = Color(light: Palette.gray400, dark: Palette.gray400)

    /// Pinin logo dairesi, sapı ve müsaitlik noktasının çerçevesi. İki temada beyaz: logolar beyaz
    /// zemin için tasarlanır.
    public static let mapPinSurface = Color(light: .white, dark: .white)

    /// Haritanın dışındaki ağ logolarının dairesi (istasyon detayı, son arananlar). Logolar beyaz zemin için
    /// tasarlandığından iki temada beyaz; koyu temada logo koyu zeminde kaybolmaz.
    public static let logoSurface = Color(light: .white, dark: .white)

    /// Pinin logo dairesinin ince çerçevesi; beyaz daireyi açık haritadan ayırır.
    public static let mapPinBorder = Color(light: Palette.gray300, dark: Palette.gray300)

    /// Seçili pinin çerçevesi ve sapı.
    ///
    /// `brandPrimary` ile aynı değil: o koyu temada bir basamak açılır, pin ise harita üzerinde iki
    /// temada da aynı yeşille seçili görünür.
    public static let mapPinSelected = Color(light: Palette.green500, dark: Palette.green500)

    /// Logosu olmayan istasyon pininin dairesi ve sapı. Beyaz daire içinde siyah şimşek haritanın kendi yer
    /// simgelerine benziyordu (proje sahibi, 2026-12-23). İki temada da yeşil daire, beyaz çerçeve ve beyaz dolu
    /// şimşek (proje sahibi, 2026-12-23); müsaitlik noktasının yeşilinden (`green500`) bir ton koyu.
    public static let mapPinGenericFill = Color(light: Palette.green600, dark: Palette.green600)

    /// Logosu olmayan istasyon pininin şarj simgesi.
    public static let mapPinGenericIcon = Color(light: .white, dark: .white)

    /// Küme dairesinin dolgusu.
    public static let mapClusterFill = Color(light: Palette.gray950, dark: Palette.gray950)

    /// Küme dairesinin üzerindeki sayı ve çerçeve.
    public static let onMapCluster = Color(light: .white, dark: .white)

    /// Navigasyonda yer araması sonucunun pini (eczane, restoran…). Mor: şarj istasyonlarının yeşilinden ve rota
    /// çizgisinin mavisinden ayrılır. Harita üzerinde iki temada aynı renktir.
    public static let mapSearchResultFill = Color(light: Palette.violet600, dark: Palette.violet600)

    /// Arama sonucu pininin simgesi ve çerçevesi.
    public static let onMapSearchResult = Color(light: .white, dark: .white)

    /// Haritadaki yer adı etiketinin yazısı. Etiket iki temada beyaz zeminlidir (`mapPinSurface`).
    public static let mapLabelText = Color(light: Palette.gray950, dark: Palette.gray950)

    // MARK: - Harita: rota

    /// Hedefler ekranındaki tahmini (ön) rotanın çizgisi. Açık mavi: planlanmış rotadan daha az vurguludur ve
    /// istasyon pinlerinin yeşilinden ayrılır. Koyu haritada bir basamak koyulaşır; açık ton koyu zeminde parlardı.
    public static let routeEstimate = Color(light: Palette.blue300, dark: Palette.blue400)

    /// Tahmini rota çizgisinin çerçevesi; çizgiyi yollardan ve sudan ayırır.
    public static let routeEstimateCasing = Color(light: Palette.blue500, dark: Palette.blue700)

    /// Plan sonucunda seçili rotanın çizgisi. Koyu mavi: tahmini rotadan ve diğer alternatiflerden (açık mavi,
    /// `routeEstimate`) belirgin biçimde ayrılır. Koyu haritada bir basamak açılır; koyu ton zeminde kaybolurdu.
    public static let routePlanned = Color(light: Palette.blue600, dark: Palette.blue500)

    /// Seçili planlı rotanın çerçevesi; çizgiyi alternatiflerin ve yolların üstünde ayırır.
    public static let routePlannedCasing = Color(light: Palette.blue900, dark: Palette.blue950)

    // MARK: - Navigasyon: trafik

    /// Navigasyon alt şeridindeki yolculuk çubuğunda trafiğin açık olduğu kısım. Haritanın rota çizgisi gibi iki
    /// temada aynı tonlardır.
    public static let trafficLow = Color(light: Palette.green500, dark: Palette.green500)

    /// Yolculuk çubuğunda orta yoğunluk.
    public static let trafficModerate = Color(light: Palette.amber400, dark: Palette.amber400)

    /// Yolculuk çubuğunda yoğun trafik.
    public static let trafficHeavy = Color(light: Palette.red500, dark: Palette.red500)

    /// Yolculuk çubuğunda çok yoğun trafik.
    public static let trafficSevere = Color(light: Palette.red800, dark: Palette.red700)

    /// Yolculuk çubuğunda trafik bilgisi olmayan kısım: haritadaki rota çizgisinin mavisi (SDK, bilgisi olmayan
    /// parçayı rotanın kendi renginde çizer). Geçilen yolun grisinden ayrılır.
    public static let trafficUnknown = Color(light: Palette.blue400, dark: Palette.blue400)

    // MARK: - Navigasyon: hız göstergesi

    /// Hız sınırı dairesinin zemini. Trafik levhası gibi iki temada da beyazdır.
    public static let speedLimitSurface = Color(light: .white, dark: .white)

    /// Hız sınırı dairesindeki sayı; beyaz zeminde, iki temada aynı.
    public static let onSpeedLimit = Color(light: Palette.gray950, dark: Palette.gray950)

    /// Hız dairesinin altındaki sınır dairesine düşen gölge; iki açık daire üst üste gelince ayrılsın diye
    /// `shadowFloating`'den koyu.
    public static let speedOverlapShadow = Color(light: .black.opacity(0.3), dark: .black.opacity(0.55))

    /// Araç hız sınırının üstündeyken hız dairesinin zemini.
    public static let speedOverLimit = Color(light: Palette.red500, dark: Palette.red500)

    /// Hız sınırı aşılmışken hız dairesindeki sayı.
    public static let onSpeedOverLimit = Color(light: .white, dark: .white)

    /// Yolculuk çubuğunun geçilmiş kısmı.
    public static let routeTraveled = Color(light: Palette.gray200, dark: Palette.ink3)

    /// Kalan sürenin yazısı: kalan yolda trafik açık. Yazı olduğu için çubuk renginden bir basamak koyu (açık tema)
    /// ya da açık (koyu tema); beyaz ve koyu kart zemininde okunur.
    public static let textTrafficLow = Color(light: Palette.green700, dark: Palette.green400)

    /// Kalan sürenin yazısı: kalan yolda orta yoğunluk.
    public static let textTrafficModerate = Color(light: Palette.amber700, dark: Palette.amber400)

    /// Kalan sürenin yazısı: kalan yolda yoğun trafik.
    public static let textTrafficHeavy = Color(light: Palette.red600, dark: Palette.red400)

    // MARK: - Bilgi

    /// Bilgi rozetinin zemini (ör. plan kartındaki "Önerilen"). Açık mavi; durum (yeşil, sarı) anlamı taşımaz.
    public static let infoSubtle = Color(light: Palette.blue100, dark: Palette.blue950)

    /// `infoSubtle` zemin üzerindeki metin.
    public static let onInfoSubtle = Color(light: Palette.blue700, dark: Palette.blue300)

    // MARK: - Bildirim (StatusToast)

    /// Bildirim kartı zemininin sağ ucu: yarı saydam koyu; arkasındaki bulanık içerik hafifçe seçilir. Sol uç türün
    /// tonudur (`toastSuccessTint`, `toastWarningTint`, `toastErrorTint`). İki temada da aynı değerdir, böylece beyaz
    /// sayfaların ve haritanın üstünde aynı netlikte ayrılır.
    public static let toastBackground = Color(
        light: Palette.ink1.opacity(0.85),
        dark: Palette.ink1.opacity(0.85)
    )

    /// Başarı bildirimi kartının sol kenarındaki yeşil ton; zemin soldan sağa bu tondan `toastBackground`'a geçer.
    public static let toastSuccessTint = Color(
        light: Palette.green900.opacity(0.92),
        dark: Palette.green900.opacity(0.92)
    )

    /// Hata bildirimi kartının sol kenarındaki kırmızı ton; zemin soldan sağa bu tondan `toastBackground`'a geçer.
    public static let toastErrorTint = Color(
        light: Palette.red900.opacity(0.92),
        dark: Palette.red900.opacity(0.92)
    )

    /// Uyarı bildirimi kartının sol kenarındaki turuncu ton; zemin soldan sağa bu tondan `toastBackground`'a geçer.
    public static let toastWarningTint = Color(
        light: Palette.amber900.opacity(0.92),
        dark: Palette.amber900.opacity(0.92)
    )

    /// Bildirim kartının ince kenarı; koyu kartı koyu zeminden ayırır.
    public static let toastBorder = Color(
        light: .white.opacity(0.12),
        dark: .white.opacity(0.12)
    )

    /// Bildirim kartındaki başlık ve kapatma simgesi.
    public static let onToast = Color(light: .white, dark: .white)

    /// Bildirim kartındaki açıklama satırı.
    public static let onToastSecondary = Color(light: Palette.ink5, dark: Palette.ink5)

    /// Başarı bildiriminin halkalı onay simgesi; koyu kart üzerinde okunur yeşil.
    public static let toastSuccess = Color(light: Palette.green400, dark: Palette.green400)

    /// Uyarı bildiriminin üçgen simgesi; koyu kart üzerinde okunur turuncu.
    public static let toastWarning = Color(light: Palette.amber400, dark: Palette.amber400)

    /// Hata bildiriminin halkalı simgesi; koyu kart üzerinde okunur kırmızı.
    public static let toastError = Color(light: Palette.red400, dark: Palette.red400)

    /// Renkli simge karosunun (`IconTile`) üzerindeki simge.
    public static let onIconTile = Color(light: .white, dark: .white)

    // MARK: - CarPlay

    /// Araç ekranında navigasyon sırasındaki manevra kartının zemini (`CPMapTemplate.guidanceBackgroundColor`).
    /// Opak olmalı (CarPlay saydamlığı yok sayar). Açık temada beyaza yakın açık gri; koyu temada gece göz almayan nötr
    /// koyu gri. Yazı rengini CarPlay zemine göre kendisi seçer; manevra okunun açık/koyu sürümünü de zemine göre alır.
    public static let carGuidanceSurface = Color(light: Palette.gray100, dark: Palette.ink2)

    // MARK: - Kayıt ve profil başlığı

    /// Sayfa başındaki marka deseni (`BrandPatternBackdrop`); zeminden bir basamak koyu, aşağı doğru solar.
    public static let backdropPattern = Color(light: Palette.gray200, dark: Palette.ink3)

    /// Ad rozetinin nötr geçişinin üst tonu.
    public static let avatarGradientStart = Color(light: Palette.gray50, dark: Palette.ink3)

    /// Ad rozetinin nötr geçişinin alt tonu.
    public static let avatarGradientEnd = Color(light: Palette.gray200, dark: Palette.ink2)

    /// Ad rozetinin üzerindeki baş harfler ve simge.
    public static let onAvatar = Color(light: Palette.gray700, dark: Palette.gray100)

    /// Ad rozetinin ince kenarı; açık temada beyaz zeminden ayırır.
    public static let avatarBorder = Color(light: Palette.gray200, dark: Palette.ink4)

    // MARK: - Uygulama simgesi ve açılış efekti

    /// Simgenin yarım halkası ve şimşeği (`BrandMarkShape`). Açık temada simgedeki lacivert; koyu temada siyah
    /// zeminde görünmediği için beyaz (lacivert zeminli simgedeki gibi).
    public static let brandMarkInk = Color(light: Palette.gray950, dark: .white)

    /// Simgenin yeşil parçalarının renk geçişinin üst ucu.
    public static let brandMarkGreenTop = Color(light: Palette.iconGreenTop, dark: Palette.iconGreenTop)

    /// Simgenin yeşil parçalarının renk geçişinin alt ucu.
    public static let brandMarkGreenBottom = Color(light: Palette.iconGreenBottom, dark: Palette.iconGreenBottom)

    /// Açılış efektinde simgenin arkasındaki çok hafif, bulanık parıltı; simgeyi öne çıkarır, renklerini değiştirmez.
    public static let launchGlow = Color(
        light: Palette.iconGreenTop.opacity(0.12),
        dark: Palette.iconGreenTop.opacity(0.14)
    )
}

extension Color {

    /// Açık ve koyu tema için ayrı değer taşıyan renk üretir.
    ///
    /// Renk, görünümün o anki temasına göre çalışma zamanında çözülür. Bu sayede
    /// kullanıcı tema değiştirdiğinde ekranın yeniden çizilmesi gerekmez.
    ///
    /// Platform koruması, `swift build`'in ana makinede (macOS) çalışmaya devam etmesi
    /// içindir. UIKit orada bulunmadığı için koruma olmasa tüm `Core` paketi
    /// derlenmezdi ve her değişiklikte dakikalar süren `verify-ios.sh` beklenirdi.
    /// macOS dalı hiçbir zaman dağıtılmaz; yalnızca geliştirme döngüsünü hızlı tutar.
    init(light: Color, dark: Color) {
        #if canImport(UIKit)
        self.init(
            uiColor: UIColor { traits in
                traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
            }
        )
        #else
        self = light
        #endif
    }
}
