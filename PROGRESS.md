# PROGRESS.md — onsarj iOS

Projenin adım adım günlüğü. **Bir adım, bu dosya güncellenmeden tamamlanmış sayılmaz**
(CLAUDE.md bölüm 2.5).

Yeni katılan biri yalnızca `CLAUDE.md` ve bu dosyayı okuyarak projenin durumunu anlayabilmelidir.

---

## Şu an neredeyiz

**Durum:** Altyapı tamamlandı. Proje iskeleti, 30 modüllük paket mimarisi, kod kalitesi
araçları ve CI (GitHub Actions + Xcode Cloud) çalışıyor. Tasarım sisteminin temel
katmanı yazıldı: renk paleti, tipografi, boşluk ve yarıçap token'ları. Mapbox Maps SDK
(11.33.1) eklendi; ana harita ekranı tam ekran harita ve "konumuma dön" butonuyla cihazda
çalışıyor.

**Uygulama akışı (Adım 61, K-30):** Kayıtlı oturum yoksa ve misafir seçimi yapılmadıysa açılış karşılamayla başlar ve
atlanamaz. Karşılama → telefon → SMS kodu → (yeni ya da adsız hesapta) ad; telefon ekranında "Misafir olarak devam et"
var. Seçim cihazda saklanır, çıkış ve hesap silmede sıfırlanır. Rota planı yalnızca kayıtlı kullanıcıya açık; misafir
Hedefler'e ulaşamaz. Hedefler'deki kayıt/giriş modalı adsız oturumda "Plan"a basılınca ve `403 registration_required`
gelince açılır, başarılıysa plan kendiliğinden başlar. Geçici `opensMapOnLaunch` kaldırıldı.
Adım 68 (K-30 ek notu): misafir yalnızca haritayı görür; her aksiyon küçük modal ("Giriş yap" / "Kaydol") açar, seçim
telefon sayfasını haritanın yığınına sayfa geçişiyle iter. Ayarlar ve Hedefler misafire kapalı.

**Ana sayfa:** Alt sayfa kendi bileşenimiz `DetentSheet` (K-22); iOS'un `presentationDetents`
yapısı kullanılmıyor. **İki kademeli** (küçük, orta; K-25, Adım 33): arama alanı sayfayı
büyütmez, `onSearchTapped` ile dışarı bildirir; arama ayrı bir ekran olacak. Sayfada arama
satırı (arama alanı ve "Kayıtlı planlar" dairesi), kategori çipleri ve araç kartı var; plan seçenekleri araç
kartındaki kaydırıcı simgesinden açılır (Adım 77). Asistan düğmesi ve alt butonlar kaldırıldı. Araç verisi, katalog ve sürüş profilleri
backend'den geliyor (Adım 62); UI testleri `-onsarjBackend fixture` ile sahte backend kullanıyor.
Harita düğmeleri (Adım 45): sağ üstte menü; sağ kenarda şimşek ve altında konumuma dön (sayfayla kayar);
Mapbox logosu varsayılan yerinde (sol alt, sayfanın arkasında, sabit); bilgi (i) düğmesi solda, konumuma dön ile
aynı yükseklikte, sayfayla kayar.

**Arama sayfası (Adım 36; gerçek arama Adım 55; backend üzerinden Adım 65, K-29 ek notu):** Ana sayfadaki arama
alanından sistem `.sheet`'i olarak açılıyor. En az 2 karakter yazılınca 300 ms sonra backend'den yer önerileri geliyor
(`GET /places/suggest`; backend'de istasyon adıyla arama yok, Adım 63); yer seçilince konumu `GET /places/retrieve/{id}`
ile alınıp Hedefler açılıyor. 429/503'te listede "Arama şu an kullanılamıyor" ve "Tekrar dene". Geçmişte yalnızca
istasyonlar (cihazda, en çok 20, koordinatsız); seçilince `GET /stations/{id}` ile çözülüyor, `404` alan kayıt sessizce
siliniyor. UI testleri `-onsarjBackend fixture` ile internetsiz (`FixturePlaceBackend`).
**Sırada:** "Ara" ile sonuç listesi ekranı; kayıtlı yerler (Ev, İş).

**Plan seçenekleri (Adım 37):** Ana sayfadaki "Seçenekler"den, arama sayfasıyla aynı sistem `.sheet`'iyle açılıyor;
şarj ağları ve ağ seçici aynı modal içinde yığınla açılıyor. Güçlü tercih (kalp) Adım 38'de kaldırıldı. Kaydet düğmesi yok; her değişiklik ekranda hemen
görünüyor ve ~500 ms birleşip backend'e yazılıyor (`GET`/`PUT /me/route-preferences`, Adım 65); yazılamazsa geri dönüp
"Değişiklik kaydedilemedi" gösteriyor. Kalıcı kaçınılan istasyonlar cihazda. Şarj ağları backend'den
(`GET /charging-networks`, Adım 63).

**Backend sözleşme notları:** [Docs/Backend/README.md](Docs/Backend/README.md)

**Backend bağlantısı (Adım 60, API-1):** Sözleşme `Docs/Backend/onsarj-api.json` (K-10). Ağ katmanı (`Networking`:
`APIClient`, `APIError`), oturum (`AuthService/SessionManager`, Keychain) ve açılış yapılandırması
(`EntitlementService/RemoteAppConfigProvider`, K-14) bağlı: açılışta saklı oturum ya da yeni misafir oturumu
(`POST /auth/guest`) ve `GET /app-config`. Adım 61 (API-2): telefonla kayıt/giriş (`otp/start`, `otp/verify`), hesap
(`/me`, çıkış, silme), `403 registration_required` sinyali ve "oturum sona erdi" şeridi bağlı. Adım 62 (API-3):
araç kataloğu, garaj (`/me/vehicles`) ve sürüş profilleri bağlı. Adım 63 (API-4): istasyonlar (harita, yakındakiler,
detay) ve şarj ağları bağlı. Adım 65 (API-5): rota tercihleri ve yer araması bağlı. Plan (API-6): SSE okuyucu (6a) sözleşme DTO'ları, eşleme ve fixture (6b), Domain hata türleri ve aşama bildirimi (6c), gerçek istemci `RemoteRoutePlanner` (6d-1) hazır; 6d-2 ile uygulamaya bağlandı (Release planı gerçek backend'den ister, Debug fixture kipi `FixtureRoutePlanServer`). API-6'nın kalanı (6e, 6f) API-7'den sonra. API-7a (favoriler ve oylar) veri katmanı ve ekranlarıyla bitti (Adım 76, 78). API-7b (kayıtlı planlar) bitti (Adım 79): ana sayfadaki yer imi "Kaydedilenler"i açar, plan sonucunda kartın yer imi planı kaydeder; Adım 80: Kaydedilenler yeniden tasarlandı (tek sayfa, yer kartları + plan kartları, üç nokta menüsü), simge seti Lucide'a geçti, kayıtlı yerler (7c) bağlandı; sırada aramadaki kayıtlı yer çipleri ve Son planlar (B-22 bekleniyor). UI testleri `-onsarjBackend fixture`
ile ağa çıkmadan koşar. Sözleşme bulguları: [Docs/Backend/api-inceleme.md](Docs/Backend/api-inceleme.md).

**İstasyon katmanı (Adım 41; backend Adım 63):** Haritada şarj istasyonları pin ve küme olarak görünüyor (GeoJSON
kaynağı, kaynak düzeyinde kümeleme, sembol katmanları; CLAUDE.md 5.4). Veri `GET /stations/map`'ten; backend çok
eşleşmede kendi kümelerini döndürüyor, onlar ayrı bir katmanda çiziliyor. Fixture kipinde `FixtureStationBackend`
(`-onsarjStationScenario dense` ile 2400 istasyon).

**İstasyon detayı (Adım 42):** Pine dokununca sistem `.sheet` orta kademede açılıyor (orta/büyük); harita orta
kademede etkileşime açık, başka pine dokununca sayfa o istasyonla yenileniyor; sayfa kapanınca pin seçimi kalkıyor.
"Yol tarifi al" ve "Oyları göster" `App/`'te boş (rota planlama ve oylar yazılmadı).

**Yakındaki istasyonlar (Adım 43):** Şimşek düğmesi aynı istasyon sayfasında listeyi açar (süzgeç çipleri, ek
filtreler, kartlar); karta dokununca detay listenin içinde itilir ve harita o pine gider. VoiceOver kullanıcılarının
istasyon bulma yoludur. Liste ve detay aynı modülde (`StationDetailFeature`, artık "istasyon ekranları").

**Hedefler ve tahmini rota (Adım 44, R1):** Aramadan bir yer seçilince veya istasyon detayında "Yol tarifi al"a
dokununca Hedefler açılıyor (sistem `.sheet`, içerik yüksekliğinde, harita arkada dokunmaya açık). Noktalar
sürükleyerek sıralanıyor, durak ekleniyor (arama seçim kipinde), plan ters çevriliyor, durak X ile kalkıyor; haritada
tahmini rota (Debug'da fixture) çiziliyor ve kamera rotayı sayfaların üstüne sığdırıyor.

**Plan sonucu (Adım 50, R2):** "Plan" aynı modalın yığınına plan sonucunu itiyor: özet kartları yatay kayar
(en çok 3 alternatif, sayfa göstergesi), "Sürüş" boş (navigasyon yazılmadı). Haritada seçili rota koyu mavi,
diğerleri açık mavi; şarj durakları yeşil nokta, balonlar (şarj süresi, ara durak ve hedef yüzdesi, karşılaştırma).
Şarj durağına dokununca istasyon detayı aynı yığında açılıyor. Plan Debug'da fixture'dan (`FixtureRoutePlanner`,
`-onsarjRouteScenario unreachable|slow|evening`), Release'de hata.

**Durak listesi (Adım 52, R3; Adım 54'te sadeleşti):** Plan sonucu yukarı çekilince (büyük kademe) seçili
alternatifin durakları kayar: solda dikey çizgiyle bağlı noktalar ve bacak süresi/mesafesi, sağda beyaz kartlarda
başlıca bilgiler (şarjda marka, hız ve güç, "%17 – %95 · 21 dk", varış saati, olanak simgeleri); gün yazısı yok; "Sürüş" altta sabit. Şarj kartı istasyon detayını iter; diğer kartlar sayfayı orta kademeye indirip haritayı o noktaya götürür.

**Gerçek yollar (Adım 51, K-28):** Tahmini rota Debug ve Release'de Mapbox Directions REST API'den geliyor
(`MapEngine/Directions/MapboxRouteEstimator`, `URLSession`, genel `pk.` belirteci Info.plist'ten). UI testleri
`-onsarjRouteEstimator fixture` ile internetsiz. Debug'da plan fixture'ı bacakları da Directions'tan alıp yüzdeleri
yeniden hesaplıyor. Rota sayfası açıkken ana sayfanın alt sayfası gizleniyor; plan ekranında istasyon pinleri gizli.

**Ayarlar (Adım 47, 48):** Ana sayfadaki menü düğmesi Ayarlar'ı açıyor (tam yükseklik, yığınlı). Liste: Hesap, Araç,
Şarj, Rotalama / Ekran ve görünüm, Gizlilik ve veri / Destek Merkezi, Hakkında; altta kopyalanabilen destek kimliği.
Araç, Şarj ve Rotalama Garaj ve Rota planlama sayfalarını Ayarlar'ın yığınında açıyor (yığınsız giriş, CLAUDE.md 5.3
notu); araç eklenince/silinince listeye dönülüyor. Hesap (ad, e-posta, çıkış, hesap silme) Debug'da fixture'dan
(`FixtureAccountRepository`, K-26). Web bağlantıları uygulama içinde Safari görünümüyle açılıyor; adresleri
`Config/App.xcconfig`'ten gelecek (proje sahibi ekleyecek, tanımsızken satırlar gizli). **Açık:** giriş akışı
olmadığı için çıkış ve silme şimdilik yalnızca Ayarlar'ı kapatıyor. Ekran ve görünüm'de harita türü (Standart / Uydu)
ve sade gece haritası (Adım 49); seçim anında haritaya uygulanıyor, cihazda saklanıyor (`MapPreference`).

**Alternatif tahmini rotalar (Adım 53):** Hedefler haritasında birincil tahmini rotanın yanında en çok iki alternatif
(Directions `alternatives=true`): açık ve ince çizgi, seçili rotaya göre fark balonu ("+11 dk. · +12 km"); dokununca
seçilir. Hedefler'de nokta listesinin üstünde seçili rotanın özeti. Seçim plana aktarılmıyor (açık nokta).

**Durak sayfaları (Adım 56–58):** Plan sonucunda Sürüş'ün solundaki "Haritada gör" ve şarj kartındaki ⋮ menüsünün
"Haritada yakından incele" seçeneği "Haritada plan"ı açar: planın durakları (başlangıç, şarj, ara durak, hedef) yana
kaydırılan kartlarda, harita seçili durağa sokak düzeyinde yakınlaşır; şarj kartının sağ üst köşesinde simge olarak
"Alternatif istasyon bul" ve "Bu istasyondan kaçın" (Adım 59). Haritada şarj durağına uzun basmak da aynı sayfayı açar. ⋮ menüsünün "Alternatif istasyon bul"
seçeneği (veya Haritada plan'daki düğme) "Alternatif istasyonlar"ı (kodda `StopEditPage`, eski adı "Durağı düzenle")
açar: süzgeç çipleri, mevcut durak ve alternatif kartları, "Bu istasyonu seç" / "Bu istasyondan kaçın" (bu yolculuk /
her zaman). Seçim planı kısıtla yeniden ister; Sürüş'ün üstündeki şerit özetler ve "Geri al" önceki planı getirir.
Kalıcı kaçınılanlar Şarj ağları sayfasında. Alternatifler Debug'da fixture'dan, Release'de hata.

**Sırada:** Durağı düzenle 2. adım (sabitleme, en az mola, çıkış yüzdesi, yalnızca yol yönü ekranları), oylar,
navigasyon ("Sürüş").
Kayıt akışı backend'e bağlı (Adım 61): kod gönderme ve doğrulama, tekrar gönderme, var olan hesabın ayrılması ve
adın kaydı gerçek uç noktalarla çalışıyor. `WelcomeModel` ve `PhoneEntryModel` birim testleri ayrı görev olarak
bekliyor.

**Yazılan ekranlar:** Karşılama (`WelcomeView`), telefon girişi (`PhoneEntryView`), SMS kodu
(`VerificationCodeView`) ve ad-soyad (`NameEntryView`), `AppRouter` ile bağlı (Adım 11–22).
Ana harita (`HomeMapView`, Adım 25; yüzen butonlar ve alt sayfa Adım 27). Dolu modüller: `DesignSystem`, `Localization`,
`PhoneNumbers`, `LocationKit`, `MapEngine`, `AuthFeature`, `HomeMapFeature`, `ProfileFeature`, `App/Navigation`;
diğerleri boş.

**Bildirimler (Adım 69, Adım 81):** Gelip geçen tüm hata ve başarı mesajları, açık modallardan bağımsız olarak ekranın en üstünde ortada beliren hap bildirimidir (Adım 81: `StatusToastCenter` + ayrı pencere, başarı/hata titreşimi) (`DesignSystem/Components/StatusToast`): kırmızı (uyarı simgesi) hata, yeşil (onay simgesi) başarı. Eski `NoticeBanner` kaldırıldı. Onay soruları (sil, çıkış, konum izni) sistem uyarısı; "Yüklenemedi · Tekrar dene" içerik durumları `RetryMessage` olarak kalır.

**Tüm dosyası `#if canImport(UIKit)` ile korunan dosyalar (CLAUDE.md 6.8, eşik 5):** 4 —
`UITypography.swift`, `HiddenNavigationBar.swift`, `ValueField.swift`, `ValueEditSheet.swift` (`FormTextField` Adım 89'da
kullanılmadığı için silindi). Beşinciden sonraki koruma `DesignSystem`'in kendi paketine taşınmasını gerektirir.

---

## Adım 157 — Hız göstergesi: levha görünümlü sınır ve kırmızı aşım dairesi
2026-12-27

**Ne yapıldı**
- Yolun hız sınırı dairesi azami hız levhası gibi çiziliyor: beyaz zemin, çapın %12'si kalınlığında kırmızı halka,
  koyu rakam. İki temada aynı.
- Aracın hızı normalde değişmedi (yön kartıyla aynı bulanık zemin, kartın yazı rengi). Sınır aşılınca daire düz
  kırmızı (`red500`), rakam beyaz olur; beyaz zeminli levhadan zemin rengiyle ayrılır. Proje sahibi dört seçenek
  arasından bunu (B) seçti; iç ışıma, yalnızca kırmızı rakam ve "+14" seçenekleri bırakıldı.
- Daireler aralandı: binme payı çapın %14'ünden %5'ine indi, yalnızca uçlar değer. Kırmızı halka ayrımı sağladığı için
  Adım 141'deki üst daireden düşen gölge (`speedOverlapShadow`) kaldırıldı.
- VoiceOver metni değişmedi; aşım "Hız sınırı aşıldı" diye ayrıca söylenir, yalnızca renge dayanmaz.

**Dosyalar**
- Değişen: `Packages/Features/Sources/NavigationFeature/Components/SpeedIndicator.swift`,
  `Packages/Core/Sources/DesignSystem/SemanticColors.swift` (`speedLimitRing` eklendi; `speedOverlapShadow` silindi;
  `speedOverLimit` ve `onSpeedOverLimit` açıklamaları güncellendi)

**Kararlar**
- Aşım hali B: düz kırmızı zemin, beyaz rakam (proje sahibi, 2026-12-27). Beyaz rakamın `red500` üzerindeki kontrastı
  3,8:1; rakam büyük ve kalın olduğu için büyük metin eşiğini (3:1) geçer.

**Doğrulama**
- `verify.sh quick`: geçti. `lint 0:05 · build 0:51 · tests(Core) 0:16 · tests(Features) 3:08 · toplam 4:21` (güncel api üstünde, 2027-01-01)
- Açık ve koyu temada 42/50, 64/50, 124/120 ve sınırsız hal geçici bir önizleme testiyle yakın planda görüntülendi;
  geçici test silindi.

**Bilinen eksikler**
- Hız sınırı verisi gerçek sürüşte yalnızca bazı yollarda geliyor; sınır yoksa levha görünmez.

**Sıradaki adım**
- Görünümün gerçek sürüşte denenmesi.

## Adım 166 — Şarj sonrası kartın yeni tasarımı: kırmızı "Sorun vardı", simgeli sorun türleri

**Tarih:** 2027-01-01. Proje sahibinin isteği: "Sorun vardı" yumuşak kırmızı ve simgeli olsun, sürücünün dikkati
dağılmasın.

**Ne yapıldı**
- `DesignSystem`: yeni anlamsal renkler `Theme.dangerSubtle` (açık `red100`, koyu `red950`) ve `Theme.onDangerSubtle`
  (açık `red700`, koyu `red300`); yeni bileşen `DangerSubtleButton` (yumuşak kırmızı zemin, kırmızı yazı ve simge,
  `ButtonMetrics.minHeight`).
- `AppIcon`: sorun türleri için `reportOutOfService` (`circle-x`), `reportAccessProblem` (`ban`), `reportWrongInfo`
  (`info-circle`), `reportWrongLocation` (`map-pin`), `reportOther` (`dots`). Yeni SVG eklenmedi.
- `ChargeFeedbackCard`: "Sorun vardı" `DangerSubtleButton` (uyarı simgeli), "Evet" birincil düğme ve onay simgeli.
- Yeni `ChargeProblemKindGrid`: sorun türleri beş tam genişlikte düğme yerine üç sütunlu, simgeli küçük karolar;
  kart eskisinin yaklaşık yarısı yüksekliğinde. Erişilebilirlik kimlikleri aynı kaldı.

**Dosyalar**
- Eklenen: `Core/Sources/DesignSystem/Components/DangerSubtleButton.swift`,
  `Features/Sources/NavigationFeature/Components/ChargeProblemKindGrid.swift`
- Değişen: `DesignSystem/SemanticColors.swift`, `DesignSystem/AppIcon.swift`,
  `NavigationFeature/Components/ChargeFeedbackCard.swift`

**Kararlar**
- Tasarım açık ve koyu tema ekran görüntüleriyle proje sahibine gösterildi ve onaylandı (2027-01-01).
- Yol bildirimlerinin düğmeleri ve "Hâlâ orada mı?" kartı aynı dili (yumuşak kırmızı, simgeli karolar) kullanacak.

**Doğrulama**
- `verify.sh ui ChargeFeedbackPresentationTests` (iOS 27), açık ve koyu temada geçti: build 0:23 · ui 0:53 ·
  toplam 1:29 (açık), build 0:56 · ui 1:01 · toplam 1:59 (koyu).
- Adım 165 ve 166'nın commit ağacı ayrı bir kopyada: `verify.sh quick` lint ✓, derleme ✓ (lint 0:08 · build 1:33 ·
  toplam 1:42); `verify.sh tests` Features 399 (1:59), Services 249 (0:51), Domain 83 (0:07), Core 87 (0:34) geçti.

**Bilinen eksikler**
- "Erişim sorunu" için mevcut `ban` simgesi kullanıldı; daha uygun bir simge istenirse yalnızca `AppIcon` değişir.

**Sıradaki adım**
- Uyum belgesinin 5. maddesi: yol bildirimleri (aynı tasarım diliyle), ardından EDS.

---

## Adım 165 — API 1.7.0: navigasyonda rotada yer araması (`places-ahead`); plan testlerindeki aralıklı hata

**Tarih:** 2026-12-30. Uyum belgesinin ([Docs/Backend/api-1.7.0-uyum.md](Docs/Backend/api-1.7.0-uyum.md)) 4. maddesi
(B-49b).

**Ne yapıldı**
- Domain: `PlacesAhead` (yerler + aramanın planı), `PlaceAhead` (`NearbyPlace` + rota boyunca mesafe ve rotaya
  uzaklık), `PlacesAheadError` (`offRoute`, `planUnavailable`, `journeyEnded`), `PlacesAheadSearching` protokolü.
- Servis (`PlaceService`): `PlacesAheadDTO`, `PlaceMapper.placesAhead`, `RemotePlacesAhead`
  (`GET /journeys/{id}/places-ahead`, `category` + konum + `limit=25`), fixture `FixturePlacesAhead` (yolculuğun
  etkin planıyla yanıt verir). `FixtureCategoryPlaces.samples` iki fixture'da ortak.
- Navigasyon (`RoutePlaceSearch`): yer türüne dokununca önce rotada arama; yanıtın planı navigasyonun planı değilse bir
  kez yeniden sorulur. Bağlantı yok, rota dışı, planın süresi dolmuş, plan tutmuyor ya da başka bir hata varsa eski
  arama (aracın 2 km önünde, cihazda süzme) yapılır. `RoutePlaceResult.side` kullanılmadığı için kaldırıldı.
- `App/Composition`: `PlanningServices.placesAhead`, `AppDependencies.placesAhead`, `DrivePresenter` kaynakları bağlar;
  fixture kipinde uç yolculukların fixture istemcisine eklendi.
- Features testlerinin tamamı koşunca `PlanResultModelTests`, `PlanResultFeedbackTests`, `StopEditTests` ve
  `DestinationsModelTests`'te aralıklı hatalar vardı (tek başına geçiyordu). Nedeni sabit 100 ms (ya da debounce × 6)
  beklemenin yük altında yetmemesi. Modellere istek bitene kadar bekleyen `waitForPendingRequest()` /
  `waitForPendingEstimate()` eklendi; testler bunları kullanıyor, aşama testi aşamayı yoklayarak bekliyor.

**Dosyalar**
- Eklenen: `Domain/.../Models/PlacesAhead.swift`, `PlacesAheadError.swift`, `Protocols/PlacesAheadSearching.swift`,
  `Services/.../PlaceService/DTO/PlacesAheadDTO.swift`, `RemotePlacesAhead.swift`, `Fixtures/FixturePlacesAhead.swift`,
  `Services/Tests/.../PlacesAheadTests.swift`
- Değişen: `PlaceService/PlaceRequests.swift`, `PlaceMapper.swift`, `Fixtures/FixtureCategoryPlaces.swift`,
  `Fixtures/FixturePlaceBackend.swift` (`query(of:)` modül içine açıldı),
  `NavigationFeature/PlaceSearch/RoutePlaceSearch.swift`, `RoutePlaceRanking.swift`, `NavigationScreen.swift`,
  `RoutePlanningFeature/PlanResultModel.swift`, `DestinationsModel.swift`, `App/Composition/BackendDependencies.swift`,
  `AppDependencies.swift`, `App/Navigation/DrivePresenter.swift`, testler `NavigationPlaceSearchTests.swift`,
  `PlanResultModelTests.swift`, `PlanResultFeedbackTests.swift`, `StopEditTests.swift`, `DestinationsModelTests.swift`,
  belgeler `Docs/Backend/places.md`, `journeys.md`, `api-1.7.0-uyum.md`

**Kararlar**
- Uç yeni bir protokolle (`PlacesAheadSearching`) bağlandı, `JourneyRepository`'ye yöntem eklenmedi: yer araması
  `PlaceService`'in eşlemesini kullanır, yolculuk deposunun sahtelerini etkilemez.
- Koordinatörün onayladığı kural (çevrimdışı ve rota dışında bugünkü aramaya düş) her hatayı kapsayacak biçimde
  uygulandı: kullanıcı hiçbir durumda boş hata görmez, yedek arama da başarısız olursa bugünkü hata durumu gösterilir.
- `q` (marka/ad) ile rotada arama yapılmıyor; navigasyondaki yazılı arama yer kartı açar.
- CarPlay ve yolda yeniden plandaki "plan bulunamadı" metni genel kaldı: araç ekranında kısa metin yeterli, nedeni
  ve noktayı yalnızca plan sayfası gösterir (Adım 159).

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Domain 83, Services 249, Features (değişen hedefler) geçti. Süre: lint 0:18 ·
  build 0:24 · tests(Domain) 0:04 · tests(Features) 1:21 · tests(Services) 0:13 · toplam 2:21.
- `verify.sh tests Features` (tamamı, 399 test) üç kez arka arkaya geçti (0:56 civarı).
- `verify.sh ui NavigationPresentationTests/testSearchCategoryShowsResultsOnMap` (iOS 27): geçti — build 0:34 ·
  ui 1:26 · toplam 2:06; pinler rotada aramanın fixture'ından geliyor.

**Bilinen eksikler**
- Fixture `off_route` ve `plan_unavailable` taklit etmiyor (yedek yol birim testlerinde sınanıyor).
- iOS 18 ekran görüntüsü alınmadı (yeni ekran yok).

**Sıradaki adım**
- Uyum belgesinin 5. maddesi: yol uyarıları ortak altyapısı ve yol bildirimleri, ardından EDS (örnek veriyle).

---

## Adım 164 — API 1.7.0: şarj sonrası soru, son şarj ve son sorun bildirimleri

**Tarih:** 2026-12-30. Uyum belgesinin ([Docs/Backend/api-1.7.0-uyum.md](Docs/Backend/api-1.7.0-uyum.md)) 3. maddesi
(B-43, B-44, B-45). Adım 160–163 aynı gün CarPlay işinde kullanıldı.

**Ne yapıldı**
- Domain: `StationReportKind`, `RecentStationReports`, `ChargeOutcome`, `ChargeFeedbackSending` protokolü;
  `StationDetail`'e `lastChargedAt` ve `recentReports` (mevcut `lastSuccessfulChargeAt` artık backend'den dolar).
- Servis: `StationDetailDTO` `last_charged_at`, `last_successful_charge_at`, `recent_reports`'u okur (tanınmayan tür
  atlanır, türü/tarihi/sayısı olmayan özet gösterilmez); `RemoteChargeFeedback` `POST /stations/{id}/charge-feedback`
  gönderir; fixture `204`/`422`/`404` döner; fixture `app-config` `charge_feedback`, `last_charged`, `recent_reports`
  bayraklarını ve `fuel`'ü taşır; `st_001` son şarjlı, `st_002` son bildirim özetli.
- İstasyon detayı bilgi kartı: "Son başarılı şarj" ve (daha yeniyse) "Son şarj" saat başına yuvarlı yazılır ("son 1
  saatte", "bugün", "dün", "12 Ara"; dakika yok). Son bildirimler: çözülmemişse uyarı renginde "Son 7 günde 3 kişi sorun
  bildirdi" + türler + son bildirim; çözüldüyse "Bildirilen sorunlar giderildi: …" (`StationReportsNotice`).
- Navigasyon: şarj bitince (telefondaki "Şarj bitti", araçtan bitirme ya da şarj sürerken duraktan ayrılma) telefonda
  "Cihaz sorunsuz çalıştı mı?" kartı (`ChargeFeedbackPrompt`, `ChargeFeedbackCard`). "Evet" → `ok`; "Sorun vardı" → tür
  → `problem`; kapatılırsa istek gönderilmez. Bayrak kapalıysa sorulmaz; aynı istasyon yolculukta bir kez sorulur.
  Kart batarya kartından sonra, plan önerisinden önce gösterilir. Araç ekranı soru göstermez.
- `App/Composition` ve `DriveCoordinator`: gönderen ve bayrak denetimi (`appConfig.isEnabled("charge_feedback")`).

**Dosyalar**
- Eklenen: `Domain/.../Models/StationReportKind.swift`, `RecentStationReports.swift`, `ChargeOutcome.swift`,
  `Domain/.../Protocols/ChargeFeedbackSending.swift`, `Services/.../StationService/RemoteChargeFeedback.swift`,
  `.../StationService/DTO/ChargeFeedbackDTO.swift`, `Features/.../StationDetailFeature/Components/StationReportsNotice.swift`,
  `Features/.../NavigationFeature/ChargeFeedbackPrompt.swift`, `.../NavigationFeature/Components/ChargeFeedbackCard.swift`,
  testler `Services/Tests/.../StationTrustTests.swift`, `Features/Tests/.../ChargeFeedbackPromptTests.swift`,
  `StationActivityTextTests.swift`, UI testi `OnsarjUITests/ChargeFeedbackPresentationTests.swift`
- Değişen: `Domain/.../StationDetail.swift`, `Services/.../StationService/DTO/StationDetailDTO.swift`,
  `StationDetailMapper.swift`, `StationUserRequests.swift`, `Fixtures/FixtureStationBackend+User.swift`,
  `Fixtures/FixtureStationPart1JSON.swift`, `EntitlementService/Fixtures/FixtureAppConfigBackend.swift`,
  `Features/.../StationDetailFeature/StationDetail+Presentation.swift`, `Components/StationInfoCard.swift`,
  `Components/PreviewStationDetails.swift`, `Features/.../NavigationFeature/NavigationScreenModel.swift`,
  `NavigationScreenModel+Departure.swift`, `NavigationScreen.swift`, `App/Composition/BackendDependencies.swift`,
  `App/Composition/AppDependencies.swift`, `App/Navigation/DriveCoordinator.swift`, `Localizable.xcstrings` (18 yeni
  anahtar), `Docs/Backend/stations.md`, `api-1.7.0-uyum.md`

**Kararlar**
- Soru yalnızca telefonda (koordinatörün onayladığı plan). Domain değişiklikleri onaylı plan kapsamında.
- Sorun türü anahtarları ham değerden kurulur (`stationReport.kind.<tür>`): iki özellik aynı metni kullanır, eşleme
  tekrarlanmaz.
- Açık: soru ve tür metinleri proje sahibinin onayına açık.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Core 87, Domain 83, Features 99 (değişen hedefler), Services 244 test geçti.
  Süre: lint 0:05 · build 0:31 · tests(Core) 0:19 · tests(Domain) 0:11 · tests(Features) 0:49 · tests(Services) 0:17 ·
  toplam 2:13.
- `verify.sh ui ChargeFeedbackPresentationTests` (iOS 27, iPhone 17): geçti — build 0:13 · ui 0:35 · toplam 0:48.
  Ekran görüntüleri: soru kartı, sorun türleri, gönderildikten sonra kart kapalı.

**Bilinen eksikler**
- Yanıt bir kez gönderilir; bağlantı yoksa kaybolur (sözleşme 48 saat kabul ediyor, kuyruk yok).
- İstasyon detayından ayrı sorun bildirimi (`POST /stations/{id}/reports`) bağlanmadı; kapsamda değildi.
- iOS 18 ekran görüntüsü alınmadı.

**Sıradaki adım**
- Uyum belgesinin 4. maddesi: rotada yer arama (`places-ahead`).

---

## Adım 159 — API 1.7.0 küçük uyumlar: kaynak metni, akaryakıt kategorisi, "plan bulunamadı" nedeni

**Tarih:** 2026-12-30. Uyum belgesinin ([Docs/Backend/api-1.7.0-uyum.md](Docs/Backend/api-1.7.0-uyum.md)) 2. maddesi.
Araç görseli atfı (madde 1) proje sahibinin kararıyla istemcide yapılmayacak ("arka planda halledildi").

**Ne yapıldı**
- İstasyon detayının altındaki "Son doğrulama: …" metni "Kaynak listesinde son görülme: …" oldu (`last_verified_at`
  cihazın çalıştığını doğrulamaz; sözleşmenin önerisi).
- Domain: `PlaceCategory`'ye `fuel` eklendi. Arama sayfasındaki "Akaryakıt" kutucuğu artık metin aramasıyla değil
  `GET /places/categories/fuel` ile arar; sonuçlar diğer türler gibi haritada gösterilir (ana sayfa ve navigasyon).
  `SearchCategoryTiles` kendi `Item` tipini bıraktı, doğrudan `PlaceCategory` kullanır. Ana sayfadaki kategori şeridi
  akaryakıtı göstermez (şerit önceki yedi türle kalır).
- Domain: yeni `NoRoadRoute` (neden + sorunlu noktanın sırası); `RoutePlanError.noRoute` bu ayrıntıyı taşır.
  `PlanWarningDTO` `reason` ve `waypoint_index`'i okur; `RoutePlanMapper.noRoadRoute(from:)` tanınmayan nedeni ve negatif
  sırayı bilinmiyor sayar.
- Plan sonucu sayfası (`PlanResultModel.Failure.noRoute(_, pointCount:)`, `PlanNoRouteText`) nedeni ve noktayı söyler:
  "Hedef yola bağlanamıyor…", "Başlangıç noktası hizmet bölgemizin dışında…", "2. ara nokta ile sonraki nokta arasında
  karayolu yok…"; neden yoksa genel mesaj. Fixture'ın `noRoute` senaryosu `too_far_from_road` ve hedefin sırasını döner.
- CarPlay ve navigasyon kendi genel mesajlarını korur; commit edilmemiş CarPlay dosyalarına dokunulmadı.

**Dosyalar**
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/NoRoadRoute.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/PlanNoRouteText.swift`,
  `Packages/Features/Tests/FeaturesTests/PlanNoRouteTextTests.swift`
- Değişen: `Domain/.../PlaceCategory.swift`, `Domain/.../RoutePlanError.swift`,
  `MapboxKit/Sources/MapEngine/PlaceCategory+Presentation.swift`, `Services/.../PlaceService/Fixtures/FixtureCategoryPlaces.swift`,
  `Services/.../RoutePlanningService/DTO/PlanDTOs.swift`, `.../DTO/RoutePlanMapper.swift`,
  `.../Fixtures/FixtureRoutePlanBackend.swift`, `.../Fixtures/FixtureRoutePlanBackend+Response.swift`,
  `.../Fixtures/FixtureRoutePlanScenario.swift`, `Features/.../HomeMapFeature/Components/CategoryChipStrip.swift`,
  `Features/.../SearchFeature/Components/SearchCategoryTiles.swift`, `.../SearchFeature/SearchStartSections.swift`,
  `.../SearchFeature/SearchView.swift`, `Features/.../RoutePlanningFeature/PlanResultModel.swift`,
  `.../PlanResultModel+Failure.swift`, `.../PlanResultPage.swift`, `Localizable.xcstrings` (8 yeni anahtar, 2 güncel),
  testler (`PlaceCategoryTests`, `RoutePlanTests`, `RoutePlanFixtureTests`, `PlanResultFeedbackTests`),
  `Docs/Backend/routes.md`, `places.md`, `stations.md`, `api-1.7.0-uyum.md`

**Kararlar**
- Domain değişiklikleri (`PlaceCategory.fuel`, `NoRoadRoute`, `RoutePlanError.noRoute`) proje sahibinin "backend'in
  yeni attıklarını ekle" onayıyla, koordinatörün onayladığı plan kapsamında.
- Açık: akaryakıtın ana sayfa şeridine de eklenip eklenmeyeceği; mesaj metinleri proje sahibinin onayına açık.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Core 87, Domain 83, Features 197, MapboxKit 27, Services 240 test geçti.
  Süre: lint 0:04 · build 1:20 · tests(Core) 0:10 · tests(Domain) 0:05 · tests(Features) 2:27 · tests(MapboxKit) 1:26 ·
  tests(Services) 0:24 · toplam 5:59.
- UI testi koşulmadı: yeni ekran ya da akış yok; "Akaryakıt" kutucuğunun kimliği (`search.category.fuel`) aynı kaldı.

**Bilinen eksikler**
- `Place.brand` okunmuyor. CarPlay ve navigasyondaki yeniden planda karayolu nedeni gösterilmiyor (genel mesaj).

**Sıradaki adım**
- EDS (B-51) planı; ardından uyum belgesinin 3–5. maddeleri. CarPlay işi commit edilince çakışan dosyalardaki kısımlar.

---

## Adım 163 — CarPlay Planlar listesi: aynı son planlar tek satır, satır simgeleri

**Tarih:** 2026-12-30.

**Ne yapıldı**
- Yeni `CarPlayRecentPlans.latestDistinct`: aynı plandan yalnızca en yenisi gösteriliyor. Aynı plan, başlangıcı, ara noktaları, hedefi ve aracı aynı olan plandır.
  - Farklı araç ya da farklı durak ayrı plandır.
  - Noktalar ada ve 5 basamağa yuvarlanmış koordinata göre karşılaştırılıyor. Adı olmayan başlangıç kullanıcının konumudur.
- Yalnızca CarPlay listesinde uygulanıyor (`CarPlayLaunchBridge`). Kayıt silinmedi, telefondaki Son planlar değişmedi.
- Satır simgeleri `AppIcon`'dan (`CarPlayButtonImage`, aracın ekran ölçeğinde):
  - Ev ve İş kendi simgeleriyle,
  - Son planlar `history`, kayıtlı yerler ve "Yerler" satırı `place`.
  - Kayıtlı planlarda simge yok.
- Mahalle/ilçe ayrıştırması yapılmadı.

**Dosyalar**
- Değişen: `Packages/Features/Sources/CarPlayFeature/CarPlayLauncher.swift`, `App/Scenes/CarPlayLaunchBridge.swift`
- Eklenen: `Packages/Features/Sources/CarPlayFeature/CarPlayRecentPlans.swift`,
  `Packages/Features/Tests/FeaturesTests/CarPlayRecentPlansTests.swift`

**Kararlar ve açık noktalar**
- **Açık:** Satır altında mahalle/ilçe göstermek için backend'den ayrı bir alan gerekir. Adres metninden ayrıştırılmaz.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Features 56 ✓; `lint 0:04 · build 0:07 · tests(Features) 0:51 · toplam 1:03`.

**Bilinen eksikler**
- **Araç ekranında denenmedi:** simgelerin görünümü ve tekrarlanan satırın kalkması.
- Listede iki kez görünen planın iki ayrı kayıt olduğu Mac'ten doğrulanamadı. Son planlar backend'den, kullanıcının oturumuyla geliyor; telefonda Son planlar listesinden bakılacak.

**Sıradaki adım**
- Cihaz denemesi (en son iş): Adım 160–163, önce ve sonra ekran görüntüleriyle.

---

## Adım 162 — Navigasyon bitince araçta Planlar listesi bir kez açılıyor

**Tarih:** 2026-12-30.

**Ne yapıldı**
- Yeni `CarPlayPlansAfterNavigation` (CarPlayFeature) listenin ne zaman açılacağına karar veriyor. Yolculuk araçta kapandığında liste bir kez açılır:
  - Varışta,
  - Sürücü bitirdiğinde (araçta ya da telefonda "Bitir").
- Liste açılmaz:
  - CarPlay bağlantısı kopunca (araç ekranı kapanır),
  - Araç kendi navigasyonunu iptal edince,
  - Yeni rota eskisinin yerini alınca (yolculuk açık kalır).
- `NavigationScreenModel`'e `onEnded` eklendi (varsayılan boş). Yalnızca `end()` bildiriyor; `close()` (başlatılamadı ya da araçtan devralındı) bildirmiyor.
- `DriveCoordinator.onEndedByDriver` bildirimi araç ekranına (`CarPlayInterface.navigationEndedByDriver`) iletiyor.
  - CarPlay sahnesi bağlanınca bağlanıyor, kopunca temizleniyor.
  - Araçtaki "Bitir" de telefondaki modelin `end()`'ini çağırdığı için aynı yoldan geçiyor.

**Dosyalar**
- Değişen: `Packages/Features/Sources/CarPlayFeature/CarPlayInterface.swift`,
  `Packages/Features/Sources/NavigationFeature/NavigationScreenModel.swift`, `App/Navigation/DriveCoordinator.swift`,
  `App/Scenes/CarPlaySceneDelegate.swift`
- Eklenen: `Packages/Features/Sources/CarPlayFeature/CarPlayPlansAfterNavigation.swift`,
  `Packages/Features/Tests/FeaturesTests/CarPlayPlansAfterNavigationTests.swift`,
  `Packages/Features/Tests/FeaturesTests/NavigationEndSignalTests.swift`

**Kararlar**
- Telefondan "Bitir" de sürücünün bitirmesi sayılır (proje sahibinin kararı, koordinatör aracılığıyla iletildi).

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Features 124/124 ✓; `lint 0:04 · build 0:13 · tests(Features) 0:56 · toplam 1:14`.

**Bilinen eksikler**
- **Araç ekranında denenmedi:** varışta, araçta "Bitir" ile ve telefonda "Bitir" ile.

**Sıradaki adım**
- CarPlay Simulator'da üç bitiş yolu ve kopma.

---

## Adım 161 — CarPlay yolculuk önizlemesi: rota haritada çiziliyor, kartta "Ev / Ev" yok

**Tarih:** 2026-12-30.

**Ne yapıldı**
- `mapTemplate(_:selectedPreviewFor:using:)` uygulandı (`CarPlayMapTemplateHandler`). Seçilen seçenek haritaya iletiliyor.
- Yeni `CarPlayTripPreview` (CarPlayKit): önizlenen planlar ve seçili plan.
  - Harita, MapEngine'in mevcut plan katmanıyla çiziyor (`MapRoutePlan`: alternatifler, seçili plan, şarj durakları).
  - İşaretler: başlangıç (kullanıcının konumu değilse), ara noktalar ve hedef.
  - Önizleme açıkken istasyonlar gizli.
- Kamera rotayı aracın güvenli alanına sığdırıyor.
  - `MapRoutePreview`'a `obscuredTop`, `obscuredLeading` ve `obscuredTrailing` eklendi (varsayılan 0).
  - `MapView` sığdırmada güvenli alanla bunların büyüğünü kullanıyor. Telefonda değerler 0, dikeyde yan güvenli alan da 0; telefon sığdırması değişmedi.
- Önizleme kapanınca rota kalkıyor, istasyonlar dönüyor, konum biliniyorsa kamera kullanıcıya dönüyor.
- Kart ayrıntısına, biliniyorsa varıştaki batarya eklendi: "7 sa 31 dk · 774 km · Varışta %23" (mevcut metinler).
- "Ev / Ev": `CPTrip`'in başlangıç `MKMapItem`'ına ad verildi. Ad başlangıç noktasının adı, kullanıcının konumuysa "Benim konumum" (`routePlanning.currentLocation`).
- "Başlat" rengi: CarPlay'de bu düğmenin rengini değiştiren bir API yok (iOS 27 başlıklarında yalnızca `guidanceBackgroundColor` ve kalan süre rengi var). Dokunulmadı.

**Dosyalar**
- Değişen:
  - `Packages/MapboxKit/Sources/MapEngine/MapRoutePreview.swift`, `MapView+Route.swift`
  - `Packages/MapboxKit/Sources/CarPlayKit/CarPlayMapModel.swift`, `CarPlayMapView.swift`
  - `Packages/Features/Sources/CarPlayFeature/CarPlayMapTemplateHandler.swift`, `CarPlayInterface.swift`, `CarPlayLauncher.swift`,
    `CarPlayLaunchText.swift`
- Eklenen:
  - `Packages/MapboxKit/Sources/CarPlayKit/CarPlayTripPreview.swift`
  - `Packages/MapboxKit/Tests/MapboxKitTests/CarPlayTripPreviewTests.swift`
  - `Packages/Features/Tests/FeaturesTests/CarPlayPreviewTextTests.swift`

**Kararlar**
- Yeni metin yok, mevcut anahtarlar kullanıldı.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Features 48 ✓, MapboxKit 33 ✓; `lint 0:05 · build 0:07 · tests(Features) 1:09 · tests(MapboxKit) 0:54 · toplam 2:15`.
- Ad testleri sonraki turda eklendi: Features 56 ✓; `lint 0:04 · build 0:07 · tests(Features) 0:51 · toplam 1:03`.

**Bilinen eksikler**
- **Araç ekranında denenmedi:** rotanın çizimi, kameranın sığması, kartta başlangıç adı.
- Karttaki tek noktanın tek planlık sayfa göstergesi olduğu görsel olarak doğrulanmadı.

**Sıradaki adım**
- CarPlay Simulator'da önizleme, önce ve sonra ekran görüntüleriyle.

---

## Adım 160 — CarPlay navigasyonunda konum oku alt kenardan taşıyordu

**Tarih:** 2026-12-30. (Adım 159 aynı klasörde süren backend bağlama işine bırakıldı.)

**Ne yapıldı**
- `NavigationMap`'e `followingLift` eklendi (varsayılan 0). Takip kamerasının alt dolgusuna, görünür alan yüksekliğinin bu oranı eklenir.
  Görünür alan, güvenli alanın ve kapalı alanın dışında kalan kısımdır.
- Araç ekranı (`CarPlayMapView`) 0,25 veriyor. Ok görünür alanın alt üçte birine çıkıyor. Yatayda zaten manevra kartının sağında duruyor; bunu
  SDK güvenli alandan hesaplıyor.
- Mapbox logosu ve kaynak gösterimi bu yükseltmeyi almıyor, güvenli alanın içinde kalıyor (`placeOrnaments` aynı dolguyla).
- `CarPlayViewportDataSource` kullanılmadı: oku ortalıyor, istenen yer alt üçte bir.
- Telefon değişmedi: `followingLift` telefonda 0 ve dolgu eskisiyle aynı.
- Sağdaki harita düğmeleri yerinde.

**Dosyalar**
- Değişen: `Packages/MapboxKit/Sources/NavigationEngine/NavigationMap.swift`,
  `Packages/MapboxKit/Sources/CarPlayKit/CarPlayMapView.swift`
- Eklenen: `Packages/MapboxKit/Tests/MapboxKitTests/NavigationMapPaddingTests.swift`

**Kararlar**
- Proje sahibi 2026-12-30'da düzeltmelerin araç ekranında denenmeden gönderilmesini onayladı. Cihaz denemesi en sona kaldı.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, MapboxKit 29/29 ✓; `lint 0:04 · build 0:24 · tests(MapboxKit) 1:08 · toplam 1:37`.

**Bilinen eksikler**
- **Araç ekranında denenmedi.** 0,25 oranı SDK kaynağından hesaplandı, simülatörde görülmedi.

**Sıradaki adım**
- CarPlay Simulator'da navigasyon: okun yeri, logo ve "i" düğmesi.

---

## Adım 158 — API 1.7.0 incelemesi (sözleşme ve belgeler; kod yok)

**Tarih:** 2026-12-28. (Adım 157 hız göstergesinin ayrı çalışma kopyasında kullanıldı.)

**Ne yapıldı**
- `Docs/Backend/onsarj-api.json` backend'in gönderdiği 1.7.0 ile değiştirildi (1.6.0 ve 1.7.0 birlikte; kaldırılan uç ya da şema yok).
- 1.5.0'a göre fark şema şema çıkarıldı. Bugünkü uygulamayı etkileyen noktalar kodda tek tek doğrulandı: araç görseli atfı, "Son doğrulama" metni, 15 dakika `unknown` kuralı, `fuel`, SSE `road_report`, `last_charged_at`, `no_road_route` nedeni.
- Uyum belgesi `Docs/Backend/api-1.7.0-uyum.md` yazıldı: fark tablosu, etkilenenler, önerilen sıra (1 araç görseli atfı, 2 küçük uyumlar, 3 şarj sonrası ve istasyon güveni, 4 rota üzerinde yer arama, 5 yol bildirimleri; denetim noktaları ve canlı soket durumu "bekliyor").
- Birleşik talep listesinin (2026-12-25) her maddesinin durumu işaretlendi. Kapananlar: B-49a, B-49b, B-50 (radar hariç), B-43, B-44, B-45, B-41. Kısmen kapananlar: B-18, B-42. Hazır ama kapalı: B-51.
- İlgili notlara 1.6.0/1.7.0 satırları eklendi.

**Dosyalar**
- Değişen: `Docs/Backend/onsarj-api.json`, `README.md`, `stations.md`, `vehicle-catalog.md`, `vehicles.md`, `places.md`, `journeys.md`, `routes.md`, `charging-networks.md`, `backend-talepleri-guncel-2026-12-25.md` (en üste durum notu), `PROGRESS.md`
- Eklenen: `Docs/Backend/api-1.7.0-uyum.md`

**Kararlar ve açık noktalar**
- **Acil:** `image_url` artık Wikimedia Commons fotoğrafıyla dolu gelebiliyor ve `image_attribution` gösterimi lisans koşulu. Uygulama görseli dört ekranda atıfsız gösteriyor; TestFlight sürümü de etkilenir. Atıf eklemek `OnsarjDomain` modelini değiştirir (proje sahibinin onayı). Atfın yeri tasarım kararı. Seçenek: atıf gelene kadar backend'in görselleri boş bırakması.
- `PlaceCategory.fuel` Domain değişikliği; onay gerekir.
- Şarj sonrası soru kartının yeri ve metni ürün kararı.
- Yol bildirimleri planı (proje belleği) onay bekliyor.
- Denetim noktaları (hukuki görüş) ve `features.live_availability` kapalı: bekliyor.

**Doğrulama**
- Yalnızca belge değişti; `verify.sh` koşulmadı. Sözleşme `json.load` ile açıldı, `info.version` 1.7.0.

**Bilinen eksikler**
- Hiçbir 1.6.0/1.7.0 alanı koda bağlanmadı (bu turda kod yazılmadı).

**Sıradaki adım**
- Proje sahibinin onayıyla araç görseli atfı (uyum belgesi madde 1).

## Adım 156 — CarPlay cihaz denemesi ve tanı günlükleri (gösterge paneli, Planlar düğmesi)
2026-12-27

**Ne yapıldı**
- Tanı için `Log` satırları eklendi (kişisel veri yok): gösterge paneli sahnesi bağlandı / kuruldu / bağlantı kesildi,
  panele verilen kısayol sayısı, "Planlar düğmesine basıldı", açılış listesi sunuldu ve "liste açık sayılıyor ama ekranda
  değil" hatası. Hepsi kalıcıdır; panel sorunu araçta çözülene kadar tek kanıt kaynağıdır.
- iPhone (Debug, 1.0 (5)) + CarPlay Simulator'da deneme: açılış listesi, Planlar (navigasyon öncesi ve sonrası),
  Ev'e navigasyon başlat, manevra değişimi (uygulama arka plandayken), "Navigasyonu bitir?" uyarısı, bitir. Yeni çökme
  kaydı yok; süreç baştan sona aynı (pid 13749).
- "Planlar düğmesi tepki vermiyor" bulgusu uygulamadan değil simülatörden: CarPlay Simulator penceresi odakta değilken ilk
  tıklama pencereye gidiyor. Pencere odaktayken her basış günlükte görünüyor ve liste açılıyor.
- Manevra kartı koyu temada `#2A2A2D` zeminle, beyaz yazıyla çıkıyor (Adım 154).

**Dosyalar**
- Değişen: `App/Scenes/CarPlayDashboardSceneDelegate.swift`, `Packages/Features/Sources/CarPlayFeature/CarPlayDashboard.swift`,
  `Packages/Features/Sources/CarPlayFeature/CarPlayInterface.swift`, `Packages/Features/Sources/CarPlayFeature/CarPlayLauncher.swift`

**Kararlar**
- Yok.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Features 47/47 ✓; `lint 0:04 · build 0:13 · tests(Features) 1:00 · toplam 1:17`.
- Cihaz denemesi yukarıdaki gibi; ekran görüntüleri depoya girmeyen `.tmp-carplay-shots/` klasöründe.

**Bilinen eksikler**
- **Cihazda denenmedi:** açık tema kart rengi, kilitliyken bağlanma, yeniden başlatıp kilidi açmadan bağlanma, gerçek
  araçta gösterge paneli, durak uyarısı.
- Gösterge paneli: Info.plist bildirimi ve `carplay-maps` yetkisi doğru, ama simülatörde panel sahnesi hiç bağlanmıyor
  ("Gösterge paneli bağlandı" satırı yok); karolarda yalnızca uygulama simgesi var. Aynı ekrandaki ses uygulaması da yalnızca
  simgeyle görünüyor; simülatör sınırı olabilir. Gerçek araçta günlükle denenecek.
- Açık tema kartı cihazda görülmedi: CarPlay "Otomatik" görünümde gece saatinde koyu kalıyor; açık değer birim testiyle
  doğrulandı (`CarPlayGuidanceBackgroundTests`).
- Durak uyarısı denenemedi (şarj durağına yaklaşmak gerekiyor).
- Kilitliyken bağlanma ve yeniden başlatıp kilidi açmadan bağlanma (Adım 155) proje sahibinin denemesine kaldı.

**Sıradaki adım**
- Araçta: gösterge paneli günlüğü, gündüz açık tema kartı, kilitliyken bağlanma.

---

## Adım 155 — CarPlay: kilitli telefonda araç ekranı ve panel beklemiyor (ilk kilit açılışı Keychain'le)
2026-12-27

**Ne yapıldı**
- Bulgu doğrulandı: `CarPlaySceneDelegate` ve `CarPlayDashboardSceneDelegate`, arayüzü kurmadan önce
  `UIApplication.isProtectedDataAvailable`'a bakıyordu (Adım 150 "ilk kilit"). Bu değer `complete` koruma sınıfını izler;
  parolalı telefonda yalnızca açılıştan sonra değil, **her** kilitlenmeden birkaç saniye sonra `false` olur. Telefon
  kilitliyken araca bağlanınca araç ekranı "kilidi açın" uyarısında, panel boş kalıyordu; sürüşteki en sık durum.
- Kilitliyken gereken veri okunabiliyor: Keychain kayıtları `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`
  (`KeychainStore`), GRDB dosyası (`LocalDatabase`, koruma sınıfı verilmemiş), `UserDefaults` ve Mapbox önbelleği iOS'un
  varsayılanı `completeUntilFirstUserAuthentication` ile; yetkilerde `default-data-protection` yok. Koruma sınıfı
  düşürülmedi.
- Yeni `Storage/FirstUnlockState.hasOccurred()`: aynı sınıftaki bir Keychain kaydını okur, yoksa yazar; yalnızca
  `errSecInteractionNotAllowed` (açılıştan beri kilit hiç açılmadı) `false` verir. İki sahne temsilcisi
  `isProtectedDataAvailable` yerine bunu kullanır; kilit açılışı bildiriminden sonra da bununla yeniden bakılır.

**Dosyalar**
- Eklenen: `Packages/Core/Sources/Storage/FirstUnlockState.swift`, `Packages/Core/Tests/CoreTests/FirstUnlockStateTests.swift`
- Değişen: `App/Scenes/CarPlaySceneDelegate.swift`, `App/Scenes/CarPlayDashboardSceneDelegate.swift`

**Kararlar**
- Beklenmeyen Keychain hatasında `true`: araç ekranı sonsuza dek beklemez; okuma hatasını asıl servis ele alır.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Core 87 ✓ (yeni 2 test); `lint 0:04 · build 0:17 · tests(Core) 0:04 · toplam 0:27`.
- Kilit açıkken araç ekranı bağlandı (Adım 156). **Kilitliyken bağlanma cihazda denenmedi. Yeniden başlatıp kilidi
  açmadan bağlanma cihazda denenmedi.**

**Bilinen eksikler**
- Açılıştan önceki durum (`errSecInteractionNotAllowed`) yalnızca birim testinde karar olarak sınandı; gerçek cihazda
  yeniden başlatma ile denenecek.

**Sıradaki adım**
- Cihaz denemesi: kilitliyken bağlanma, yeniden başlatıp kilidi açmadan bağlanma; gösterge paneli neden boş.

---

## Adım 154 — CarPlay manevra kartı zemini (kırmızı yerine açık gri)
2026-12-27

**Ne yapıldı**
- Araçta navigasyondaki manevra kartı kırmızı görünüyordu: `CPMapTemplate.guidanceBackgroundColor` hiç atanmamıştı,
  rengi CarPlay seçiyordu. Proje sahibinin isteği: "opak beyaz gri".
- Yeni anlamsal token `Theme.carGuidanceSurface`: açık `Palette.gray100` (#F5F5F6), koyu `Palette.ink2` (#2A2A2D,
  gece göz almayan nötr koyu gri). Ayrı token, telefondaki kartları etkilemeden yalnız araçta değiştirilebilsin diye.
- `CarPlayGuidanceBackground.color(for:)` token'ı aracın o anki temasına çözüp opak `UIColor` verir; `CarPlayInterface`
  kurulurken ve `contentStyleDidChange`'de şablona atanır. SDK başlığında dinamik rengin temaya göre çözüleceği
  yazmadığı için çözülmüş renk atanır ve tema değişince yenilenir.
- SDK başlığına göre (CarPlay.framework `CPMapTemplate.h`, `CPManeuver.h`): CarPlay saydamlığı yok sayar, renk karşıtlık
  şartını sağlamazsa kendi rengine döner, yazı rengini zemine göre kendisi ayarlar. `symbolImage`'ın açık/koyu
  sürümleri "açık zemin / koyu zemin" için kullanılır; manevra oku zaten `UIImageAsset` ile iki sürümlü
  (`CarPlayButtonImage`: açıkta `textPrimary` koyu, koyuda beyaz), değişiklik gerekmedi.
- Navigasyon uyarıları (`CPNavigationAlert`, durak uyarısı) bu renkten etkilenmez: başlıkta renk özelliği yok, zeminini
  sistem çizer. Yolculuk tahmini paneli (`tripEstimateStyle`) ayrı; ona dokunulmadı.

**Dosyalar**
- Değişen: `Packages/Core/Sources/DesignSystem/SemanticColors.swift`, `Packages/Features/Sources/CarPlayFeature/CarPlayInterface.swift`
- Eklenen: `Packages/Features/Sources/CarPlayFeature/CarPlayGuidanceBackground.swift`,
  `Packages/Features/Tests/FeaturesTests/CarPlayGuidanceBackgroundTests.swift`

**Kararlar**
- Koyu tema değeri (`ink2`) öneridir; proje sahibi araçta görüntüyle onaylayacak. Değişiklik tek satır (token).

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Core 85 ✓, Features 47/47 ✓ (yeni 3 test: açık/koyu çözüm ve opaklık, belirsiz
  temada açık, okun iki sürümü); `lint 0:05 · build 0:38 · tests(Core) 0:14 · tests(Features) 1:28 · toplam 2:26`.
- Cihazda (Adım 156): koyu tema kartı doğru (`#2A2A2D`, beyaz yazı). **Açık tema kart rengi cihazda denenmedi.**

**Bilinen eksikler**
- CarPlay rengi "karşıtlık şartını sağlamıyor" sayarsa kendi rengine döner; araçta görülmeden kesinleşmez.

**Sıradaki adım**
- Cihazda açık ve koyu temada kart görüntüsü; ardından CarPlay kilit kontrolü incelemesi.

---

## Adım 153 — CarPlay navigasyon başlarken çökme düzeltmesi (bildirim soruları ana iş parçacığı dışında)
2026-12-27

**Ne yapıldı**
- Telefondan alınan kayıt (2026-12-27 02:16, derleme 3): CarPlay'de navigasyon başlarken `EXC_BREAKPOINT`.
  `CPMapTemplate startNavigationSessionForTrip` → `CPNavigationSession setUpcomingManeuvers` → `_postBannerIfNecessaryForManeuver`
  → `CarPlayMapTemplateHandler.mapTemplate(_:shouldShowNotificationFor:)` CarPlay'in XPC yanıt kuyruğunda çağrılıyor;
  sınıf `@MainActor` olduğundan Swift 6 yalıtım denetimi (`dispatch_assert_queue`) uygulamayı durduruyordu.
- Yalnızca sabit `true` dönen üç bildirim sorusu `nonisolated` yapıldı: iki `shouldShowNotificationFor` (manevra,
  durak uyarısı) ve `shouldUpdateNotificationFor`. Duruma dokunmadıkları için ek önlem gerekmiyor; nedeni dosyada yazılı.
- Kuyruğu belgelenmemiş beş geri çağrı yeni `CarPlayCallbackHop` ile korundu: `templateDidDisappear` (koşulsuz
  `MainActor.assumeIsolated` kaldırıldı), `CarPlayStopPrompter` içindeki `dismissNavigationAlert` tamamlama bloğu,
  `mapTemplateDidCancelNavigation`, `mapTemplate(_:didDismiss:dismissalContext:)`, `mapTemplate(_:startedTrip:using:)`.
  Yardımcı ana iş parçacığında işi anında yapar (yalnızca `Thread.isMainThread` denetiminden sonra `assumeIsolated`),
  başka kuyrukta ana aktöre sıraya koyar; böylece bugünkü davranış ve işlem sırası değişmez.
- Birim testleri (8): üç bildirim sorusu arka planda çökmeden yanıtlanır; yardımcı ve üç araç geri çağrısı ana iş
  parçacığında eşzamanlı çalışır; şablon kalkması, tamamlama bloğu, araçtan iptal, uyarı kapanması ve yolculuk
  başlatma arka plandan gelince iş ana iş parçacığında yapılır.
- Adım 152'den sonra çalışma klasöründe `INFOPLIST_KEY_UIApplicationSceneManifest_Generation = NO` satırları
  silinmiş (sürüm numarası 5'e çıkarılırken Xcode varsayılana eşit ayarı kaldırdı). Ayar tanımsızken etkin değer üretim
  kapalı demek: `-showBuildSettings` ayarı listelemiyor, derlenmiş Debug `Info.plist`'i ve 1.0 (5) arşivi Adım 152'deki
  sahne tanımıyla birebir aynı. Etkisi yok. Bu değişikliğe bu adımda dokunulmadı.

**Dosyalar**
- Değişen: `Packages/Features/Sources/CarPlayFeature/CarPlayMapTemplateHandler.swift`,
  `Packages/Features/Sources/CarPlayFeature/CarPlayStopPrompter.swift`
- Eklenen: `Packages/Features/Sources/CarPlayFeature/CarPlayCallbackHop.swift`,
  `Packages/Features/Tests/FeaturesTests/CarPlayNotificationIsolationTests.swift`

**Kararlar**
- CarPlay'in ana iş parçacığı dışından çağırabildiği temsilci metotları `nonisolated` yazılır; durum gerekiyorsa
  ana aktöre açıkça geçilir (`MainActor.assumeIsolated` değil).

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Features testleri 44/44 ✓ (yeni sekiz test dahil);
  `lint 0:04 · build 0:11 · tests(Features) 1:06 · toplam 1:22`.
- Cihazda / CarPlay Simulator'da navigasyon başlatma denemesi yapılmadı (cihaz başka işte kullanımda).

**Bilinen eksikler**
- Korunmayanlar (tarama sonucu): kaydırma/yakınlaştırma hareketleri ve `CPListItem`/`CPBarButton`/`CPMapButton`/
  `CPAlertAction` dokunma işleyicileri kullanıcı girdisi olarak ana kuyruktan geliyor (Adım 147–151 cihaz denemeleri).
- Cihazda ve CarPlay Simulator'da navigasyon başlatıp bitirme denemesi bekliyor.
- Sahne temsilcileri (`CarPlaySceneDelegate`, `CarPlayDashboardSceneDelegate`) UIKit sahne yaşam döngüsünde ana
  iş parçacığında çağrılır; risk yok.

**Sıradaki adım**
- Geliştirme derlemesiyle CarPlay Simulator'da navigasyonu başlatıp bitirme; şüpheli listedeki metotların
  hangi kuyrukta çağrıldığının gözlenmesi; sonra 1.0 (6).

---

## Adım 152 — CarPlay açılışta çökme düzeltmesi (sahne temsilcileri Info.plist'ten)
2026-12-27

**Ne yapıldı**
- TestFlight 1.0 (4) CarPlay'e bağlanınca her açılışta çöküyordu (telefondan alınan 25 kayıt, 2026-12-26 23:00–23:05):
  `-[CPTemplateApplicationScene _deliverInterfaceControllerToDelegate]` → "Application does not implement CarPlay
  template application lifecycle methods in its scene delegate". İnternetle ilgisi yok; sonradan internetsiz açılışta
  görülen "Crashed" penceresi TestFlight'ın gönderemediği eski raporlardı.
- Neden (simülatörde hata ayıklayıcıyla görüldü): SwiftUI uygulamasında UIKit sahneyi SwiftUI'nin `AppSceneDelegate`'iyle
  açıyor; `AppDelegate.application(_:configurationForConnecting:options:)` ancak sonra, SwiftUI'nin içinden çağrılıyor.
  Kodla verilen `CarPlaySceneDelegate` sahneye hiç bağlanmıyordu (Adım 136'dan beri; simülatörde CarPlay penceresi
  olmadığı için görülmedi).
- İki CarPlay rolü `Info.plist` → `UIApplicationSceneManifest` → `UISceneConfigurations` ile sınıflara bağlandı:
  `CPTemplateApplicationSceneSessionRoleApplication` → `$(PRODUCT_MODULE_NAME).CarPlaySceneDelegate`,
  `CPTemplateApplicationDashboardSceneSessionRoleApplication` → `$(PRODUCT_MODULE_NAME).CarPlayDashboardSceneDelegate`.
- Proje sahne bölümünü kendisi üretip bu tanımı boşaltıyordu; `INFOPLIST_KEY_UIApplicationSceneManifest_Generation`
  uygulama hedefinin Debug ve Release'inde `NO` yapıldı (proje sahibinin onayıyla). Telefon sahnesi SwiftUI'da kalır.
- Artık işe yaramayan `AppDelegate` (yalnızca bu yöntemi taşıyordu) ve `@UIApplicationDelegateAdaptor` kaldırıldı.
- Derlenmiş `Info.plist`'te iki rolün doğru sınıflara bağlı olduğunu denetleyen birim testi eklendi.

**Dosyalar**
- Değişen: `App/Support/Info.plist`, `Onsarj.xcodeproj/project.pbxproj` (yalnızca iki
  `INFOPLIST_KEY_UIApplicationSceneManifest_Generation` satırı), `App/OnsarjApp.swift`,
  `App/Scenes/CarPlaySceneDelegate.swift`, `App/Scenes/CarPlayDashboardSceneDelegate.swift` (yorumlar)
- Eklenen: `OnsarjTests/CarPlaySceneConfigurationTests.swift`
- Silinen: `App/AppDelegate.swift`

**Kararlar**
- CarPlay sahneleri kodla değil `Info.plist`'le bağlanır (SwiftUI yaşam döngüsünde tek çalışan yol). APNs için
  `AppDelegate` gerektiğinde (PushNotifications) yeniden eklenir; sahne bağlamaya karışmaz.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓; `lint 0:04 · build 0:23 · toplam 0:27`.
- `xcodebuild test -only-testing:OnsarjTests/CarPlaySceneConfigurationTests`: 2/2 geçti.
- Release (simülatör ve cihaz) derlemesi ✓; ürünün `Info.plist`'inde iki rol doğru sınıflarda; cihaz derlemesinin
  yetkilerinde `com.apple.developer.carplay-maps` var.
- iPhone'a (TestFlight sürümünün üstüne, veriler korunarak) yüklendi; CarPlay Simulator'da onsarj açıldı: "Planlar"
  listesi (yarım kalan navigasyon, Ev, İş) ve harita geldi; telefonda uygulama normal açıldı; telefonda yeni çökme
  kaydı yok. Eski sürüm aynı CarPlay Simulator'da açılmıyordu.
- İnternet: simülatörde Release, açıkken bağlantı kesildi, yarım kalan navigasyon internetsiz sürdürüldü, bağlantı
  geri geldi; çökme yok.

**Bilinen eksikler**
- CarPlay ana ekranındaki gösterge panelinde onsarj görülmedi (panel son kullanılan navigasyon uygulamasını
  gösteriyordu); panel ve bağlantı kesip yeniden bağlama araçta / CarPlay Simulator'da ayrıca denenecek.
- Sürüm 1.0, build numarası yükleme öncesi proje sahibi tarafından 5'e çıkarılacak.

**Sıradaki adım**
- 1.0 (5) TestFlight yüklemesi; CarPlay 8. adım (gerçek araçta deneme).

---

## Adım 151 — CarPlay 7. adım: gösterge paneli (küçük harita, sıradaki dönüş, kısayollar)
2026-12-26

**Ne yapıldı**
- Gösterge paneli (CarPlay Dashboard) sahnesi eklendi. `Info.plist` sahne bildirimine `CPSupportsDashboardNavigationScene`
  ve `UIApplicationSupportsMultipleScenes` yazıldı (proje sahibinin izniyle; Xcode'un ürettiği bildirimle birleşiyor,
  derlenen `Info.plist`'te ikisi de var). Sahne `AppDelegate`'te bağlanıyor (`CarPlayDashboardSceneDelegate`).
- Küçük harita (`CarPlayDashboardMapView`, CarPlayKit): navigasyon sürerken navigasyon haritası (rota, konum,
  takip kamerası), yokken kullanıcının konumu. Dokunulmaz, yalnızca harita çizer; istasyon katmanı çizilmez (küçük
  alanda okunmuyor, üç harita birlikteyken yükü azaltır).
- Sıradaki dönüş: paneldeki kartı Apple, araç ekranının navigasyon oturumundaki manevradan çiziyor (`CarPlayGuidance`,
  açık/koyu simge zaten iki sürümlü). Ayrı kod gerekmedi.
- Navigasyon yokken en çok iki kısayol düğmesi (`CarPlayDashboardShortcut`): Ev ve İş kayıtlıysa onlar, yer kalırsa
  açılış listesini açan "Planlar". Misafir ya da konum izni yoksa düğme yok, yalnızca harita. Düğmeye basılınca CarPlay
  onsarj'ı tam ekrana getiriyor; istek araç ekranına taşınıyor (`CarPlayShortcutRelay`) ve Ev/İş için plan isteniyor.
  Araç ekranı henüz bağlı değilse istek bekliyor. Düğmeler bağlanınca ve her navigasyon bitişinde yenileniyor.
- Telefon yeniden başlayıp kilidi hiç açılmamışsa panel bağımlılıklara dokunmuyor, kilit açılınca kuruluyor (6. adımla
  aynı kural).
- Ev ve İş satırları artık türleriyle işaretli (`CarPlayPlanEntry.shortcut`); kimlik ön ekine bakılmıyor.

**Dosyalar**
- Yeni:
  - `App/Scenes/CarPlayDashboardSceneDelegate.swift`
  - `Packages/Features/Sources/CarPlayFeature/CarPlayDashboard.swift`
  - `Packages/Features/Sources/CarPlayFeature/CarPlayDashboardShortcut.swift`
  - `Packages/Features/Sources/CarPlayFeature/CarPlayShortcutRelay.swift`
  - `Packages/MapboxKit/Sources/CarPlayKit/CarPlayDashboardMapModel.swift`
  - `Packages/MapboxKit/Sources/CarPlayKit/CarPlayDashboardMapView.swift`
  - `Packages/Features/Tests/FeaturesTests/CarPlayDashboardTests.swift`
- Değişen:
  - `App/Support/Info.plist` (iki anahtar)
  - `App/AppDelegate.swift` (panel sahnesi)
  - `App/Scenes/CarPlaySceneDelegate.swift`, `App/Scenes/CarPlayLaunchBridge.swift`
  - `CarPlayFeature/CarPlayInterface.swift` (panel düğmelerini uygular), `CarPlayLaunchEntries.swift` (`shortcut`)
  - `CarPlayKit/CarPlayMapViewController.swift` (araç ekranı ve panel için ortak), `CarPlayMapModel.swift`

**Kararlar**
- Navigasyon yokken panelde: konum haritası ve Ev, İş ya da "Planlar" düğmeleri (ajanın kararı; yeni metin yok, mevcut
  anahtarlar kullanıldı). Panelde istasyon gösterilmiyor.
- Araç kadranı (instrument cluster) ikinci sürümde kalıyor; `CPSupportsInstrumentClusterNavigationScene` eklenmedi.
- Proje dosyası, Package.swift ve xcconfig değişmedi.

**Doğrulama**
- `verify.sh quick` (Adım 146'nın üstünde, `79c6b44`): geçti; Features'ta değişen 5 grupta 36 test.
  `lint 0:04 · build 0:24 · tests(Features) 0:30 · toplam 1:00`
- `verify.sh ui CarPlayLaunchPresentationTests CarPlayStopActionsTests`: 10 test geçti (`build 0:14 · ui 2:30 · toplam 2:45`).
- Derlenen `Info.plist`'te `CPSupportsDashboardNavigationScene` ve `UIApplicationSupportsMultipleScenes` var.
- Paneli simülatörde göremedim: Xcode 27'nin Device Hub'ında CarPlay penceresi yok (önceki adımlar Debug'daki araç
  önizlemesiyle denendi). Panelin görünümü ve telefon, araç ekranı ve panelin aynı anda harita çizmesinin yükü araçta
  ölçülecek (deneme listesinde); simülatör Mac'in grafik işlemcisini kullandığı için oradaki ölçüm yol göstermez.

**Bilinen eksikler**
- Panel otomatik ya da simülatörde denenemiyor; düğmelerin mantığı ve aktarımı birim testinde. Görünüm ve yük araçta
  denenecek (araç deneme listesine "Gösterge paneli" bölümü eklendi). Yük fazla çıkarsa ilk seçenek panel haritasının
  kare hızını düşürmek.

**Sıradaki adım**
- 8. adım: gerçek araçta deneme (araç deneme listesi), sonra yayın.

---

## Adım 146 — Ana harita ilk açıldığında konum ve bildirim izni (iki sayfalı açıklama)
2026-12-26 · CarPlay adımlarından (147–150) sonra işlendi

**Ne yapıldı**
- Ana harita ilk açıldığında sorulmamış her izin kendi tam ekran sayfasında anlatılıyor (`PermissionPrimerView`, proje
  sahibinin onayladığı tasarım): üstte telefon çizimi, altında kısa başlık ve açıklama, en altta tek düğme "Devam".
  Konum sayfasının "Devam"ı konum ("Uygulamayı kullanırken") penceresini açıyor; pencere kapanınca bildirim sayfasına
  geçiliyor, onun "Devam"ı bildirim penceresini (uyarı + ses) açıyor. Yalnızca bir izin sorulmamışsa yalnızca o sayfa
  çıkıyor; iki sayfada altta sayfa göstergesi var. Atlama düğmesi yok (App Store 5.1.1(iv)), aşağı çekilerek kapanmıyor.
- Çizimler kendi token'larımızla çiziliyor (`PrimerPhoneFrame`, `PrimerMapScreen`, `PrimerNotificationScreen`; renkler
  `DesignSystem/IllustrationColors.swift`): konum sayfasında sade bir harita (yollar, park, deniz), ortada konum noktası
  ve çevresinde logosuz istasyon pinleri; bildirim sayfasında kilit ekranında onsarj simgeli genel bir bildirim. Yer ve
  işletme adı, saat ve tarih yok; pinler karada. Çizim gerçek harita görüntüsü değil, harita verisi taşımıyor.
  `referenceWidth` (300 pt) genişliğinde çizilip telefona ölçekleniyor; yazı boyutundan etkilenmiyor, ekran okuyucudan
  gizli. Yazılar sığmazsa (küçük ekran, büyük yazı) sayfa kayıyor ve çizim en küçük yüksekliğinde kalıyor.
- Ekran açılıştaki diğer işlerden sonra geliyor: karşılama/giriş akışı, "Şartlar güncellendi" denetimi, kayıtlı
  kullanıcıda yarım kalan yolculuk araması; açık bir sayfa, soru ya da navigasyon varken bekliyor. Misafire de
  gösteriliyor. Her kurulumda en fazla bir kez (`permissionPrimerShown`).
- Konum izni ilk kez verilince (`notDetermined` → `authorized`) ana harita kullanıcının konumuna gidiyor; Ayarlar'dan
  sonradan açılan izin kamerayı oynatmıyor (`HomeMapModel.apply`).
- Konum izni reddedilmişken Hedefler'de "Sürüş"e ya da yarım kalan yolculuk sorusunda "Devam et"e basılınca navigasyon
  başlamıyor; "Ayarlar'ı Aç / Vazgeç" uyarısı çıkıyor (`DriveLocationDeniedAlert`). Araç ekranındaki konum denetimi
  (Adım 148, `CarPlayLaunchBridge`) aynı kurala bağlandı (`isCarDrivingBlockedByLocation`): izin verilmemişse engeller,
  simülasyon kipinde denetlenmez. Telefondan farkı: araçta pencere açılamadığı için hiç sorulmamış izin de engeller.
- `PushNotifications` modülü dolduruldu: `NotificationPermission`, `NotificationAuthorization`,
  `SystemNotificationPermission` (`UNUserNotificationCenter`). APNs kaydı yapılmıyor (ayrı iş). CLAUDE.md bölüm 7'deki
  izin maddesi proje sahibinin kararıyla güncellendi.

**Dosyalar**
- Eklenen: `Packages/Core/Sources/PushNotifications/NotificationAuthorization.swift`, `.../NotificationPermission.swift`,
  `.../SystemNotificationPermission.swift`, `Packages/Core/Sources/DesignSystem/IllustrationColors.swift`,
  `Packages/Features/Sources/HomeMapFeature/PermissionPrimerView.swift`, `.../HomeMapFeature/PermissionPrimerModel.swift`,
  `.../HomeMapFeature/Components/PrimerPhoneFrame.swift`, `.../Components/PrimerMapScreen.swift`,
  `.../Components/PrimerNotificationScreen.swift`, `App/Navigation/PermissionPrimerPresenter.swift`,
  `App/Navigation/DriveLocationDeniedAlert.swift`, `Packages/Core/Tests/CoreTests/NotificationAuthorizationTests.swift`,
  `Packages/Features/Tests/FeaturesTests/PermissionPrimerModelTests.swift`,
  `OnsarjUITests/PermissionPrimerPresentationTests.swift`
- Değişen: `Packages/Features/Package.swift` (`HomeMapFeature` → `PushNotifications`, proje sahibinin izniyle),
  `Onsarj.xcodeproj/project.pbxproj` (yalnızca `PushNotifications` ürününün Onsarj hedefine bağlanması, proje sahibinin
  izniyle; sürüm numarası değişikliği bu adımın dışında), `App/RootView.swift`, `App/Composition/AppDependencies.swift`
  (`notificationPermission`, `navigationUsesDeviceLocation`), `App/Navigation/ConsentUpdatePresenter.swift`
  (`onChecked`), `App/Navigation/DriveCoordinator.swift` ve `DriveCoordinator+Resume.swift` (`hasCheckedResumable`),
  `App/Navigation/RouteSheet.swift`, `App/Navigation/DrivePresenter.swift`, `App/Scenes/CarPlayLaunchBridge.swift`,
  `HomeMapFeature/HomeMapModel.swift`, `HomeMapFeature/HomeMapViewPreviews.swift` (`PreviewLocationSource` modül içi),
  `FeaturesTests/HomeMapModelTests.swift`, `LocationKit/DeviceLocationSource.swift` (yalnızca açıklama),
  `OnsarjCore/Log.swift` (`permissions` kategorisi), `Localizable.xcstrings` (`permissions.primer.*`,
  `navigation.locationDenied.*`), `CLAUDE.md` (bölüm 7)
- Silinen: `Packages/Core/Sources/PushNotifications/PushNotifications.swift` (yer tutucu)

**Kararlar**
- İki sayfalı tasarım ve görsellerin içeriği proje sahibinin onayıyla (2026-12-26; taslakta "Şimdi değil" yoktu).
  Örnek bildirim geneldir, olmayan bir özelliği vaat etmez.
- Konum çizimi gerçek harita görüntüsü yerine kendi çizimimiz: yer adı göstermez, temayla değişir ve Mapbox verisi
  taşımadığı için kaynak gösterimi (attribution) gerekmez. Gerçek bir Mapbox ekran görüntüsü kullanılsaydı
  "© Mapbox © OpenStreetMap" gösterilmesi gerekirdi.
- Bulgu: Mapbox Navigation SDK kurulurken kendisi `requestWhenInUseAuthorization()` çağırıyor; açıklama ekranı izin
  penceresinin açıklamasız çıkmasını büyük ölçüde önlüyor.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Core ✓ (75 test), Features ✓. `lint 0:04 · build 0:18 · tests(Core) 0:09 ·
  tests(Features) 0:52 · toplam 1:24`.
- `verify.sh ui PermissionPrimerPresentationTests` (iOS 27, iPhone 17; bildirim izni sıfırlansın diye uygulama önce
  simülatörden silindi): ✓ `build 0:20 · ui 0:38 · toplam 0:59`. Görüntüler: konum sayfası, konum penceresi, bildirim
  sayfası, bildirim penceresi, ana harita.
- Açık/koyu tema, iPhone SE ve Pro Max, xxxLarge yazı ve İngilizce: önizlemelerle aynı görünüm, `ImageRenderer` ile
  çizilip incelendi (bu iş için eklenen geçici test silindi).
- iOS 18 denetimi yapılmadı: tek simülatör kuralı (proje sahibi; koordinatör onayladı).

**Bilinen eksikler**
- "Sürüş" ve "Devam et" uyarısının UI testi yok: XCTest konum iznini reddedilmiş duruma getiremiyor. Elle denendi.
- Bildirim izni XCTest ile sıfırlanamıyor; UI testi bildirim sayfasını yalnızca simülatörde daha önce sorulmadıysa
  görüyor.
- APNs cihaz kaydı (`PUT /me/push-device`), Push yetkisi ve backend'de bildirimlerin açılması ayrı iş.

**Sıradaki adım**
- APNs cihaz kaydı (Push yetkisi Apple hesabında açılınca) ya da PostHog takip katmanı.

---

## Adım 147 — CarPlay 4. adım: şarj durağı araçta
2026-12-26

**Ne yapıldı**
- Telefondaki navigasyonun sürücüden beklediği karar araca açıldı. `NavigationFeature` `NavigationDecision`'ı veriyor:
  şarj durağına varış, şarj sürüyor, batarya sorusu, yeni plan önerisi, hedefe varış. Öncelik telefondaki alt şeritle
  aynı: önce durak, sonra batarya sorusu, sonra öneri. Araçtan gelen kararlar telefondaki aynı işlevlere gider
  (`…FromCar`), yani iki ekran tek navigasyon modelini kullanır.
- Araçta Apple'ın navigasyon uyarısı (`CPNavigationAlert`) gösteriliyor:
  - Durağa varışta "Şarja başla" / "Durağı atla".
  - Şarj sürerken "Şarj bitti". Bu düğme batarya listesini (`CPListTemplate`) açar; ilk satır "Planlanan" değerdir,
    sonra %70–%100 gelir.
  - Batarya sorusunda "Seç" / "Geç". Liste "Tahmini" değerle başlar, sonra %20–%100 gelir.
  - Yeni planda "Uygula" / "Şimdi değil". Alt başlıkta varış saati, fark ve durak sayısı yazar.
  - Hedefe varışta "Yolculuğu bitir".
  Başlık ve alt başlık uzundan kısaya çeşitlerle verilir; en kısası da tek başına anlamlıdır ("Şarj durağına
  varıldı", "Batarya kaç?").
- Uyarının ekranda kalma süresi:
  - Araç dururken çıkanlar (durak, şarj, hedef) sürücü seçene kadar kalır.
  - Yönlendirme sürerken çıkanlar (batarya sorusu, öneri) 20 sn sonra kapanır; sıradaki dönüşü uzun süre örtmez.
  - Aynı karar değeri değişince (ör. dakika) uyarı yeniden çıkmaz, yalnızca metni güncellenir.
  - Kaçırılan uyarı, haritanın sol üstündeki düğmeyle ("Durak", "Şarj", "Batarya", "Yeni plan") yeniden açılır.
- Ses kuralı (Apple CarPlay Developer Guide): Mapbox'ın ses oturumu zaten `.voicePrompt` +
  `interruptSpokenAudioAndMixWithOthers` + `duckOthers` ile çalışıyor; radyo kısılır ve yalnızca konuşurken etkin
  kalır. Eksik olan parça eklendi: sistem sesli komut istemezse (`AVAudioSession.promptStyle == .none`, ör. telefon
  görüşmesi) yönlendirme susar. Bu her konum güncellemesinde yeniden okunur.
- Debug'daki araç önizleme paneline durak uyarısının ve batarya listesinin taklidi eklendi (`ImitatedStopAlert`).
  İçeriği ve düğmelerin işi gerçek koddur (`CarPlayPromptContent`, `CarPlayStopActions.perform`). Fixture'a
  `-onsarjJourneyScenario atCharger` senaryosu eklendi: aynı yolculuk, ilk şarj durağına varılmış.

**Dosyalar**
- Yeni:
  - `Packages/Features/Sources/NavigationFeature/NavigationDecision.swift`
  - `Packages/Features/Sources/CarPlayFeature/CarPlayStopPrompt.swift`
  - `Packages/Features/Sources/CarPlayFeature/CarPlayPromptContent.swift`
  - `Packages/Features/Sources/CarPlayFeature/CarPlayStopPrompter.swift`
  - `App/Scenes/CarPlayStopBridge.swift`
  - `App/DebugFixtures/CarPlayPreview/ImitatedStopAlert.swift`
  - Testler: `Packages/Features/Tests/FeaturesTests/NavigationDecisionTests.swift`,
    `Packages/Features/Tests/FeaturesTests/CarPlayStopPromptTests.swift`,
    `Packages/MapboxKit/Tests/MapboxKitTests/NavigationVoiceTests.swift`,
    `OnsarjUITests/CarPlayStopActionsTests.swift`
- Değişen:
  - `Packages/Features/Sources/CarPlayFeature/CarPlayInterface.swift`
  - `Packages/Features/Sources/CarPlayFeature/CarPlayMapTemplateHandler.swift`
  - `Packages/MapboxKit/Sources/NavigationEngine/NavigationSession.swift`
  - `App/Scenes/CarPlaySceneDelegate.swift`
  - `App/Composition/FixtureJourneySeed.swift`
  - `App/DebugFixtures/CarPlayPreview/CarPlayPreview.swift`
  - `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings` (14 yeni `carplay.*` anahtarı, tr/en)
- Dokunulmadı: `Onsarj.xcodeproj`, `Package.swift`, xcconfig, Info.plist. Adım 146'nın commit edilmemiş değişiklikleri
  ve üç backend belgesi korundu.

**Kararlar**
- `CarPlayFeature` `NavigationFeature`'ı import etmez (5.3). Karar tipleri `App/Scenes/CarPlayStopBridge.swift` içinde
  eşlenir; araç sahnesi ve Debug paneli aynı köprüyü kullanır.
- Mapbox'ın ses sentezleyicisi değiştirilmedi: kendi sentezleyicimiz uzaktaki sesin (Mapbox Voice) kullanımını
  bozardı. `promptStyle == .none` kontrolü oturumun sessiz kipiyle yapılır.
- Plan belgesi (onsarj CarPlay planı) bu kararlarla güncellendi: batarya listesi 4. adımda, misafir mesajı 5. adımda,
  telefona özgü öğeler araçta gösterilmez.

**Doğrulama**
- Birim testleri (iPhone 17, iOS 27):
  - `NavigationDecisionTests` 7 test ✓
  - `CarPlayStopPromptTests` 7 test ✓
  - `NavigationVoiceTests` 2 test ✓
- UI testi: `verify.sh ui CarPlayStopActionsTests` ✓. 3 test: araçtan "Şarja başla" telefondaki kartı "Şarj bitti"ye
  çevirir; araçtan "Şarj bitti" → %90 seçimi durağı kapatır; araçtan "Durağı atla" telefondaki kartı kapatır.
  `build 0:27 · ui 1:15 · toplam 1:43`.
- `verify.sh quick` ✓: lint, derleme, Core/Features/MapboxKit testleri.
  `lint 0:09 · build 0:26 · tests(Core) 0:15 · tests(Features) 1:06 · tests(MapboxKit) 0:44 · toplam 2:42`.
- Release derlemesi (`generic/platform=iOS Simulator`): ✓, hatasız. İkili dosyada `ImitatedStopAlert`, `onsarjJourneyScenario` ve `carplay.preview` geçmiyor (fixture ve Debug paneli Release'e girmiyor).
- Elle deneme (Debug paneli, iPhone 17): durağa varış → "Şarja başla" → "Şarj bitti" → batarya listesi; araç
  ekranında standart 800×480 ve geniş 1920×720, açık ve koyu tema.
- **Apple'ın gerçek şablonları denenemedi.** Xcode 27'de simülatör için CarPlay penceresi yok (Adım 138'deki durum
  aynı). UI testi Apple'ın uyarısını ve listesini süremez; yalnızca Debug panelindeki taklidi sürer. Uyarının
  çizimi, metin çeşidinin seçimi, 20 sn'lik süre, kaçırılan uyarı düğmesi, arka plandaki bildirim, düğme/topuz ile
  seçim ve radyoyla ses karışımı yalnızca araçta ya da CarPlay Simulator'da (USB'li iPhone) denenebilir.

**Bilinen eksikler**
- `promptStyle == .short` için ayrı, kısa yönlendirme metni yok; normal metin okunur.
- Numaralı ara duraklar (şarjsız) için araçta uyarı yok; telefonda da karar beklemiyorlar.
- Araçtaki ekran boyutları Debug panelinde taklit edildi; gerçek araç ekranlarında Adım 8'de denenecek.

**Sıradaki adım**
- CarPlay 5. adım: araçtan rota başlatma (arama, son hedefler, misafir mesajı).

---

## Adım 145 — Navigasyonda numaralı ara duraklar ve "Rotadan çıkar"
2026-12-26

**Ne yapıldı**
- Navigasyon haritasında SDK'nın ara durak beyaz daireleri kapatıldı (`showsIntermediateWaypoints = false`). Yerine
  stil katmanı çiziliyor (`NavigationStopLayer`, GeoJSON + sembol; CLAUDE.md 5.4): kullanıcının ara durakları numaralı
  beyaz daire (`NavigationStopNumberView`), planın şarj durakları plan haritasındaki yeşil şimşek (`ChargeStopMarkerView`).
  Hedef SDK'da kaldı, dokunulmuyor.
- Numara geçilmemiş ara duraklar arasındaki sıradır, "1" her zaman sıradaki ara duraktır. Geçilen durak haritadan
  kalkıyor; durakta beklerken o durak geçilmiş sayılıyor (`NavigationSession.firstUnpassedStopIndex`, `stopMarkers`).
  Kullanıcının eklediği şarj istasyonu ara duraktır ve numaralanıyor.
- Numaralı işarete dokununca alt şeritte durak kartı açılıyor (`RouteStopCard`): ad, adres, "1. durak · 360 km
  ileride", "Rotadan çıkar" ve "Vazgeç". Harita durağa odaklanıyor, kart kapanınca takibe dönüyor. Yer kartı ile durak
  kartı aynı anda açık olmuyor; durak bu arada geçilirse kart kapanıyor. Şarj durağına dokunmak bir şey yapmıyor.
- "Rotadan çıkar" yolda yeniden plan istiyor (`/replans`): `via` çıkarılan durak dışındaki geçilmemiş ara noktalar.
  Sonuç mevcut öneri kartına gidiyor, "Uygula" onay. Batarya tahmin edilemezse kart bataryayı soruyor; plan alınamazsa
  kart kapanıp "Yeni plan alınamadı" çıkıyor, plan değişmiyor (`NavigationScreenModel+Stops`).
- CarPlay aynı işaretleri görüyor (aynı `NavigationMap`), dokunuş verilmediği için işaretler orada dokunulmaz.

**Dosyalar**
- Eklenen: `Packages/MapboxKit/Sources/NavigationEngine/Stops/NavigationStopMarker.swift`,
  `.../Stops/NavigationStopLayer.swift`, `.../Stops/NavigationStopNumberView.swift`,
  `Packages/Features/Sources/NavigationFeature/NavigationScreenModel+Stops.swift`,
  `.../NavigationFeature/Components/RouteStopCard.swift`, `OnsarjUITests/NavigationRouteStopPresentationTests.swift`
- Değişen: `NavigationEngine/NavigationMap.swift`, `MapEngine/Route/RouteLayerSupport.swift` ve
  `MapEngine/Route/RouteBalloonView.swift` (yalnızca `package` erişimi), `NavigationScreen.swift`,
  `NavigationScreenModel.swift`, `NavigationScreenModel+Place.swift`, `NavigationScreenModel+Destination.swift`
  (`estimatedBatteryPercent` ortak oldu), `ReplanInput.swift` (`excluding`), `Localizable.xcstrings`
  (`navigation.routeStop.number`, `navigation.routeStop.remove`; `navigation.place.failed` açıklaması),
  `Docs/Backend/journeys.md`, `FeaturesTests/NavigationPlaceTests.swift`, `FeaturesTests/NavigationReplanTests.swift`,
  `MapboxKitTests/NavigationRequestTests.swift`
- Silinen: yok

**Kararlar**
- Numaralama, şarj duraklarının numarasız oluşu, kartın içeriği ve onayın öneri kartı olması proje sahibinin onayladığı
  plandır (2026-12-25).
- Son ara durak çıkarılınca `via` boş kalıyor ve alan gönderilmiyor (sözleşmedeki "boşsa gönderilmez" kuralı). Sözleşme
  `via` verilmezse ne olacağını yazmıyor; istemci "ara nokta yok" diye okuyor ("Buraya" da aynı varsayımla çalışıyor).
  Test sunucusunda denenemedi (kayıtlı hesap ve açık yolculuk gerekiyor). Backend'e soru `Docs/Backend/journeys.md`'de.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Core ✓, Features ✓ (58 test; yeni `Rotadan çıkar` testleri ve
  `remainingWaypointsExcluding`), MapboxKit ✓ (51 test; yeni `stopMarkers`). `lint 0:06 · build 0:17 · tests(Core) 0:06
  · tests(Features) 0:58 · tests(MapboxKit) 0:55 · toplam 2:22`.
- `verify.sh ui NavigationRouteStopPresentationTests` (iOS 27, iPhone 17): ✓. `build 0:12 · ui 1:25 · toplam 1:38`.
- iOS 18 (iPhone 16, iOS 18.5; `xcodebuild test-without-building`, aynı derleme): aynı test ✓ (182 sn); durak kartı
  iOS 27'dekiyle aynı.
- Görüntüler açık temada: uzaktan numaralı durak ve şarj durağı, durak kartı, öneri kartı.

**Bilinen eksikler**
- UI testi işareti ekran görüntüsünde arıyor: işaret stil katmanında olduğu için erişilebilirlik ağacında yok.
  VoiceOver kullanıcısı ara durağı haritadan seçemiyor; ayrı bir giriş (ör. alt menüden durak listesi) gerekirse karar
  ister.
- Aramadan yer seçilince harita, klavyenin kapladığı alanı da hesaba katarak odaklandığı için yer görünen alanın
  ortasında değil, biraz yukarıda kalıyor (önceden de böyleydi; bu adımda değişmedi).

**Sıradaki adım**
- Backend'in `via` gönderilmeyen `/replans` davranışını doğrulaması; gerekirse istemci `via: []` gönderir.

---

## Adım 144 — Ana sayfada kategori sonuçları haritada; klavye kapalı arama; plan sonrası aramanın kalkması
2026-12-25

**Ne yapıldı**
- Ana sayfada kategori (kategori kartı ya da aramadaki kategori) artık liste açmıyor, yerleri haritada pin ve adla
  gösteriyor. Görünüm navigasyondakiyle aynı. Arama haritanın görünen ortasında yapılıyor; kamera kullanıcıyı izliyorsa
  kullanıcının konumunda. Alt sayfa küçük kademeye iniyor, kamera sonuçları sığdırıyor. Butonların üstünde
  "Camiler ×" etiketi duruyor; boş sonuçta "Bu bölgede bulunamadı", hatada mesaj ve "Tekrar dene" gösteriyor.
- Pine dokununca mevcut yer kartı açılıyor; kart kapanınca pinler kalıyor. "×" aramayı kaldırıyor. "Yol tarifi al" ile
  Hedefler açılınca (rota önizlemesi gelince) arama kalkıyor. Eski "Yakındaki …" listesi (`CategoryPlacesView`,
  `CategoryPlacesModel`) ve metinleri silindi.
- Pin katmanı ortak oldu: `NavigationEngine/Places/*` → `MapEngine/Places/` (`MapPlace`, `MapPlaceLayer`,
  `MapPlaceMarkerView`); `MapView` `places: MapPlaces` alıyor, `MapCamera.show(_:)` noktaları sığdırıyor. Arama etiketi
  `DesignSystem/Components/MapSearchChip` oldu; navigasyon (`RouteSearchChip`) ve ana sayfa (`HomePlaceSearchChip`)
  yalnızca durum metinlerini veriyor.
- Ana sayfa araması klavye kapalı açılıyor (`focusesField: false`), alana dokununca açılıyor; navigasyondakiyle aynı.
- Navigasyonda yer kartından ("Uğra", "Buraya") gelen öneri "Uygula" ile kabul edilince yer araması (pinler ve etiket)
  kalkıyor (`isPlaceProposal`, `appliedPlacePlans`). Öneri reddedilirse ya da plan alınamazsa pinler kalıyor; sunucunun
  kendiliğinden önerdiği plan aramayı kaldırmıyor.
- `RootView` tip sınırını aştığı için ana harita bağları `App/Navigation/HomeMapScreen.swift`'e, `HomeMapView`'un
  genel başlatıcısı `HomeMapView+Init.swift`'e, önizlemeleri `HomeMapViewPreviews.swift`'e taşındı (davranış aynı).

**Dosyalar**
- Eklenen: `Packages/MapboxKit/Sources/MapEngine/MapView+Places.swift`, `.../MapEngine/Places/MapPlaces.swift`,
  `Packages/Core/Sources/DesignSystem/Components/MapSearchChip.swift`,
  `Packages/Features/Sources/HomeMapFeature/HomePlaceSearch.swift`, `.../HomeMapFeature/HomeMapView+Init.swift`,
  `.../HomeMapFeature/HomeMapViewPreviews.swift`, `.../HomeMapFeature/Components/HomePlaceSearchChip.swift`,
  `App/Navigation/HomeMapScreen.swift`, `OnsarjUITests/HomePlaceSearchPresentationTests.swift`
- Taşınan: `NavigationEngine/Places/NavigationMapPlace.swift` → `MapEngine/Places/MapPlace.swift`,
  `NavigationPlaceLayer.swift` → `MapPlaceLayer.swift`, `NavigationPlaceMarkerView.swift` → `MapPlaceMarkerView.swift`
- Değişen: `Packages/MapboxKit/Package.swift` (yalnızca `NavigationEngine` → `"MapEngine"`), `MapEngine/MapView.swift`,
  `MapEngine/MapCamera.swift`, `NavigationEngine/NavigationMap.swift`, `HomeMapFeature/HomeMapView.swift`,
  `NavigationFeature/NavigationScreen.swift`, `NavigationScreenModel.swift`, `NavigationScreenModel+Place.swift`,
  `NavigationScreenModel+Replan.swift`, `Components/RouteSearchChip.swift`, `SearchFeature/SearchView.swift` (açıklama),
  `App/RootView.swift`, `App/Navigation/AppRouter.swift`, `AppRouter+Search.swift`, `MapSheetContent.swift`,
  `Localizable.xcstrings`, `FeaturesTests/HomeShortcutAndCategoryTests.swift`, `FeaturesTests/NavigationPlaceTests.swift`,
  UI testleri: `SearchPresentationTests`, `NavigationPresentationTests` ve ana sayfa aramasına yazan testler
  (`MapStyle`, `NavigationTopBar`, `RouteDestinations`, `RoutePlan`, `SavedPlans`, `StopEdit`: yazmadan önce alana
  dokunuyor)
- Silinen: `PlaceDetailFeature/CategoryPlacesModel.swift`, `PlaceDetailFeature/CategoryPlacesView.swift`

**Kararlar**
- `Package.swift` iç bağımlılığı (`NavigationEngine` → `MapEngine`) Mehmet'in onayıyla (2026-12-25). Ortak katmanın
  Mapbox tipi taşıyan yüzeyi `package` erişimli; özellik modülleri görmüyor (5.3 kural 3).
- Ana sayfadaki kategori kartları da haritaya geçti, liste kaldırıldı (Mehmet: "liste açmasın, haritadan göstersin").
- Metin anahtarları: `navigation.search.clear/loading/offline/failed` → `mapSearch.*` (ortak); yeni
  `home.placeSearch.empty`; `placeCategory.*` silindi. Etiket kimlikleri `mapSearch`, `mapSearch.clear`, `mapSearch.retry`.
- Etiket ana sayfada butonların üstünde ayrı satırda: soldaki Mapbox bilgi düğmesi kapanmıyor (CLAUDE.md 7).
- Yeni uç nokta ya da DTO yok; `Docs/Backend` değişmedi.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Core ✓, Features ✓ (107 test; yeni `HomePlaceSearchTests`, `NavigationPlaceTests`
  ek testleri), MapboxKit ✓ (51 test). Son koşu: `lint 0:04 · build 0:09 · tests(Features) 0:18 · toplam 0:31`.
- `verify.sh ui HomePlaceSearchPresentationTests SearchPresentationTests
  NavigationPresentationTests/testSearchCategoryShowsResultsOnMap SavedPlansPresentationTests RoutePlanPresentationTests`
  (iOS 27, iPhone 17): 21/21 ✓, atlanan yok. `build 0:09 · ui 11:52 · toplam 12:01`.
- iOS 18 (iPhone 16, 18.5): `HomePlaceSearchPresentationTests/testCategoryCardShowsPlacesOnMap` ✓, tek ekran görüntüsü;
  pinler, etiket ve bilgi düğmesi iOS 27'dekiyle aynı.

**Bilinen eksikler**
- Ana sayfada "Bu alanda ara" düğmesi yok: arama, kategori seçildiği andaki görünen bölgede yapılıyor.
- Pin dokunuşu UI testinde iPhone 17'de etiketin ekran konumuna dokunularak yapılıyor (pinler erişilebilirlik öğesi
  değil, stil katmanı).
- Navigasyonda "Uygula" sonrası aramanın kalkması birim testiyle (öneri kaynağı, red, uygulanamama) ve kodla korunuyor;
  başarılı uygulama Mapbox oturumunu yeniden başlattığı için birim testte değil, cihazda görülür.

**Sıradaki adım**
- Mehmet'in denemesi; commit/push onayı. Ardından numaralı ara duraklar (ayrı iş).

## Adım 143 — Kaydedilenler: kesik yer kartı ve plan sekmeleri
2026-12-25

**Ne yapıldı**
- Kayıtlı yer kartları daraldı: her kart kaydırma alanının 4/11'i (önceden 4/9). Kenar boşluğuyla iki kart tam,
  üçüncünün yarısından biraz fazlası görünür; kesik kart satırın kaydığını belli eder. Oran ekran genişliğine göre
  çalışır, SE'de de aynı etki olur. Yalnızca ev ve iş varsa (iki kart) kesik kart çıkmaz.
- "Kayıtlı planlar" ve "Son planlar" alt alta duran iki bölüm yerine tek sekme denetimiyle seçilir. Başlıkları kalktı,
  sekme başlık görevini görür. Açılışta "Kayıtlı planlar" seçilidir, seçim saklanmaz. İki liste ekran açılınca birlikte
  yüklenir; yükleniyor, boş ve hata durumları her sekmede önceki gibidir.
- Sekme mevcut `SegmentedControl` ile çizilir. Bileşene isteğe bağlı simge (`Segment(_, title:, icon:)`) ve biçim
  (`style: .rounded` varsayılan, `.capsule`) eklendi. Varsayılan değişmedi; Ayarlar ve Plan seçeneklerindeki kullanımlar
  aynı görünür.
- Yeni simge adı `AppIcon.savedPlansTab` (Tabler `heart`); "Son planlar" sekmesi `AppIcon.history`.

**Dosyalar**
- Değişen: `Packages/Core/Sources/DesignSystem/Components/SegmentedControl.swift`,
  `Packages/Core/Sources/DesignSystem/AppIcon.swift`,
  `Packages/Features/Sources/SavedPlacesFeature/SavedItemsView.swift`,
  `Packages/Features/Sources/SavedPlacesFeature/SavedPlacesSection.swift`,
  `Packages/Features/Sources/SavedPlacesFeature/SavedPlansSection.swift`,
  `Packages/Features/Sources/SavedPlacesFeature/RecentPlansSection.swift`,
  `Packages/Features/Sources/SavedPlacesFeature/Components/SavedSectionTitle.swift` (yalnızca açıklama),
  `OnsarjUITests/SavedPlansPresentationTests.swift`

**Kararlar**
- Sekme metinleri mevcut `saved.plans.title` ("Kayıtlı planlar") ve `saved.recent.title` ("Son planlar");
  `Localizable.xcstrings` değişmedi. Görseldeki "Kaydedilen planlar" yerine mevcut ad korundu.
- Kayıtlı planlar sekmesinde kalp simgesi görseldeki gibi kullanıldı. **Açık:** uygulamada kalp istasyon favorisi
  anlamında, Kaydedilenler'in kendi simgesi yer imi. Proje sahibi yer imi derse yalnızca `AppIcon.savedPlansTab`'ın
  kaynağı değişir (`bookmarks`).
- Renk token'ı eklenmedi: zemin `backgroundCard`, seçili parça `actionPrimary` / `onActionPrimary`.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Core ✓ (84 test), Features ✓ (14 test). Süre: `lint 0:04 · build 0:09 ·
  tests(Core) 0:07 · tests(Features) 0:36 · toplam 0:56`. Kart oranı değiştikten sonraki ikinci koşuda lint, başka bir
  işin commit edilmemiş `Packages/Features/Tests/FeaturesTests/TempTopBarSnapshotTests.swift` dosyası yüzünden kaldı;
  bu adımın dosyalarında lint hatası yok, derleme ✓ (`build 0:13`).
- `verify.sh ui SavedPlansPresentationTests` (iOS 27, iPhone 17): 3 test ✓, `build 0:12 · ui 3:32 · toplam 3:44`.
  Yeni `testPlaceRowAndPlanTabs` üç yer kaydeder, üçüncü kartın kenarda kesik olduğunu, sekme geçişini ve görünen listeyi
  denetler; son kart oranıyla tek başına yeniden koşuldu ✓ (`build 0:10 · ui 1:09 · toplam 1:20`).
- Açık ve koyu temada iki sekmenin ekran görüntüsü alındı. Koyu tema: simülatör koyuya alınıp yeniden başlatıldı,
  `verify.sh ui SavedPlansPresentationTests/testPlaceRowAndPlanTabs` ✓ (`build 0:28 · ui 1:18 · toplam 1:47`), sonra
  açığa döndürüldü. Seçili sekme koyuda beyaz zemin, koyu yazı.
- iOS 18 (iPhone 16, iOS 18.5): aynı test, aynı derlemeyle `xcodebuild test-without-building` ✓ (54 sn); tek ekran
  görüntüsünde kesik kart ve sekme iOS 27 ile aynı.

**Bilinen eksikler**
- Commit edilmedi.
- Simge kararı (kalp / yer imi) proje sahibine sorulacak; şimdilik görseldeki kalp.

**Sıradaki adım**
- TestFlight sürümü (ayrı iş).

---

## Adım 142 — Ana sayfa arama alanı ve kategori kartları: kapsül köşe
2026-12-25

**Ne yapıldı**
- Ana sayfa alt sayfasındaki arama alanı (`MapSearchBar`) `Radius.field` köşeli dikdörtgen yerine kapsül çizildi:
  köşe yarıçapı yüksekliğin yarısı. Yeni arama ekranındaki kapsül alan (`SearchTopBar`, `isCapsule`) da aynı kuralla
  çizilir, iki alanın köşesi artık aynı. Yazı büyüyüp alan uzasa da kenarlar tam yuvarlak kalır.
- Yükseklik, renk, boşluk ve "Kayıtlı planlar" dairesi değişmedi (istenen yalnızca köşe).
- Arama alanının altındaki kategori kartları (`CategoryChip`): köşe `Radius.chip` yerine kapsül; simge ve yazı rengi
  `textSecondary` yerine bir kademe koyu `textSecondaryStrong` (yeni token yok); sağ dolgu `Spacing.md`, sol dolgu
  `Spacing.md - iconSideBearing` (1 pt, yazıyla ölçeklenir). Proje sahibi iki yanın göze eşit olmasını istediği
  için 4 pt ızgarasından bilinçli sapma; gerekçe kodda. Ölçüm (iPhone 17, varsayılan yazı): simge çizgisinden sol
  kenara / yazının sonundan sağ kenara Kafeler 12,3 / 12,7 pt, Camiler 12,3 / 12,3 pt, Restoranlar 14 / 12,7 pt
  (çatal-bıçak simgesi dar çizildiği için). Kartlar zaten içeriği kadar geniş.
- `CategoryChip` ortak bileşen olduğundan aynı görünüm eski arama sayfasındaki "Kayıtlı yerler" çiplerine
  (`SavedPlacesChips`) de yansır.

**Dosyalar**
- Değişen: `Packages/Features/Sources/HomeMapFeature/Components/MapSearchBar.swift`,
  `Packages/Core/Sources/DesignSystem/Components/CategoryChip.swift`

**Kararlar**
- Yeni token açılmadı; kapsül şekli SwiftUI'nin `Capsule`'üdür, arama ekranındaki `fieldHeight / 2` ile aynı sonucu verir.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Features testleri ✓ (24 test). Süre: `lint 0:04 · build 0:09 · tests(Features) 0:28 · toplam 0:42`.
- Kartlar için `verify.sh quick` (son hali): `lint 0:04 · build 0:15 · tests(Core) 0:04 · toplam 0:23`.
- `verify.sh ui SearchPresentationTests` ✓ (`CategoryChip` kullanan arama ekranı): `build 0:19 · ui 3:03 · toplam 3:23`.
- Ana sayfa iPhone 17 (iOS 27) simülatöründe açık ve koyu temada görüntülendi.

**Bilinen eksikler**
- Yok.

**Sıradaki adım**
- TestFlight için yeni sürüm (ayrı iş).

---

## Adım 141 — Navigasyonda küçük yön kartı ve hız göstergesi
2026-12-25

**Ne yapıldı**
- Üstteki geniş manevra bandı, sol üstte küçük bir yön kartına döndü: ok ve manevraya kalan mesafe, altında yalnızca
  girilecek yolun kısa adı ya da numarası ("3150. Sok.", "Akçam Cad.", "O-4"). Talimat cümlesi kartta yazılmaz,
  VoiceOver onu okur. Adsız yolda kart yalnızca ok ve mesafedir. Kart en çok 240 pt genişler, hız göstergesine doğru
  büyümez; sığmayan uzun adın sondaki kelimeleri atılır, kelime bölünmez. Zemin bugünkü bulanık malzemedir.
- Yol adı kısaltması `NavigationEngine`'de (`RoadNameAbbreviation`): sokak/sokağı → Sok., cadde/caddesi → Cad.,
  bulvar → Bul., mahalle → Mah., meydan → Mey.; ad yoksa yol numarası (SDK'nın sıradaki adımının `names`/`codes`).
- Kartın altında, gerektiğinde ince bir çizgi ve ikonlu tek satır ek bilgi (`NavigationManeuver.Note`), öncelik
  sırasıyla: dönel kavşak çıkışı ("Dönel kavşakta 2. çıkış", `exitIndex`), varışta hedefin yanı ("Hedef sağda"),
  iki manevra 18 sn'den yakınsa ikincinin oku ve "Hemen ardından" (`followOnStep`; Mapbox'ın kendi arayüzündeki
  eşik). Hiçbiri yoksa satır görünmez. Büyük yazıda satır ikinci satıra geçer, çıkış numarası kesilmez.
- Sağ üstte hız göstergesi: üstte aracın hızı, altında ona hafifçe binen yolun hız sınırı (km/sa). Normal hızda yön
  kartıyla aynı yarı saydam, bulanık zemin ve yazı rengi; sınır aşılınca hemen kırmızı zemin, beyaz yazı (ses ve
  tolerans yok); sınır dairesi beyaz zeminde koyu sayı. Sınır dairesinin hız dairesi altında kalan payı oyulur,
  böylece yarı saydam zeminin arkasında beyaz şerit görünmez. İki açık daire ayrılsın diye hız dairesi sınır
  dairesinin üstüne yumuşak bir gölge düşürür (`speedOverlapShadow`, sınır dairesinin içine kırpılı). Araç dururken
  "0"; hız ölçülemezse hız dairesi, sınır bilinmezse sınır dairesi görünmez (tahmin edilmez). Üç haneli sayılar bir
  kademe küçük yazılır. Hız SDK'nın ham konumundan (`location.speed`, eksi değer = geçersiz), sınır
  `MapMatchingState.speedLimit`'ten gelir; mil/sa sınırı km/sa'ya çevrilir.

**Dosyalar**
- Eklenen: `NavigationEngine/NavigationSpeed.swift`, `NavigationEngine/RoadNameAbbreviation.swift`,
  `NavigationFeature/Components/NavigationTopBar.swift`, `NavigationFeature/Components/SpeedIndicator.swift`,
  `MapboxKitTests/NavigationSpeedTests.swift`, `MapboxKitTests/ManeuverNoteTests.swift`,
  `OnsarjUITests/NavigationTopBarPresentationTests.swift`
- Değişen: `NavigationEngine/NavigationStatus.swift` (`speed`; `NavigationManeuver.roadName`, `note`),
  `NavigationEngine/ManeuverMapper.swift`, `NavigationEngine/NavigationTracker.swift`,
  `NavigationEngine/NavigationSession.swift`, `NavigationFeature/Components/ManeuverBanner.swift`,
  `NavigationFeature/NavigationScreen.swift`, `DesignSystem/SemanticColors.swift` (`speedLimitSurface`,
  `onSpeedLimit`, `speedOverLimit`, `onSpeedOverLimit`, `speedOverlapShadow`),
  `DesignSystem/Typography.swift` (`numericLargeCompact`), `Localizable.xcstrings` (`navigation.speed.*`,
  `navigation.maneuver.note.*`)

**Kararlar**
- Koordinatör aracılığıyla proje sahibinin kararları (2026-12-25): aşımda renk hemen değişir, ses ve tolerans yok;
  dururken "0", ölçülemezse gizli; sınır bilinmezse gizli, tahmin yok; yalnızca telefon (CarPlay şimdilik yok);
  birim her zaman km/sa; kart zemini bulanık malzeme (mavi değil); şeritler bu sürümde yok. Mehmet v3 tasarımını
  onayladı (2026-12-25). Normal hız rengi önce mavi, sonra antrasit denendi; Mehmet son olarak yön kartıyla aynı
  bulanık zemini istedi (2026-12-25).

**Doğrulama**
- `verify.sh quick`: geçti. `lint 0:03 · build 0:22 · tests(Core) 0:06 · tests(Features) 0:21 · toplam 0:53`;
  MapboxKit birim testleri (23 test, 5 grup) önceki koşuda geçti.
- `verify.sh ui NavigationTopBarPresentationTests` (iOS 27, iPhone 17): geçti, `build 0:22 · ui 0:46 · toplam 1:09`.
  Kart sol kenar boşluğundan başlıyor, en çok 240 pt; gösterge sağ kenarda; ikisi üstten hizalı, binmiyor.
- iOS 18 denetimi (iPhone 16, iOS 18.5; `xcodebuild test-without-building`, aynı derleme): aynı test geçti, ekran
  görüntüsü iOS 27 ile aynı.
- SE / Pro Max × Large / xxxLarge matrisi ImageRenderer görüntüleriyle açık ve koyu temada kontrol edildi. Bulanık
  zemin gerçek haritada iki temada (UI testi, koyu tema simülatör yeniden başlatılarak) görüldü; iki dairenin birlikte
  hali örnek veriyle gerçek harita görüntüsünün üstünde çizildi.

**Bilinen eksikler**
- Türkiye'de hız sınırı verisinin kapsamı ve ek bilgi satırının (kavşak çıkışı, hemen ardından) yolda gerçekten
  çıktığı gerçek sürüşte görülmedi; simülasyonda sınır verisi gelmedi.
- CarPlay'de kısa ad ve hız göstergesi yok (kapsam dışı bırakıldı).

**Sıradaki adım**
- Commit/push onayı. Ardından gerçek sürüşte hız sınırı ve ek bilgi satırının denetimi.

---

## Adım 140 — Yeni arama başlangıç ekranı (ana sayfa ve navigasyon) ve "Son arananlar"
2026-12-25

**Ne yapıldı**
- Arama alanı boşkenki düzen baştan yapıldı ve ana sayfa ile navigasyonda aynı (`SearchStartSections`): kapsül arama
  alanı (46 pt → 52 pt, yazıyla büyür; kapat düğmesi aynı yükseklikte), kayıtlı yer kapsülleri (simge dairesi + ad;
  boşsa soluk "Ev ekle" / "İş ekle"), "Kategoriler" başlığı ve 4×2 yuvarlak köşeli kart ızgarası (Cami, Restoran,
  Kafe, Market, Eczane, ATM, Otel, Akaryakıt; ince çizgili Tabler simgeleri), "Son arananlar" başlığı ve kategori
  kartlarının zemininde tek yuvarlak kap. Başlık ile içerik arası iki bölümde de aynı bileşenden `Spacing.lg`.
- "Akaryakıt" kartı alana "Akaryakıt" yazar, normal öneriler gelir (backend'de yakıt kategorisi yok, B-42a).
  Diğer kartlar ana sayfada yakındaki yerler listesini, navigasyonda rotanın önündeki yerleri haritada açar.
- "Son arananlar" satırı: istasyonda ağ logosu (iki temada beyaz daire; logo yoksa şimşek), yerde iğne; altında
  istasyonda güç şimşekleri, ardından kuş uçuşu uzaklık • adres. Basılı tutunca "Sil". Liste sayfayla kayar.
- Geçmiş artık doluyor: aramada seçilen yer (ad, adres, konum) ve aramadan ya da haritadan detayı açılan istasyon
  (ad, ağ, konum, adres, logo, güç) yazılır; aynı hedef tekrar etmez, en yenisi üstte, en çok 20 kayıt. Geçmişten
  seçilen yer kayıttaki konumla, ağ isteği olmadan açılır. Ev/İş kaydederken seçilen yer yazılmaz. Çıkış ve hesap
  silmede geçmiş silinir. Önceden istasyon yalnızca geçmişten seçilince yazıldığı için liste hep boş kalıyordu.
- Navigasyondaki eski sekmeli düzen (Kayıtlı yerler kartları, Kategoriler/Geçmiş sekmeleri, yuvarlak ızgara) ve
  `SegmentedControl`'e eklenen `raised` görünümü kaldırıldı. Navigasyonda klavye kendiliğinden açılmaz (değişmedi).

**Dosyalar**
- Eklenen: `SearchFeature/SearchStartSections.swift`, `SearchFeature/SearchView+Text.swift`,
  `SearchFeature/Components/SearchCategoryTiles.swift`, `SearchFeature/Components/SearchRecentRowView.swift`,
  `SearchFeature/Components/SearchSavedPlaceCapsules.swift`,
  `OnsarjDomain/Models/SearchHistoryEntry+Sources.swift` (geçmiş kaydının tek kurulduğu yer),
  `DesignSystem/Components/NetworkLogo.swift` (StationDetailFeature'dan taşındı, açık oldu),
  `App/Navigation/AppRouter+Search.swift`, `Media.xcassets/Tabler/` altında `tabler-gas-station` ve 8 ince
  (`-thin`, çizgi 1.5) simge
- Değişen: `OnsarjDomain/Models/SearchHistoryEntry.swift` (`place` hedefi; isteğe bağlı konum, adres, logo, güç),
  `OnsarjDomain/Protocols/SearchHistoryStoring.swift` (`removeAll()`),
  `PlaceService/UserDefaultsSearchHistoryStore.swift` (yeni alanlar, yer kaydı, `removeAll()`/`clear()`),
  `SearchFeature/SearchView.swift`, `SearchModel.swift`, `SearchResults.swift`, `Components/SearchTopBar.swift`,
  `Components/SavedPlacesChips.swift`, `Components/PreviewSearchSources.swift`,
  `StationDetailFeature/StationDetailModel.swift`, `StationDetailSources.swift` (`history`),
  `DesignSystem/AppIcon.swift`, `DesignSystem/SemanticColors.swift` (`backgroundCardStrong`, `textSecondaryStrong`,
  `logoSurface`), `Localizable.xcstrings`, `App/Composition/AppDependencies.swift`
  (`-onsarjResetSearchHistory` fixture argümanı), `App/RootView.swift`, `App/Navigation/AppRouter.swift`,
  `App/Navigation/DrivePresenter.swift`, `HomeMapFeature/HomeMapView.swift`, `Docs/Backend/backend-talepleri-2026-12-25.md`
  (B-44), testler (`SearchModelTests`, `StationDetailModelTests`, `StationUserDataFakes`, `FakeSearch`,
  `SearchSourcesTests`, `SearchPresentationTests`, `NavigationPresentationTests`)
- Silinen: `StationDetailFeature/Components/NetworkLogo.swift` (taşındı); bu adımda eklenip kaldırılanlar:
  `SearchCategoryGrid`/`SearchStartGrid`, `SearchSavedPlaceTiles`, `SearchStartTab`

**Kararlar**
- K-29'a ek (proje sahibinin kararı, 2026-12-25): aramada seçilen yerler "Son arananlar" için cihazda saklanır (en
  çok 20, silinebilir, çıkış/hesap silmede temizlenir). Mapbox şartları (Product Terms 1.9(v), 2.7.2; Search Box
  "kalıcı saklama yok") bunu yasaklıyor; proje sahibine iletildi, kararını verdi. Geocoding v6 `permanent=true` ilgi
  noktası döndürmediği için çözüm değil. Proje sahibi şartlara kendisi baktı ve Mapbox'tan izin alınmasına gerek
  olmadığına karar verdi (2026-12-25); saklama bu haliyle kalır, B-44 kapatıldı. CLAUDE.md K-29 satırına eklenecek
  not metni proje sahibine soruluyor; CLAUDE.md değiştirilmedi.
- Haritadan açılan istasyonlar da geçmişe yazılır (koordinatör, 2026-12-25).

**Doğrulama**
- `verify.sh quick`: geçti. `lint 0:04 · build 0:20 · tests(Core) 0:05 · toplam 0:29` (son koşu); Domain, Features,
  Services birim testleri önceki koşularda geçti.
- `verify.sh ui` (iOS 27, iPhone 17): `SearchPresentationTests` (tümü), `NavigationPresentationTests/
  testSearchCategoryShowsResultsOnMap`, `testSearchOpensPlaceCard`: geçti (`build 0:09 · ui 4:05 · toplam 4:15`);
  `testStartFilledDesign` ve navigasyon kategori testi koyu temada da geçti.
- iOS 18 denetimi (iPhone 16, iOS 18.5; `xcodebuild test-without-building`, aynı derleme): `testStartFilledDesign`,
  `testSearchOpensPlaceCard`, `testSearchCategoryShowsResultsOnMap` geçti (3/3); ekran görüntüleri iOS 27 ile aynı.
- Navigasyondaki arama ana sayfayla aynı ölçüldü: alan 156 px = 52 pt, başlıktan içeriğe 99 px / 96 px.
- Ölçüm (açık tema, 3x görüntü): arama alanı 156 px = 52 pt. Başlık yazısının üstünden içeriğe "Kategoriler" 99 px,
  "Son arananlar" 96 px (1 pt fark harf biçiminden: K ve S); kodda iki bölümde de aynı `Spacing.lg`.

**Bilinen eksikler**
- Yok.

**Sıradaki adım**
- Mehmet tasarımı onayladı (2026-12-25); commit/push onayı bekleniyor. Ardından Kaydedilenler ekranı.

---

## Adım 139 — Navigasyonda rota üzerindeki yerleri haritada gösterme (1-4. aşama)
2026-12-25

**Ne yapıldı**
- Navigasyondaki arama sayfasında, arama alanı boşken "Rota üzerinde ara" başlığıyla yer türleri (restoran, kafe,
  cami, market, eczane, ATM, otel) çıkar. Tür seçilince sayfa kapanır ve sonuçlar beyaz liste yerine haritada,
  rotanın önünde pin olarak görünür (Mehmet'in Google/Yandex örneği; 5.4'e uygun: GeoJSON kaynağı + sembol katmanı).
- Arama aracın 2 km önündeki rota noktası çevresinde yapılır (`GET /places/categories/{category}`, tek istek).
  Sonuçlar rotaya izdüşürülür: aracın gerisinde kalanlar elenir, rotaya 300 m'den yakın olanlar öne çıkar; rotada hiç
  yoksa yakındakiler soluk gösterilir ve şeritte "Rotada yok, yakındakiler" yazar. Kamera öne çıkan sonuçları ve
  aracı ekrana sığdırır (kuzey yukarı, eğimsiz); X aramayı kaldırıp takibe döner.
- Haritanın altında arama şeridi: tür simgesi ve adı, durum ("Aranıyor", "Rotanın önünde bulunamadı", "Bağlantı
  yok", "Arama yapılamadı" + "Tekrar dene") ve X. Harita hiçbir durumda sessizce boş kalmaz.
- Pine dokununca mevcut yer kartı açılır; ek olarak "1,3 km ileride · Sağda", "Rotadan 450 m uzakta" ya da "Geride
  kaldı", puan ve açık/kapalı (`GET /places/details`, yalnızca kart açılınca, yer başına bir kez). Sağ/sol yalnızca
  geometrik ipucudur, "girilebilir" iddiası taşımaz.
- Navigasyon oturumu rotanın şeklini (`routeShape`) açar; kamera kontrolüne `show(_:)` (noktaları sığdır) eklendi.
  Sığdırmada takip kamerasının büyük dolgusu hesaba katılıyordu ve toplam pay ekranı aşınca kamera hiç
  kıpırdamıyordu (açık temadaki koşuda yakalandı); dolgu sıfırlanarak hesaplanıyor, hesap başarısızsa takip
  bırakılmıyor.
- Backend talebi B-42 yazıldı: yakıt türü (`fuel`) ve rota üzerinde arama uç noktası (`/journeys/{id}/places-ahead`).

**Dosyalar**
- Eklenen: `Packages/Features/Sources/NavigationFeature/PlaceSearch/RouteGeometry.swift`, `RoutePlaceRanking.swift`,
  `RoutePlaceSearch.swift`, `NavigationFeature/Components/RouteSearchChip.swift`, `Components/PlaceSummaryRow.swift`,
  `Packages/Features/Sources/SearchFeature/Components/SearchCategoryChips.swift`,
  `Packages/MapboxKit/Sources/NavigationEngine/Places/NavigationMapPlace.swift`, `NavigationPlaceLayer.swift`,
  `NavigationPlaceMarkerView.swift`, `NavigationEngine/NavigationMapContainer+Camera.swift` (kamera uzantısı
  `NavigationMap.swift`'ten ayrıldı), `Packages/MapboxKit/Sources/MapEngine/PlaceCategory+Presentation.swift`,
  `Packages/Features/Tests/FeaturesTests/NavigationPlaceSearchTests.swift`,
  `Docs/Backend/backend-talebi-B-42-rota-uzerinde-arama.md`
- Değişen: `NavigationEngine/NavigationSession.swift`, `NavigationMap.swift`, `NavigationCameraControl.swift`,
  `NavigationFeature/NavigationScreen.swift`, `NavigationMenuItem.swift`, `Components/PlaceActionCard.swift`,
  `SearchFeature/SearchView.swift`, `HomeMapFeature/Components/CategoryChipStrip.swift`,
  `DesignSystem/SemanticColors.swift`, `Localization/Resources/Localizable.xcstrings`,
  `App/Navigation/DrivePresenter.swift`, `MapboxKitTests/NavigationCameraControlTests.swift`,
  `OnsarjUITests/NavigationPresentationTests.swift`
- Silinen: `Packages/Features/Sources/HomeMapFeature/PlaceCategory+Presentation.swift` (MapEngine'e taşındı)

**Kararlar**
- Yer türlerinin simge ve adı (`PlaceCategory+Presentation`) `HomeMapFeature`'dan `MapEngine`'e taşındı; ana sayfa,
  arama ve navigasyon aynı tabloyu kullanır (özellikler birbirini import etmez). Onay bekliyor.
- Yeni renk token'ları: `mapSearchResultFill` (violet600), `onMapSearchResult` (beyaz), `mapLabelText` (gray950); iki
  temada aynı, çünkü pinler harita üstünde beyaz kenarlı ve etiket beyaz kapsül.
- 5. ve 6. aşama (`fuel` türü, B-42b model/protokol) backend yanıtına ve Mehmet'in `OnsarjDomain` onayına bağlı;
  başlanmadı (koordinatör).

**Doğrulama**
- `verify.sh quick`: geçti. `lint 0:13 · build 0:15 · tests(Features) 0:22 · tests(MapboxKit) 0:16 · toplam 1:07`
  (önceki tam koşu: Features 100 test, MapboxKit 43 test geçti).
- `verify.sh ui NavigationPresentationTests/testSearchCategoryShowsResultsOnMap` (iOS 27, iPhone 17): açık ve koyu
  temada geçti. `build 0:21 · ui 0:58 · toplam 1:23`. iOS 18 denetimi yapılmadı (runtime kurulu değil).

**Bilinen eksikler**
- Arama tek noktadan; backend varsayılanı 15 sonuç (protokolde `limit` yok, 25 için Domain değişikliği gerekir).
  Önde birden çok noktadan aramak nokta başına bir istek demek (ör. 3 nokta = 3 istek).
- Yere varış süresi ("4 dk") yok; yakıt fiyatı ve yorum sayısı API'de yok.
- Marka adıyla arama ("shell") ve yakıt türü B-42'ye bağlı.
- Araç ilerledikçe pinlerin vurgusu yeniden hesaplanmıyor (arama anındaki konuma göre).
- Ana sayfadaki kategori listesi hâlâ beyaz liste (bu görevin kapsamı navigasyon).
- B-42 belgesine `Docs/Backend/README.md`'den bağlantı onaydan sonra eklenecek.

**Sıradaki adım**
- Backend B-42'ye yanıt verince 5-6. aşama: `fuel` türü ve rota üzerinde arama uç noktası.

---

## Adım 138 — CarPlay 3. adım: navigasyonu araç ekranına yansıtma
2026-12-25

**Ne yapıldı**
- Apple CarPlay navigasyon yetkisini hesaba tanımladı (2026-12-25). Mehmet App ID'de yetkiyi açtı; `Config/App.xcconfig`'te
  "yalnızca simülatör" koşulu kalktı (Mehmet'in izni). Cihaz derlemesi imzalanıyor; imzada ve Xcode'un yenilediği
  profilde `com.apple.developer.carplay-maps` var. Apple'ın koşulları (pencerede yalnızca harita, yönlendirme
  `CPManeuver` ile, başka CarPlay yetkisiyle birleşmez) plan ve kodla karşılaştırıldı, uyumlu.
- Telefonda başlayan navigasyon araçta: tek navigasyon oturumu dinlenir (`CarPlayGuidance`). Rota hesaplanırken yolculuk
  "yükleniyor" bekler; manevra kartı yalnızca dönüş değişince yenilenir; kalan süre ve mesafe yalnızca görünen değer
  değişince gönderilir (`CarPlayTravelEstimate`); şarj durağında yolculuk bekler, varışta biter; yolda plan değişince
  yenilenir; rota alınamazsa kapanır. Kalan süre telefondaki alt şeritle aynıdır (kalan şarj süreleri dahil,
  `NavigationScreenModel.remainingTime`). Dönüş türlerinin Apple karşılığı (`maneuverType`) gösterge ekranı içindir.
- Navigasyon sürerken araç penceresi navigasyon haritasına geçer (rota, konum göstergesi, takip kamerası;
  `NavigationMap(ornaments: .mapOnly)`); harita düğmeleri, kaydırma ve iki parmak hareketi navigasyon kamerasını
  yönetir (`NavigationCameraControl.pan`). Navigasyon bitince istasyon haritası kullanıcının konumuna döner.
- Gezinme çubuğunda "Bitir": onaydan sonra telefondaki yolculuk da biter. Araç kendi navigasyonunu başlatırsa bizimki
  hemen durur, yolculuk silinmez (telefonda sürdürülebilir; koordinatör onayı). Uygulama arka plandayken manevralar
  araçta bildirim olarak çıkar. Bunun için `DriveCoordinator` `AppDependencies`'e taşındı (iki sahne aynı örnek).
- Dönüş simgeleri tablosu `ManeuverBanner`'dan `NavigationEngine/NavigationManeuverIcon.swift`'e taşındı; telefon ve
  araç aynı tabloyu kullanır (NavigationEngine → DesignSystem bağımlılığı, Mehmet'in izni).
- Debug önizlemesi artık telefon uygulamasının üstünde küçük, sürüklenebilir, küçültülebilir bir panel; ayrı pencerede
  durduğu için tam ekran navigasyonun da üstünde kalır. Manevra kartı, tahmin ve "Bitir" taklittir.

**Dosyalar**
- Eklenen: `Packages/Features/Sources/CarPlayFeature/CarPlayGuidance.swift`, `CarPlayGuidanceState.swift`,
  `CarPlayTravelEstimate.swift`, `CarPlayManeuverType.swift`,
  `Packages/MapboxKit/Sources/NavigationEngine/NavigationManeuverIcon.swift`,
  `App/DebugFixtures/CarPlayPreview/CarPlayPreviewWindow.swift`, `Packages/Features/Tests/FeaturesTests/CarPlayGuidanceTests.swift`
- Değişen: `Config/App.xcconfig`, `Packages/MapboxKit/Package.swift` (NavigationEngine → DesignSystem),
  `NavigationEngine/NavigationMap.swift`, `NavigationEngine/NavigationCameraControl.swift`, `MapEngine/MapCamera.swift`
  (`panFraction` public), `CarPlayKit/CarPlayMapModel.swift`, `CarPlayKit/CarPlayMapView.swift`,
  `CarPlayFeature/CarPlayInterface.swift`, `CarPlayMapScreen.swift`, `CarPlayMapTemplateHandler.swift`,
  `CarPlayButtonImage.swift`, `NavigationFeature/Components/ManeuverBanner.swift`,
  `NavigationFeature/NavigationScreenModel.swift` (`end`, `close`, `remainingTime` public),
  `App/Composition/AppDependencies.swift`, `App/RootView.swift`, `App/Scenes/CarPlaySceneDelegate.swift`,
  `App/OnsarjApp.swift`, `App/DebugFixtures/CarPlayPreview/CarPlayPreview.swift`,
  `Packages/MapboxKit/Tests/MapboxKitTests/NavigationCameraControlTests.swift`

**Kararlar**
- Aracın kendi navigasyonu başlarsa yolculuk iptal edilmez, telefonda yarıda kalır (koordinatör, Mehmet'in planına göre).
- Sıradaki dönüşe kalan süre SDK'dan alınmıyor; manevra kartı yalnızca mesafeyi gösterir.
- 4. adımda durak eylemleri pencereye çizilmeyecek, Apple'ın uyarı/liste şablonlarıyla verilecek (Apple koşulu).
- Yeni metin eklenmedi; "Bitir" onayı telefondaki `navigation.end.*` metinlerini kullanır.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Features 49 test ✓, MapboxKit 43 test ✓.
  `lint 0:03 · build 0:17 · tests(Features) 0:32 · tests(MapboxKit) 0:22 · toplam 1:15`
- Simülatör (iPhone 17, iOS 27, fixture backend, simüle konum): Antalya → Gaziantep navigasyonu başlatıldı; araç
  panelinde rota, manevra kartı ve telefonla aynı varış/kalan süre; açık ve koyu tema; paneldeki "Bitir" telefondaki
  navigasyonu da kapattı. İki harita ölçümü (simülatör, 12 sn örnek): navigasyon sürerken panel kapalı ~%30 CPU,
  ~975 MB; panel açık ~%38 CPU, ~1.070 MB (ikinci harita ≈ +8 puan CPU, +95 MB bellek). Gerçek cihazda ölçülmeli.
- Cihaz derlemesi (Debug, `generic/platform=iOS`) imzalandı, yetki imzada ve profilde.

**Bilinen eksikler**
- Gerçek CarPlay ekranında deneme Mehmet'te (araba ya da CarPlay Simulator). Manevra kartı, bildirimler ve şablon
  düğmeleri yalnızca orada doğrulanabilir.
- Sesli yönlendirmenin ses oturumu (Apple'ın `voicePrompt` kuralı) 4. adımda.
- Şerit bilgisi yok (Mapbox'tan şerit verisi alınmıyor).

**Sıradaki adım**
- CarPlay 4. adım: şarj durağında araçta "Şarja başla" / "Durağı atla" / "Şarj bitti" (Apple şablonlarıyla).

## Adım 137 — CarPlay 2. adım: araç ekranında harita
2026-12-24

**Ne yapıldı**
- Apple'ın CarPlay Developer Guide'ı (Ekim 2026, Mehmet'in gönderdiği PDF; planın dayandığı sürümle aynı) incelendi.
  Navigasyon kuralları plan belgesine "Apple kuralları kontrol listesi" olarak eklendi; her adım ona göre kontrol
  edilir. Kurala göre iki plan değişikliği işlendi (koordinatör onayı, 5. ve 6. adımlarda uygulanacak): araçta
  telefona yönlendiren metin yok (misafire "Rota planlamak için giriş gerekli"); şarj sonrası batarya araçta seçilir.
- Araç ekranının taban görünümü artık gerçek harita: kullanıcının konumu, istasyon pinleri (telefondaki haritayla aynı
  depo), açılışta cihaz bölgesindeki ülke, ilk konum gelince konumu izler. Ölçek çubuğu ve pusula gizli; Mapbox logosu
  ve bilgi butonu sol altta yan yana (`MapOrnaments.mapOnly`), sağ kenar aracın düğmelerine kalır.
- Açık/koyu tema telefondan değil aracın kendi ayarından gelir (`contentStyle`, `contentStyleDidChange`).
- `CPMapTemplate` düğmeleri: konumuma dön, yakınlaştır, uzaklaştır, kaydır (Apple en çok 4 izin verir; kaydırma düğmesi
  zorunlu). Kaydırma kipinde yön düğmeleri ve "Bitti"; aracın dokunmatik ekranında sürükleme ve iki parmakla
  yakınlaştırma (iOS 26+). Simgeler `AppIcon`'dan, aracın ekran ölçeğinde, açık ve koyu sürümüyle (`UIImageAsset`).
- `StationFeed` `HomeMapFeature`'dan `MapEngine`'e taşındı (telefon ve araç ortak kullanır); testleri
  `MapboxKitTests`'e, ortak test yardımcıları `FeaturesTests/StationTestSupport.swift`'e ayrıldı. `MapCamera`'ya
  yakınlaştırma ve kaydırma komutları eklendi.
- Geliştirme önizlemesi (yalnızca Debug): `-onsarjCarPlayPreview YES` ile uygulama araç ekranı önizlemesiyle açılır.
  Harita ve davranış gerçek kod; Apple'ın düğme ve çubuk çizimleri taklittir ve sayfada "araçta farklı görünebilir"
  yazar. Araç teması ve ekran boyutu (800×480, 1920×720) seçilebilir.

**Dosyalar**
- Eklenen: `Packages/MapboxKit/Sources/CarPlayKit/CarPlayMapModel.swift`, `CarPlayKit/CarPlayMapView.swift`,
  `MapEngine/MapOrnaments.swift`, `Features/Sources/CarPlayFeature/CarPlayMapScreen.swift`, `CarPlayMapButton.swift`,
  `CarPlayButtonImage.swift`, `CarPlayMapTemplateHandler.swift`, `App/DebugFixtures/CarPlayPreview/CarPlayPreview.swift`,
  `DesignSystem/Resources/Media.xcassets/Tabler/tabler-arrows-move.imageset`,
  `Packages/MapboxKit/Tests/MapboxKitTests/StationFeedTests.swift`, `Packages/Features/Tests/FeaturesTests/StationTestSupport.swift`
- Taşınan: `HomeMapFeature/StationFeed.swift` → `MapEngine/Stations/StationFeed.swift` (public)
- Değişen: `MapEngine/MapCamera.swift`, `MapEngine/MapView.swift`, `CarPlayKit/CarPlayMapViewController.swift`,
  `CarPlayFeature/CarPlayInterface.swift`, `DesignSystem/AppIcon.swift` (`.panMap`), `Localizable.xcstrings`
  (`carplay.pan.done`), `App/Scenes/CarPlaySceneDelegate.swift`, `App/Composition/AppDependencies.swift`
  (`initialMapRegion`), `App/OnsarjApp.swift`
- Silinen: `Packages/Features/Tests/FeaturesTests/StationFeedTests.swift` (MapboxKit'e taşındı)

**Kararlar**
- Araç ekranının konum izni araçta istenmez; izin yoksa harita açılış bölgesinde kalır.
- Ana haritada eğme ve döndürme hareketleri kullanılmaz (harita kuzey yukarı ve düz); navigasyon adımında ele alınır.
- Önizleme sayfasının metinleri String Catalog'a girmez: yalnızca Debug'da, geliştiriciye yönelik.
- `Package.swift`, xcconfig ve proje dosyasına dokunulmadı.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, MapboxKit testleri ✓ (27 test), Core atlandı (değişmedi).
  Features: tüm takımda rota planı testlerinin bir kısmı (`PlanResultModelTests`, `PlanResultFeedbackTests`,
  `StopEditTests`) zamanlamaya bağlı beklemelerle düştü ve bir test dizinin dışına çıkıp çalışmayı kesti; aynı beş takım
  tek başına koşunca 42/42 geçti. Bu dosyalara dokunulmadı. Son koşu: `lint 0:05 · build 0:12 · tests(Features) ✗ 0:58 · tests(MapboxKit) 0:25 · toplam 1:40`
  (ikinci koşuda da yalnızca bu rota planı testleri, bu kez başka birkaçı, düştü).
- Önizleme iOS 27 simülatöründe (iPhone 17, fixture backend, Antalya konumu) açık ve koyu temada denendi: konum, istasyon
  pinleri, yakınlaştırma, kaydırma kipi ve yön düğmeleri çalışıyor.

**Bilinen eksikler**
- Gerçek CarPlay ekranı hâlâ denenemedi (Apple yetkisi ve USB'li iPhone gerekiyor). Gerçek `CPMapButton` görünümü,
  kaydırma kipinde düğmelerin yerleşimi ve iki parmak hareketi araçta doğrulanacak.
- CarPlay gösterge paneli ve gösterge ekranı için ikinci harita sahnesi (isteğe bağlı) yok.
- Features testlerindeki zamanlama kırılganlığı ayrı bir iş olarak ele alınmalı.

**Sıradaki adım**
- CarPlay 3. adım: telefonda başlayan navigasyonun araçta gösterimi (manevra kartı, tahminler, Bitir).

## Adım 136 — CarPlay 1. adım: CarPlay sahnesi
2026-12-24

**Ne yapıldı**
- CarPlay planı onaylandı (Mehmet, 2026-12-23): navigasyon kategorisi, kendi CarPlay şablonlarımız (Mapbox
  `CarPlayManager` değil), 9 adım (5b: araçta Ev, İş ve kayıtlı yerlere tek dokunuşla rota). Plan ve başvuru metni:
  https://claude.ai/artifact/7QKywBAL21NY2ZYNG5VNZv. Apple başvurusunu Mehmet yapacak.
- CarPlay sahnesi `AppDelegate` (`@UIApplicationDelegateAdaptor`) içinde tanımlanıyor: `.carTemplateApplication`
  rolüne `CarPlaySceneDelegate`. `Info.plist`'e yazılan sahne tanımı denendi ama hedefin
  `INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES` ayarı onu eziyor; `Info.plist` değişmedi.
- `CarPlaySceneDelegate` bağlanınca `CarPlayInterface`'i kurar: pencerenin kökünde taban görünüm
  (`CarPlayMapViewController`, şimdilik `Theme.backgroundPrimary` zemin; adım 2'de harita), şablon kökünde boş
  `CPMapTemplate`. Bağlantı kesilince bırakılır.
- Backend hazırlığı telefon penceresinden bağımsız: CarPlay sahnesi de `startBackend()` çağırıyor (ilk çağrı çalışır).
  Bunun için `AppDependencies.shared` tek bağımlılık kökü oldu; `OnsarjApp` aynı örneği kullanıyor.
- Yetki `com.apple.developer.carplay-maps` yalnızca simülatör derlemesine bağlı
  (`CODE_SIGN_ENTITLEMENTS[sdk=iphonesimulator*]`, `App.xcconfig`).
- Mehmet `CarPlayFeature` ürününü Xcode'da uygulama hedefine ekledi (`project.pbxproj`).

**Dosyalar**
- Eklenen: `App/AppDelegate.swift`, `App/Scenes/CarPlaySceneDelegate.swift`, `App/Support/Onsarj.entitlements`,
  `Packages/Features/Sources/CarPlayFeature/CarPlayInterface.swift`,
  `Packages/MapboxKit/Sources/CarPlayKit/CarPlayMapViewController.swift`
- Değişen: `App/OnsarjApp.swift`, `App/Composition/AppDependencies.swift`, `Config/App.xcconfig`,
  `Onsarj.xcodeproj/project.pbxproj` (Mehmet, Xcode'dan)
- Silinen: `CarPlayFeature/CarPlayFeature.swift`, `CarPlayKit/CarPlayKit.swift` (yer tutucular)

**Kararlar**
- Telefon sahnesi SwiftUI'da kalır, `PhoneSceneDelegate` yazılmaz (plan sorusu 7, onaylandı). CLAUDE.md 5.3 kural 8 ve
  5.6 ağacıyla ayrışma; CLAUDE.md'nin güncellenmesi proje sahibinde.
- `AppDependencies.shared`: CarPlay sahne temsilcisini UIKit sınıf adından kurduğu için `init` ile bağımlılık
  verilemiyor; 5.3 kural 7'nin tek istisnası, yalnızca `App/` içinde.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, değişen paket testleri atlandı (değişen hedeflerin testi yok).
  `lint 0:05 · build 0:17 · toplam 0:23`. `verify-ios.sh --package Features` ve `--package MapboxKit` ✓.
- Simülatör derlemesinin imzasında `com.apple.developer.carplay-maps` var (gömülü yetki okundu).
- Release, `generic/platform=iOS` derlemesi ✓; imzada CarPlay yetkisi yok, `CODE_SIGN_ENTITLEMENTS` boş. Cihaz,
  Archive ve TestFlight imzası etkilenmiyor.
- Telefon uygulaması iOS 27 simülatöründe her zamanki gibi açılıyor (ana harita ekran görüntüsü).
- **CarPlay penceresi denenemedi.** Xcode 27'nin Device Hub'ında simülatör için "External Displays > CarPlay"
  seçeneği yok (Apple forumu da doğruluyor); Device Hub'daki CarPlay Simulator yalnızca USB ile bağlı gerçek iPhone'la
  çalışıyor, o da Apple yetkisini istiyor. `simctl io` dış ekranları listeliyor ama bağlayamıyor.

**Bilinen eksikler**
- CarPlay sahnesinin bağlandığı ekranda görülmedi (yukarıdaki araç eksikliği). Planın "izin gelmeden simülatörde
  deneme" varsayımı Xcode 27'de tutmadı.

**Sıradaki adım**
- Mehmet'in kararı: CarPlay ekranını izin gelmeden görmenin yolu (Xcode 26'nın Simulator uygulaması) ya da izni
  beklerken kodu birim testleriyle ilerletmek. Sonra CarPlay 2. adım: harita.

---

## Adım 135 — Logosuz istasyon pini koyu temada da yeşil
2026-12-23

**Ne yapıldı**
- Logosuz istasyon pini koyu temada da açık temadaki gibi: yeşil (`green600`) daire, beyaz çerçeve, beyaz dolu şimşek
  (proje sahibinin onayı). Koyu zeminde kümelerle (koyu daire, sayı) karışma riski de kalktı.

**Dosyalar**
- Değişen: `Packages/Core/Sources/DesignSystem/SemanticColors.swift` (`mapPinGenericFill`, `mapPinGenericIcon`)

**Kararlar**
- Yok.

**Doğrulama**
- `Tooling/Scripts/verify.sh quick`: lint 0:04 · build 0:20 · tests(Core) 0:05 · toplam 0:29.
- Simülatörde koyu temada ekran görüntüsü (Antalya).

**Bilinen eksikler**
- Yok.

**Sıradaki adım**
- Kayıtlı yerleri ana sayfada öne çıkarma (ayrı görev).

## Adım 134 — Test sürümü eksikleri: kategori listesi, ev kısayolu, Kaydedilenler, yeni pinler
2026-12-23

**Ne yapıldı**
- Ana sayfadaki kategori çipleri çalışıyor: dokununca "Yakındaki restoranlar" gibi bir liste açılır
  (`GET /places/categories/{category}`, kullanıcının konumu, yoksa harita ortası; 25 sonuç, mesafeye göre). Satıra
  dokununca yer kartı açılır. Boş, hata ve bağlantı yok durumları "Tekrar dene" ile.
- Kayıtlı kullanıcı ev kaydettiyse çiplerin başında "Ev" görünür; dokununca evin rotası (Hedefler) açılır. Kaydedilenler
  sayfası kapanınca kısayol yenilenir.
- Kaydedilenler: "Yer ekle" artık "Kayıtlı yerler" başlığının sağında her zaman görünen "+" düğmesi (kaydırma sonundaki
  kutucuk kaldırıldı). Navigasyondaki "Kayıtlı" düğmesi tam Kaydedilenler sayfasını (yerler, kayıtlı planlar, son
  planlar) açar; plana dokununca planın varış noktası durak olarak önerilir.
- Kaydedilenler simgesi her yerde Tabler `bookmarks` (seçiliyken `bookmarks-filled`); eski `bookmark` simgeleri silindi.
  Araç kartındaki seçenek simgesi 44 pt beyaz bir dairenin içinde.
- Harita pinleri ABRP'ye yakın küçüldü: seçili olmayan istasyon 30 pt yuvarlak (logo 22 pt, sağ altta durum noktası),
  yakınlaşmayla 0,73–1,0 ölçek; seçili pin eski büyük iğne. Logosuz istasyon artık beyaz zeminli harita yerleriyle
  karışmıyor: açık temada yeşil (`green600`) daire, beyaz çerçeve ve beyaz dolu şimşek (Tabler `bolt-filled`, yeni
  `AppIcon.mapPinCharger`); koyu temada koyu daire, yeşil dolu şimşek (koyu tema proje sahibine soruluyor). Kümeleme yarıçapı 50 → 28 pt, kümeleme 14 → 11 yakınlaşmasına kadar;
  küme daireleri 28/32/40 pt. Pinin çevresindeki 44 pt alana dokununca en yakın istasyon seçilir.
- Araç görselleri incelendi: katalogdaki 721 varyantın tamamında `image_url` boş (X-Request-ID
  `2a1960f5-7257-4969-8561-2788ecc2a95b`); uygulama tarafında değişiklik gerekmiyor, backend'den istendi (B-18).

**Dosyalar**
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/NearbyPlace.swift`,
  `Packages/Domain/Sources/OnsarjDomain/Protocols/PlaceCategorySearching.swift`,
  `Packages/Services/Sources/PlaceService/Fixtures/FixtureCategoryPlaces.swift`,
  `Packages/Features/Sources/PlaceDetailFeature/CategoryPlacesModel.swift`,
  `Packages/Features/Sources/PlaceDetailFeature/CategoryPlacesView.swift`,
  `Packages/Features/Sources/HomeMapFeature/HomeShortcutModel.swift`,
  `Packages/MapboxKit/Sources/MapEngine/Stations/StationCompactPinView.swift`,
  `Packages/Services/Tests/ServicesTests/RemotePlaceCategoryTests.swift`,
  `Packages/Features/Tests/FeaturesTests/HomeShortcutAndCategoryTests.swift`,
  `DesignSystem/Resources/Media.xcassets/Tabler/tabler-bookmarks(.imageset, -filled.imageset)`
- Silinen: `Tabler/tabler-bookmark.imageset`, `Tabler/tabler-bookmark-filled.imageset`
- Değişen: `PlaceService` (`PlaceRequests`, `PlaceMapper`, `RemotePlaceSearch`, `FixturePlaceBackend`),
  `App/Composition/{AppDependencies,BackendDependencies}.swift`, `App/Navigation/{AppRouter,MapSheetContent,
  DriveSavedPlacesSheet}.swift`, `App/RootView.swift`, `HomeMapFeature` (`HomeMapView`, `HomeBottomSheet`,
  `HomeSheetActions`, `CategoryChipStrip`, `VehicleCard`), `SavedPlacesFeature` (`SavedItemsView`,
  `SavedPlacesSection`, `SavedPlaceTile`, `SavedSectionTitle`), `StationList+Presentation.swift`,
  `OnsarjCore/TravelFormat.swift` (`nearbyDistance`), `DesignSystem/{AppIcon,SemanticColors}.swift`
  (`mapPinGenericFill`, `mapPinGenericIcon`), `Localizable.xcstrings`, `MapEngine/Stations/{StationLayer,
  StationImageFactory,StationPinView,StationClusterView}.swift`, `OnsarjUITests/NavigationPresentationTests.swift`,
  `FeaturesTests/SavedPlacesSectionTests.swift`, `Docs/Backend/places.md`, `Docs/Backend/stations.md`

**Kararlar**
- Domain'e `PlaceCategorySearching` ve `NearbyPlace` eklenmesi ve yeni `StationSheet.places` geçişi proje sahibinin
  onayıyla (2026-12-23). Package.swift, .xcconfig ve proje dosyasına dokunulmadı.
- Kategori sonuçları ve aranan yerler saklanmaz (K-29); navigasyondaki Kaydedilenler sayfasında "son aranan yerler"
  bu yüzden yok, son planlar ve kayıtlı planlar var.

**Doğrulama**
- `Tooling/Scripts/verify.sh quick` (yeşil pin sonrası): lint 0:04 · build 0:20 · tests(Core) 0:05 ·
  tests(MapboxKit) 0:18 · toplam 0:48. Önceki koşu: lint 0:04 · build 0:10 · toplam 0:14 (testler önceki koşularda geçti: Features,
  Services 237, MapboxKit 22; son koşuda aynı içerik olduğu için atlandı).
- `verify.sh ui SavedPlansPresentationTests NavigationPresentationTests/testSavedPlaceAddStop` (iOS 27, iPhone 17):
  geçti; build 0:15 · ui 3:12 · toplam 3:27.
- Simülatörde (Kepez, Antalya) açık ve koyu temada pinler ve kümeler, kategori listesi → yer kartı, Kaydedilenler "+"
  ve Ev çipi elle denendi.

**Bilinen eksikler**
- Denenen bölgedeki istasyonların hepsinin durumu "bilinmiyor" (gri nokta) olduğu için yeşil müsaitlik noktası yeşil
  pinde simülatörde görülmedi; noktanın beyaz halkası onu daireden ayırır.
- Kategori listesinden seçilen yer kartından listeye geri dönüş yok; kart kapanınca ana sayfaya dönülür. Harita da
  seçilen yere kaymıyor.
- Koyu temada logosuz pin ile küme ikisi de koyu daire; içerik (şimşek / sayı) ve kümedeki yeşil hale ile ayrılıyor.
  Sahada karışıyorsa logosuz pinin rengi yeniden ele alınmalı.
- `HomeMapView.swift` önizlemelerle ~440 satır (tip ~360); bir sonraki dokunuşta bölünmeli.
- iOS 18 simülatörü kurulu olmadığı için iOS 18 denetimi yapılmadı.

**Sıradaki adım**
- Proje sahibinin simülatör/cihaz değerlendirmesi; onay gelirse commit ve `api` dalına push.

## Adım 133 — Açılış efekti
2026-12-23

**Ne yapıldı**
- Uygulama sıfırdan açılırken ~1,4 sn'lik giriş efekti (`LaunchReveal`, proje sahibinin videosundaki hareket): simge
  ortada çok hafif bir yeşil parıltıyla büyüyerek belirir, halka ve yeşil parçalar küçülüp kaybolur, kalan şimşek büyüyüp ekranı
  kaplar ve ana sayfa şimşek biçimindeki pencereden görünür; ana sayfa 1,04 ölçekten yerine oturur. Pencere ile
  şimşeğin rengi aynı çerçevede çizilir (büyürken tek şekil); renk 0,15 sn'de solar. Parıltı proje sahibinin isteğiyle
  sadeleştirildi (opaklık %12–14, simge boyunda); yeşil tonlar SVG'deki değerlerle aynı (kayıttan ölçüldü).
- Simge, proje sahibinin verdiği `onsarj-icon-color.svg`'den vektör şekil olarak aktarıldı (`BrandMarkShape`: yarım
  halka, yeşil parçalar, şimşek). Açık temada lacivert (#050715) + yeşil geçiş (#69E71A → #34900A); koyu temada
  halka ve şimşek beyaz. Pencere için şimşek seçildi (halka ortası boş olduğu için büyürken ekranı kaplamaz).
- Efekt ayrı bir pencerede oynar (`LaunchRevealWindow`, bildirim penceresinin üstünde): dokunuş almaz,
  erişilebilirlikten gizlidir; ana sayfa, karşılama ve yarım kalan yolculuk sorusu altta normal yüklenir ve efektle
  birlikte ortaya çıkar. Yalnızca soğuk açılışta oynar; arka plandan dönüşte oynamaz.
- İlk kare sistemin açılış ekranıyla aynı ton (`Theme.backgroundPrimary`, sistem temasını izler); açık ve koyu temada
  renk sıçraması yok. Hareketi Azalt açıkken simge yerinde görünür ve sade bir solmayla kaybolur.
- UI testlerinde (`-onsarjBackend fixture`) efekt kapalı; yalnızca `-onsarjLaunchReveal YES` ile açılır (Debug).

**Dosyalar**
- Eklenen: `Packages/Core/Sources/DesignSystem/Components/LaunchReveal.swift`,
  `Packages/Core/Sources/DesignSystem/BrandMarkShape.swift`, `Packages/Core/Sources/DesignSystem/BrandMarkGeometry.swift`
  (SVG yolları, betikle birebir aktarıldı), `App/Scenes/LaunchRevealWindow.swift`,
  `OnsarjUITests/LaunchRevealPresentationTests.swift`
- Değişen: `App/OnsarjApp.swift` (pencereyi kurar, ana sayfanın yerine oturması),
  `Packages/Core/Sources/DesignSystem/ColorPalette.swift` (`iconGreenTop`, `iconGreenBottom`),
  `Packages/Core/Sources/DesignSystem/SemanticColors.swift` (`brandMarkInk`, `brandMarkGreenTop/Bottom`, `launchGlow`)

**Kararlar**
- Efektin pencere şekli şimşek (proje sahibi kararı bana bıraktı). Package.swift, .xcconfig ve proje dosyasına
  dokunulmadı; sistemin açılış ekranı (`UILaunchScreen_Generation`) değişmedi.

**Doğrulama**
- `Tooling/Scripts/verify.sh quick`: lint 0:17 · build 0:17 · toplam 0:35.
- `verify.sh ui LaunchRevealPresentationTests` (iOS 27, iPhone 17): geçti; build 0:25 · ui 0:38 · toplam 1:04.
- Simülatörde ekran kaydı: açık tema, koyu tema ve Hareketi Azalt; ilk karede sıçrama yok, efektten sonra menü açılıyor.

**Bilinen eksikler**
- Debug derlemesinde ilk açılışta uygulama ~2 sn hazırlanıyor; efekt ancak ondan sonra başlıyor ve ana iş parçacığı
  meşgulken parıltının büyüme anı kısmen atlanabiliyor. Release'de gerçek cihazda ayrıca bakılmalı.
- iOS 18 simülatörü kurulu olmadığı için iOS 18 denetimi yapılmadı (yalnızca SwiftUI API'leri, iOS 17 ile uyumlu).

**Sıradaki adım**
- Gerçek cihazda Release ile bakış, ardından arşiv ve TestFlight yüklemesi (Adım 127'deki adım listesi).

## Adım 132 — Uygulama simgesi eklendi
2026-12-23

**Ne yapıldı**
- Proje sahibinin verdiği beyaz zeminli simge (`onsarj-icon-beyaz.png`, 1024×1024) `AppIcon`'un varsayılan kutusuna
  `AppIcon.png` olarak kondu.
- Kaynak PNG'de alfa kanalı vardı (her pikselde tam opak). App Store Connect alfalı simgeyi reddettiği için görsel
  CoreGraphics ile aynı sRGB renk uzayında, alfasız RGB olarak yeniden kaydedildi; renkler değişmedi.
- Koyu ve renkli (tinted) kutular bilerek boş bırakıldı. Lacivert sürüm projeye konmadı.

**Dosyalar**
- Eklenen: `App/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png`
- Değişen: `App/Resources/Assets.xcassets/AppIcon.appiconset/Contents.json` (varsayılan kutuya `filename`)

**Kararlar**
- Ana simge beyaz zeminli sürümdür (proje sahibi). Lacivert sürüm ileride gerekirse ayrıca istenecek.

**Doğrulama**
- `sips`: 1024×1024, `hasAlpha: no`, RGB.
- Release derlemesi (`generic/platform=iOS`, imzasız): BUILD SUCCEEDED, simge veya asset kataloğu uyarısı yok;
  paket `Assets.car`, `AppIcon60x60@2x.png` ve `CFBundleIconName = AppIcon` içeriyor.
- iOS 27 simülatöründe (iPhone 17) ana ekranda simge doğru görünüyor.
- `Tooling/Scripts/verify.sh quick`: lint 0:06 · build 0:24 · toplam 0:30.

**Bilinen eksikler**
- Koyu ve renkli simge kutuları boş; iOS 18+ koyu/renkli ana ekranda sistem varsayılan simgeden türetir.
- Açılış efekti (proje sahibinin videosu bekleniyor) bu adımın kapsamında değil.

**Sıradaki adım**
- Açılış efekti, ardından Xcode'dan arşiv ve TestFlight yüklemesi (Adım 127'deki adım listesi).

## Adım 131 — Navigasyon: araç işareti alt kartların üstünde kalıyor

**Tarih:** 2026-12-23

**Ne yapıldı**
- Sorun: navigasyonda araç işareti alttaki yolculuk kartının arkasında (alt menü açıkken) ya da tam sınırında
  (kapalıyken) kalıyordu. Neden: haritanın alt boşluğu yalnızca yolculuk kartının yüksekliğiydi, alt menü sayılmıyordu;
  boşluğa eklenen pay da (`Spacing.sm`) SDK'nın araç işaretini alt sınırın 7 pt üstüne koymasına
  (`MobileViewportDataSource.anchor`) yetmiyordu. Adım 130'daki harita ışığı değişikliğiyle ilgisi yok.
- `NavigationScreen` kapalı alanı ZStack'in güvenli alan eklerinden alır (`onGeometryChange(\.safeAreaInsets)`):
  durum çubuğu, üst bant, alt şerit, açıksa alt menü ve ana ekran çizgisi dahil, ekranın kenarından. Altta
  `Spacing.xl`, üstte `Spacing.sm` pay eklenir. Menü açılıp kapanınca kamera da kayar.
- `NavigationMap`: SDK'nın takip kamerası (`NavigationMapView.viewportPadding`) ve harita süsleri boşluğu güvenli alana
  ekleyerek ölçer; kapsayıcı ekran kenarından gelen değerden güvenli alanı düşüp öyle verir, güvenli alan değişince
  yeniden uygular (`safeAreaInsetsDidChange`). Mapbox logosu artık menünün arkasında kalmıyor (CLAUDE.md 7).
- Konuma dönüş düğmesi, yukarı çıkan kaynak gösterimiyle (i) çakışmasın diye `Spacing.lg` yukarı alındı.
- UI testi `testMapControls` düğmeleri göstermek için haritanın ortasına dokunuyordu; kamera değişince orada bir yer
  simgesi (otel, kafe) olabiliyor, dokunuş yer kartını açıp takibi bırakıyordu ve test "Takipteyken konuma dönüş de
  kaybolmalı" adımında düşüyordu. `revealControls` simgeye denk gelirse kartı kapatır, takibe döner ve başka bir
  noktada dener.

**Dosyalar**
- `Packages/Features/Sources/NavigationFeature/NavigationScreen.swift`
- `Packages/Features/Sources/NavigationFeature/Components/NavigationMapControls.swift`
- `Packages/MapboxKit/Sources/NavigationEngine/NavigationMap.swift`
- `OnsarjUITests/NavigationPresentationTests.swift`

**Kararlar**
- Yok. Menü açıkken kameranın yukarı kayması bilinçli: araç hep görünür kalır.

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:10 · tests(Features) 0:20 · toplam 0:35, geçti (MapboxKit değişikliğinde
  lint 0:04 · build 0:13 · tests(MapboxKit) 0:18 · toplam 0:36).
- `verify.sh ui NavigationPresentationTests/testMapControls` (iPhone 17, iOS 27): build 0:09 · ui 1:06 · toplam 1:15,
  geçti (art arda üç koşu geçti). Görüntülerde araç menü kapalı ve açıkken, "+" ile yakınlaştırınca ve konuma dönünce
  kartların üstünde.

**Bilinen eksikler**
- Küçük ekranlı iPhone simülatörde denenmedi (tek simülatör kuralı, CLAUDE.md 6.7); hesap ekran boyundan bağımsız,
  ekranın gerçek güvenli alanından yapılır.
- Önceki bir koşuda "Düğmeler başta gizli olmalı" adımı da düşmüştü; sonraki koşularda tekrarlanmadı, nedeni
  bulunamadı.

**Sıradaki adım**
- Mehmet'in simülatörde denemesi.

---

## Adım 130 — Navigasyon: sade yön oku, çizgi alt menü, kalın "+"/"−"

2026-12-23

**Ne yapıldı**
- Manevra kartında yön okunun mavi zemini ve kenarlığı kaldırıldı; ok zeminsiz, yazıyla aynı renkte (açık temada koyu,
  koyu temada beyaz), `Typography.display` boyutunda. Kartın bulanık zemini ve dış gölgesi aynı kaldı.
- Alt menünün tüm simgeleri çizgi hali: şarj `charger`, Kaydedilenler `saved`, Ayarlar `settings` (arama zaten
  `search`). Kullanılmayan `AppIcon.chargerFilled`, `settingsFilled`, `tabler-settings-filled` ve Adım 122'de eklenen
  `Theme.infoSoft` silindi (`bolt-filled` yakındaki şarjlar düğmesinde kullanılıyor, kaldı).
- Harita "+" ve "−" düğmelerinin simgeleri kalınlaştı: yeni `AppIcon.zoomIn` / `zoomOut`, Tabler `plus` / `minus`'un
  çizgisi 2'den 2,5'e çıkarılmış kopyaları (`tabler-plus-bold`, `tabler-minus-bold`). Düğme boyutu aynı.
- Adım 128'deki koyu harita düzeltildi: `mapStyle` atamak SDK'nın navigasyon katmanlarını yeniden kuruyor ve
  yakınlaştırmadan sonra takip kamerasını bozuyordu (`testMapControls` iki temada da kalıyordu). Artık yalnızca
  Standard'ın `basemap` içe aktarımındaki `lightPreset` değişiyor; stil her yüklendiğinde yeniden uygulanıyor.

**Dosyalar**
- Eklenen: `DesignSystem/Resources/Media.xcassets/Tabler/tabler-plus-bold.imageset`, `tabler-minus-bold.imageset`
- Silinen: `Tabler/tabler-settings-filled.imageset`
- Değişen: `DesignSystem/AppIcon.swift`, `SemanticColors.swift`; `NavigationFeature/NavigationMenuItem.swift`,
  `Components/ManeuverBanner.swift`, `Components/NavigationMapControls.swift`;
  `MapboxKit/Sources/NavigationEngine/NavigationMap.swift`

**Kararlar**
- Kalın "+"/"−" Tabler'ın kendi simgesinin çizgi kalınlığı değiştirilmiş kopyasıdır (MIT); diğer ekranlardaki `add`
  ve `decrease` değişmedi.

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:13 · tests(Features) 0:33 · toplam 0:50. Geçti.
- `verify.sh ui NavigationPresentationTests/testMapControls` (iPhone 17, iOS 27): açık tema build 0:16 · ui 1:10 ·
  toplam 1:26; koyu tema build 0:08 · ui 1:05 · toplam 1:13. İkisi de geçti; koyu temada harita koyu.

**Bilinen eksikler**
- Yok.

**Sıradaki adım**
- Proje sahibinin görsel geri bildirimi.

---

## Adım 129 — Ad ve soyad ayrı kaydediliyor; "Toprak yolu en aza indir"; Google paketi çıkarıldı
2026-12-23

**Ne yapıldı**
- **Google paketi:** Proje dosyasından `GooglePlacesKit` paketi ve `PlaceDetailsKit` ürünü çıkarıldı.
  `PlaceDetailFeature` uygulama hedefinde kaldı. `Package.resolved` Google Places SDK olmadan önceki haline döndü.
  `Packages/GooglePlacesKit/` silindi; yedeği `stash@{0}`'da duruyor ve içeriğin aynı olduğu doğrulandı.
  `.swiftlint.yml` satırı geri alındı. Proje sahibinin izniyle yapıldı.
- **Gönderim:** `86a2478` (Adım 116–126) ve `06682b2` (proje dosyası) `api` dalına push edildi.
- **Toprak yol:** `RouteAvoidance.unpaved` eklendi (proje sahibinin onayı).
  - Rota tercihlerinde "Toprak yolu en aza indir" çipi (`tractor` simgesi) var.
  - Metin kesin kaçınma sözü vermiyor, çünkü sağlayıcıda en iyi çaba.
  - Başka cihazda seçilen `unpaved` artık iOS'ta kaydedince silinmiyor.
- **Ad ve soyad:**
  - `UserAccount`'a `givenName` ve `familyName` eklendi.
  - `AccountRepository.updateName` artık `PersonName` alıyor; `PATCH /me` `given_name` ve `family_name` gönderiyor.
    Eski `full_name` isteği silindi.
  - Kayıttaki ad adımı ve "Profili düzenle" iki alanı ayrı gönderiyor. Ekranda görünen bir değişiklik yok.
  - Eski hesapta (yalnızca `full_name`) ad tahminle iki alana ayrılıyor, ama sunucuya yalnızca sürücü kaydedince
    gidiyor.
  - Kullanılmayan `AccountField.name` ve `account.name.error` metni silindi.

**Dosyalar**
- Eklenen: `DesignSystem/Resources/Media.xcassets/Tabler/tabler-tractor.imageset/`
- Silinen: `Packages/GooglePlacesKit/`
- Değişen:
  - Domain: `Models/RouteAvoidance.swift`, `Models/UserAccount.swift`, `Models/PersonName.swift`,
    `Protocols/AccountRepository.swift`
  - AuthService: `RemoteAccountRepository.swift`, `AuthRequests.swift`, `DTO/SessionMapper.swift`,
    `DTO/PhoneSignInDTOs.swift`
  - RoutePlanningService: `DTO/RoutePreferencesDTO.swift`
  - RoutePlanningFeature: `RoutePreferences+Presentation.swift`
  - ProfileFeature: `AccountModel.swift`, `AccountField.swift`, `AccountValueSheet.swift`, `EditProfileModel.swift`,
    `SettingsPreviews.swift`
  - AuthFeature: `NameEntryModel.swift`, `SignInFlowModel.swift`
  - DesignSystem: `AppIcon.swift`
  - `Localizable.xcstrings`: `plan.avoid.unpaved` eklendi, `account.name.error` silindi
  - Testler:
    - `ServicesTests/AccountRepositoryTests.swift`, `RemoteRoutePreferencesStoreTests.swift`,
      `RoutePreferencesStoreTests.swift`
    - `FeaturesTests/AccountSettingsTests.swift`, `NameEntryModelTests.swift`, `SignInFlowModelTests.swift`,
      `ConsentFeatureTests.swift`
  - Belgeler: `Docs/Backend/account.md`, `route-preferences.md`, `api-1.5.0-uyum.md`
  - `Onsarj.xcodeproj/project.pbxproj` (Google paketi çıkarıldı; ayrı commit)

**Kararlar**
- Domain değişiklikleri (`unpaved`, ad ve soyad) proje sahibinin onayıyla yapıldı.
- Profil fotoğrafı proje sahibinin kararıyla şimdilik yapılmıyor.

**Doğrulama**
- `verify.sh quick` geçti: lint ✓, derleme ✓, Core 74, Domain 83, Services 234, MapboxKit 14 test.
- Features testleri ilk denemede başka bir derleme sürdüğü için kilitlendi; `verify.sh tests Features` yeniden
  koşuldu ve 299 test geçti (`tests(Features) 0:24`).

**Bilinen eksikler**
- Profil fotoğrafı yok.
- Plan sonucunda sürüş profilinin gösterimi yapılmadı.

**Sıradaki adım**
- Proje sahibinin commit onayı (Adım 129).

## Adım 128 — Navigasyon: bağlantı yokken "Güncel değil" ve koyu temada koyu harita

2026-12-23

**Ne yapıldı**
- `OnsarjCore/NetworkReachability`: cihazın bağlantı durumunu `NWPathMonitor` ile `AsyncStream<Bool>` olarak verir
  (sistem çerçevesi, bağımlılık eklenmedi).
- Navigasyon modeli bağlantıyı canlı akışla birlikte izler (`startLive` / `stopLive`); bağlantı yokken `isOffline`.
  Bağlantı kaynağı `init`'e varsayılanlı parametre (`connectivity`), uygulama katmanı değişmedi.
- Alt şeritte bağlantı yokken en alt satırın sağında küçük "Güncel değil" rozeti (uyarı simgesi, `cautionSubtle`
  zemin); bağlantı gelince kaybolur. VoiceOver: "Bağlantı yok, varış saati ve batarya tahmini güncel değil".
- Navigasyon haritası temayı izler: koyu temada Mapbox Standard'ın gece ışığı (`lightPreset: night`), açıkta gündüz;
  ana sayfa haritasıyla aynı. Stil adresi değişmediği için tema geçişinde harita yeniden yüklenmez.

**Dosyalar**
- Eklenen: `Packages/Core/Sources/OnsarjCore/NetworkReachability.swift`
- Değişen: `NavigationFeature/NavigationScreenModel.swift`, `NavigationScreenModel+Live.swift`, `NavigationScreen.swift`,
  `Components/TripSummaryBar.swift`; `MapboxKit/Sources/NavigationEngine/NavigationMap.swift`;
  `Localizable.xcstrings` (`navigation.stale`, `navigation.stale.accessibility`); test
  `FeaturesTests/NavigationLiveTests.swift` (`offlineMarksStale`).

**Kararlar**
- "Güncel değil" sunucu tahmininin yaşına değil cihazın bağlantısına bağlandı: sunucu tahmini yalnızca yeni konum
  gelince gönderiyor, araç dururken (şarjda) tahmin gelmemesi bağlantı kopukluğu demek değil. Bağlantı var ama sunucuya
  ulaşılamıyorsa rozet çıkmaz; bu durumda son tahmin 5 dk sonra planın değerine döner (Adım 123).

**Doğrulama**
- `verify.sh quick`: lint 0:05 · build 0:38 · tests(Core) 0:10 · tests(Features) 0:53 · tests(MapboxKit) 0:32 ·
  toplam 2:19; test eklendikten sonra lint 0:04 · build 0:08 · tests(Features) 0:18 · toplam 0:30. Geçti.
- `verify.sh ui NavigationPresentationTests/testMapControls` koyu temada (iPhone 17, iOS 27): build 0:12 · ui 1:12 ·
  toplam 1:24. Geçti; ekran görüntüsünde harita koyu.

**Bilinen eksikler**
- Rozet simülatörde bağlantı kesilerek görsel olarak denenmedi (birim testiyle korunuyor).

**Sıradaki adım**
- TestFlight sürümü.

---

## Adım 127 — TestFlight hazırlığı: gizlilik bildirimi ve şifreleme beyanı

2026-12-23

**Ne yapıldı**
- `App/Resources/PrivacyInfo.xcprivacy` eklendi. İzleme yok. Gerekçeli API: `UserDefaults` (`CA92.1`, yalnızca
  uygulamanın kendi verisi; kendi kodumuzda dosya zamanı, açılış süresi, disk alanı API'si yok). Toplanan veri: telefon,
  ad, kullanıcı kimliği, kesin konum, diğer kullanıcı içeriği (kayıtlı yer/plan, araç, oy); hepsi kullanıcıya bağlı,
  amaç uygulama işlevi. `App/` senkronize klasör olduğu için hedefe kendiliğinden girdi (proje dosyasına dokunulmadı).
- `App/Support/Info.plist`'e `ITSAppUsesNonExemptEncryption = false` (yalnızca HTTPS; App Store Connect her yüklemede
  şifreleme sorusu sormaz).
- Release, imzasız, gerçek cihaz için derlendi: başarılı. Paket içinde `PrivacyInfo.xcprivacy`, şifreleme anahtarı,
  konum izin metni (tr/en), sürüm 1.0 (1), `com.onsarj.Onsarj` doğrulandı; API adresi `testapi.onsarj.co/v1`.
- Test sunucusunda plan iki kez yeniden denendi (misafir, İstanbul → Ankara, 11:2x): ikisi de `status: succeeded` ama
  `feasibility: provider_unavailable`, yani plan hâlâ çıkmıyor (`X-Request-ID 2047dfdb-a502-46f2-9525-28c889e1918a`,
  `86634073-0dbd-43a3-bb7b-ca3f192803c9`).

**Dosyalar**
- Yeni: `App/Resources/PrivacyInfo.xcprivacy`
- Değişen: `App/Support/Info.plist`, `PROGRESS.md`

**Kararlar**
- Toplanan veri listesi kodun backend'e gönderdiğinden çıkarıldı; backend'in saklama süresi bilinmiyor. App Store
  Connect'teki "App Privacy" yanıtları bununla aynı tutulmalı (proje sahibi doğrular).

**Doğrulama**
- `plutil -lint` iki dosya: OK.
- `xcodebuild -configuration Release -destination generic/platform=iOS CODE_SIGNING_ALLOWED=NO build`: BUILD SUCCEEDED (2:56).
- `verify.sh quick`: lint 0:04 · build 0:19 · toplam 0:23, tümü geçti.

**Bilinen eksikler**
- Uygulama simgesi yok (`AppIcon` boş); yükleme simgesiz reddedilir. 1024×1024 görsel bekleniyor.
- Çalışma ağacındaki `project.pbxproj` hâlâ `GooglePlacesKit`'i bağlıyor; Release paketine Google Places kaynakları
  giriyor. Arşivden önce Xcode'da çıkarılmalı.
- Rıza (KVKK) listesi sunucuda boş, Release'te onay ekranı görünmüyor (Adım 125); iç test için engel değil.
- Test sunucusu plan üretemiyor (`provider_unavailable`); backend düzeltene kadar TestFlight'ta plan alınamaz.

**Sıradaki adım**
- Simge eklenince proje sahibiyle Xcode'dan Archive ve TestFlight yüklemesi.

---

## Adım 126 — Navigasyon: "Duraktan ayrıldınız" batarya kartı yenilendi
2026-12-23

**Ne yapıldı**
- `BatteryCheckCard` sadeleşti. Kartın yeni düzeni:
  - Üstte başlık ve açıklama, sağ üstte "×". "×", "Geç" ve "Vazgeç" yazan ikinci düğmenin yerini aldı; VoiceOver
    aynı etiketi okuyor.
  - Ortada ana sayfadaki araç kartıyla aynı büyük yüzde ve aynı batarya çubuğu var.
  - En altta tek ana düğme bulunuyor.
- Proje sahibinin isteği iki noktada uygulandı: −/+ düğmeleri ve başlıktaki batarya simgesi kaldırıldı.
- Ana sayfanın batarya çubuğu iki ekranda ortak kullanılsın diye `DesignSystem`'e taşındı:
  - `Components/BatteryLevelSlider`: yüzdeyi, dolgu rengini ve VoiceOver etiketini dışarıdan alıyor; davranışı
    aynı.
  - `PercentText.emphasized`: yüzde işaretini küçük yazıyor; araç kartından çıkarıldı.
- Şarj durağı kartı ("Şarj bitti") ve "Uğra" / "Buraya" kartındaki batarya sorusu da aynı çubuğa geçti (proje
  sahibinin onayı). Üç kart ortak `NavigationFeature/Components/BatteryPicker`'ı (büyük yüzde + çubuk) kullanıyor;
  −/+ satırı (`BatteryAdjustRow`) ve `batteryStep` silindi.
- Bant rengini `VehicleCard.batteryColor` ve `BatteryPicker.color` veriyor; eşikler Domain'de duruyor.
- Modelde −/+ işlevlerinin yerine `setCheckedBattery`, `setBattery` ve `setPlaceBattery` var; değeri 0…100'e
  çekiyorlar.
- Kullanılmayan `navigation.stop.battery.increase` ve `.decrease` metinleri silindi.

**Dosyalar**
- Eklenen:
  - `Packages/Features/Sources/NavigationFeature/Components/BatteryPicker.swift`
  - `Packages/Core/Sources/DesignSystem/Components/BatteryLevelSlider.swift` (HomeMapFeature'dan taşındı)
  - `Packages/Core/Sources/DesignSystem/PercentText.swift`
- Silinen: `HomeMapFeature/Components/BatteryLevelSlider.swift`, `NavigationFeature/Components/BatteryAdjustRow.swift`
- Değişen:
  - `HomeMapFeature/Components/VehicleCard.swift`
  - `NavigationFeature/Components/BatteryCheckCard.swift`
  - `NavigationFeature/NavigationScreenModel+Departure.swift`
  - `NavigationFeature/Components/StopActionCard.swift`, `Components/PlaceActionCard.swift`
  - `NavigationFeature/NavigationScreenModel.swift`, `NavigationScreenModel+Destination.swift`
  - `NavigationFeature/NavigationScreen.swift` (yalnızca kartların bağlantısı)
  - `Localizable.xcstrings`
  - `FeaturesTests/NavigationDepartureTests.swift`, `NavigationPlaceTests.swift`, `NavigationDestinationTests.swift`

**Kararlar**
- Ortak çubuk Domain'i bilmiyor; `DesignSystem` Domain'e bağımlı değil. Rengi bu yüzden çağıran veriyor.

**Doğrulama**
- `verify.sh quick` geçti: `lint 0:04 · build 0:17 · tests(Core) 0:04 · tests(Features) 0:30 · toplam 0:56`.
- Üç kartın açık tema görüntüsü geçici bir `ImageRenderer` testiyle alındı; test dosyası silindi.

**Bilinen eksikler**
- Kart canlı bir yolculukta denenmedi, çünkü sahte veride duraktan ayrılma durumu kurulmuyor.

**Sıradaki adım**
- Proje sahibinin görünüm geri bildirimi.

## Adım 125 — API 1.5.0: profilin Domain dışı kısmı, plan isteğinde sürüş profili, yasal metinler
2026-12-23

**Ne yapıldı**
- **6. adım (Domain onayı bekliyor, CLAUDE.md 2.6):**
  - Networking'e çok parçalı form gövdesi eklendi (`MultipartForm`, `APIRequest(form:)`, `contentType`).
  - `ProfileFeature/AvatarImage` fotoğrafı hazırlıyor: her biçimden (HEIC dahil) JPEG üretiyor, yönü düzeltiyor,
    uzun kenarı en çok 2048 piksel yapıyor, EXIF ve GPS'i atıyor, 5 MB sınırını aşınca kaliteyi düşürüyor.
  - `UserDTO` artık `given_name`, `family_name` ve `avatar_url` alanlarını okuyor. Yeni istekler: ad ve soyadla
    `PATCH /me`, `PUT` ve `DELETE /me/avatar`.
  - Sahte backend sözleşmedeki ad kurallarını (`FixtureNameUpdate`) ve fotoğraf sınırlarını
    (`FixtureAuthBackend+Avatar`) uyguluyor.
  - Bunların hiçbiri henüz ekrana bağlı değil.
- **7. adım:** Plan isteği `driving_profile_id`'yi (aracın etkin profili) her zaman açıkça gönderiyor. Yolda
  yeniden planlar profili koruyor. Sahte backend istekteki profili kullanıyor; araçta olmayan profili reddediyor.
- **8. adım:** Rıza akışı önceden vardı ve sözleşmeyle karşılaştırıldı. Yapılan iki düzeltme:
  - Sözleşmeye uymayan uzunluktaki sürüm atlanıyor (1–32 karakter).
  - Kayıt notu yalnızca listede olan belgeleri anıyor. Sunucu tek belge tanımlarsa diğerinin bağlantısı görünmüyor.
- **Bugünkü durum (liste `[]`):**
  - Kayıtta not görünmüyor ve rıza yazılmıyor.
  - "Şartlar güncellendi" çıkmıyor.
  - Pazarlama anahtarı gizli.
  - Uygulamada yedek metin ya da adres yok.
  - Belgeler tanımlanınca kayıtlı kullanıcılar onay ekranını görecek.

**Dosyalar**
- Eklenen:
  - `Packages/Core/Sources/Networking/MultipartForm.swift`
  - `Packages/Features/Sources/ProfileFeature/AvatarImage.swift`
  - `Packages/Services/Sources/AuthService/Fixtures/FixtureNameUpdate.swift`
  - `Packages/Services/Sources/AuthService/Fixtures/FixtureAuthBackend+Avatar.swift`
  - Testler: `ServicesTests/AccountProfileFixtureTests.swift`, `ServicesTests/PlanDrivingProfileTests.swift`,
    `FeaturesTests/AvatarImageTests.swift`
- Değişen:
  - Networking: `APIRequest.swift`, `APIClient.swift`, `Fixtures/FixtureTransport.swift` (hata alanı)
  - AuthService: `AuthRequests.swift`, `DTO/SessionDTO.swift`, `DTO/PhoneSignInDTOs.swift`,
    `Fixtures/FixtureAuthBackend.swift`
  - RoutePlanningService: `DTO/PlanCreateDTO.swift`, `Fixtures/FixtureRoutePlanServer.swift`,
    `Fixtures/FixtureRoutePlanBackend.swift`
  - EntitlementService: `DTO/AppConfigMapper.swift`, `DTO/AppConfigDTO.swift`,
    `Fixtures/FixtureAppConfigBackend.swift`
  - AuthFeature: `Components/SignUpConsentNotice.swift`
  - `Localizable.xcstrings` (`consent.signup.notice.terms`, `.privacy`)
  - Testler: `CoreTests/APIClientTests.swift`, `ServicesTests/RoutePlanTests.swift`,
    `ServicesTests/AppConfigProviderTests.swift`, `FeaturesTests/ConsentFeatureTests.swift`
  - Belgeler: `Docs/Backend/routes.md`, `account.md`, `api-1.5.0-uyum.md`

**Kararlar**
- Domain değişiklikleri yazılmadı. Proje sahibine sorulacak liste koordinatörde. Bu adımın ilgili kalemleri:
  `UserAccount`, `AccountRepository` ve `AccountRepositoryError` (6. adım), `RouteAvoidance.unpaved` (7. adım).
  8. adım Domain değişikliği gerektirmiyor.
- Eski hesapta ad ve soyad alanları bugünkü tahminle dolu geliyor. Sürücü bir alanı değiştirip kaydederse ikisi
  birlikte gidiyor; iki alan da kaydetmeden önce ekranda görünüyor (koordinatörün düzeltmesi).
- `422 driving_profile_id` "Rota planlanamadı" (`unavailable`) olarak gösteriliyor; profil başka cihazdan
  silinmişse olur.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓; Core 74, Services 233, Features 94 test geçti —
  `lint 0:04 · build 0:15 · tests(Core) 0:03 · tests(Features) 0:22 · tests(Services) 0:05 · toplam 0:49`.
- Henüz ekran olmadığı için UI testi koşulmadı.

**Bilinen eksikler**
- 6. adımın ekranı ve Domain kısmı: profil fotoğrafı, ad ve soyadın ayrı kaydı.
- 7. adım: `unpaved` ve plan sonucunda profilin gösterimi.
- `GET /app-config` dile göre değişiyor. Cihazdaki son bilinen yapılandırma dil değişince yenilenene kadar eski
  dilin adreslerini taşıyabilir.

**Sıradaki adım**
- Proje sahibinin Domain onayından sonra 6. adımın ekranı ve 7. adımın `unpaved` kısmı.

## Adım 124 — API 1.5.0 uyumu 5. adım: son planlar (`/me/recent-plans`)
2026-12-23

**Ne yapıldı**
- Kaydedilenler'in en altına "Son planlar" bölümü eklendi. Bölüm `GET /me/recent-plans?limit=20` ile en çok 20 satır
  gösteriyor, en yeni başta. Kartta başlık hedefin adı; altında güzergâh, süre, mesafe, şarj durağı sayısı ve
  "Planlandı: …" satırı var.
- Karta dokunmak Hedefler'i satırın noktalarıyla açıyor ve plan `POST /plans` ile kendiliğinden hesaplanıyor. İstek
  yeni bir `Idempotency-Key` alıyor; araç, batarya ve tercihler güncel. Adsız başlangıç "Benim konumum" sayılıyor.
- Üç nokta menüsünde "Aç" ve "Listeden kaldır" var. Kaldırmak `DELETE /me/recent-plans/{plan_id}` gönderiyor, onay
  sormuyor ve planı silmiyor. Kaldırma iyimser: `404` kaldırılmış sayılıyor, başka hatada satır yerine dönüyor.
- Bağlantı yokken: liste cihazda tutulmuyor. İlk yüklemede hata mesajı ve "Tekrar dene" çıkıyor. Liste önceden
  yüklendiyse eski liste kalıyor ve kırmızı bildirim çıkıyor. Misafir Kaydedilenler'e ulaşamıyor (K-30).
- Sahte backend başlatılan planları sunucu kurallarıyla tutuyor: aynı noktalar tek satır, yolda yeniden plan yok,
  en çok 20 satır.
- Plan kartı ortak oldu: `SavedPlanCard` yerine `PlanCard`. Kayıtlı plan ve son plan aynı görünümü kullanıyor;
  `SavedListModel` adlandırılamayan listeyi destekliyor.

**Dosyalar**
- Eklenen dosyalar:
  - Domain: `Packages/Domain/Sources/OnsarjDomain/Models/RecentPlan.swift`, `Protocols/RecentPlans.swift`.
  - RoutePlanningService: `RecentPlanRequests.swift`, `RemoteRecentPlans.swift`, `DTO/RecentPlanDTOs.swift`,
    `DTO/RecentPlanMapper.swift`, `Fixtures/FixtureRecentPlanBackend.swift`,
    `Fixtures/FixtureRoutePlanServer+Recent.swift`.
  - SavedPlacesFeature: `RecentPlansSection.swift`, `Components/PreviewRecentPlanList.swift`,
    `Components/PlanCard.swift`. Bu dosya `SavedPlanCard.swift`'in yerini aldı.
  - Testler: `ServicesTests/RecentPlansTests.swift`, `FeaturesTests/RecentPlansModelTests.swift`.
- Değişen dosyalar:
  - RoutePlanningService: `Fixtures/FixtureRoutePlanServer.swift` (son planlara kayıt, yolda yeniden plan hariç),
    `DTO/SavedPlanMapper.swift`.
  - SavedPlacesFeature: `SavedItemsView.swift`, `SavedItemsSources.swift`, `SavedListModel.swift`,
    `SavedListSources.swift`, `SavedItemMenus.swift`, `SavedText.swift`, `SavedPlansSection.swift`,
    `SavedPlan+RouteDraft.swift`, `SavedItemsPreviews.swift`.
  - App: `App/Composition/BackendDependencies.swift`, `AppDependencies.swift`,
    `App/Navigation/SavedItemsSheet.swift`, `DriveSavedPlacesSheet.swift`.
  - Diğer: `Localizable.xcstrings` (`saved.recent.*`), `OnsarjUITests/SavedPlansPresentationTests.swift`,
    `Docs/Backend/routes.md`, `README.md`, `api-1.5.0-uyum.md`.

**Kararlar**
- `POST /me/recent-plans/{id}/plans` kullanılmıyor. Satır `POST /plans` ile yeniden hesaplanıyor. Gerekçeler:
  - güncel araç, batarya ve tercihler geçerli olur;
  - silinmiş araç hatası (`422 user_vehicle_id`) doğmaz;
  - `RoutePlanRequest` değişmez.
  Gerekirse sonradan eklenebilir.
- Domain'e `RecentPlan` ve `RecentPlans` eklendi. Bu, adım 5 planının parçası. Hatalar `SavedPlanError` ile taşınıyor.
- Cihazda daha önce saklanan son plan yoktu; geçiş ya da veri silme gerekmedi.
- "Güncel değil" işareti yapılmadı. Karar proje sahibinde.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓.
  - Testler: Core ✓, Domain 83 ✓, Services 227 ✓ (son planlar dahil), Features ✓.
  - Süre: `lint 0:03 · build 0:24 · tests(Core) 0:04 · tests(Domain) 0:03 · tests(Features) 0:31 ·
    tests(Services) 0:03 · toplam 1:08`.
  - Yeni Features testleriyle tekrar: `lint 0:04 · build 0:09 · tests(Features) 0:18 · toplam 0:31`.
- `verify.sh ui SavedPlansPresentationTests` (iPhone 17): üç test ✓. Bunlardan biri yeni:
  `testRecentPlanOpenAndRemove` (son plan görünür, açılınca yeniden hesaplanır, tek satır kalır, listeden kaldırılır).
  Süre: `build 0:13 · ui 2:30 · toplam 2:43`.
- iOS 18 denetimi yapılmadı.

**Bilinen eksikler**
- Son planların satırında araç ve sürüş profili gösterilmiyor.
- Liste bağlantı yokken boş geliyor. Çevrimdışı önbellek K-06 ve K-26 kararına bağlı.

**Sıradaki adım**
- API 1.5.0 adım 6: profil (B-23). Domain `User` değişecek; onay gerekiyor.

## Adım 123 — API 1.5.0 uyumu 4. adım: canlı yolculuk (akış, tahmin, bekleyen plan, durak eylemleri)
2026-12-23

**Ne yapıldı**
- Canlı akış: `GET /journeys/{id}/events` (`journey`, `forecast`) `Last-Event-ID` ile dinleniyor; 5 dakikada kapanınca
  1 sn sonra yeniden bağlanılıyor. Akış açılamaz, koparsa, `429` dönerse ya da olaysız kapanırsa 15 sn'de bir
  `GET /journeys/{id}` yoklanıyor, 60 sn sonra akış yeniden deneniyor. Uygulama arka plana geçince akış ve yoklama
  duruyor (konum bildirimi sürüyor), ön plana dönünce yeniden açılıyor.
- Tahmin alt şeritte: etkin plana ait tahmin varsa varış saati ve sıradaki durağın bataryası ondan geliyor. Tahmin
  gelmezse son tahmin 5 dakika kullanılıyor, sonra planın değerlerine dönülüyor (değerler gidip gelmiyor).
  `below_reserve` görülürse plan başına bir kez yeni plan isteniyor ve öneri olarak sunuluyor.
- Sunucunun yazdığı bekleyen plan (`pending_plan_id`) `GET /plans/{id}` ile alınıp öneri kartında sunuluyor; sürücü
  onaylamadan uygulanmıyor, reddedilen plan bir daha kendiliğinden sunulmuyor.
- Batarya sunucuya bırakıldı: "Uğra", "Durağı atla", sapma ve rezerv uyarısı `soc_fraction` göndermiyor. `422`'de
  "Uğra"/"Buraya" yer kartında, "Durağı atla" batarya kartında soruyor; sapma ve rezerv bir kez istemci tahminiyle
  sessizce yineleniyor. "Şarj bitti" sürücünün değerini göndermeye devam ediyor.
- Bağlantı yokken biriken durak eylemleri cihaza yazılıyor ve navigasyon yeniden açılınca sırayla gönderiliyor.
  Sürücü düğmeye basmadan duraktan 300 m uzaklaşırsa durak temkinli kapanıyor (basmadıysa `skip_charger`, şarjdaysa
  `finish_charging`) ve sürüşü kesmeyen kart gerçek bataryayı soruyor; "Kaydet" ölçülmüş seviye olarak bildirip yeni
  plan istiyor.
- Sahte backend: `/events` ve `JourneyDetail.forecast`; tahmin plan fixture'ından son konuma göre hesaplanıyor.

**Dosyalar**
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/JourneyForecast.swift`,
  `Protocols/JourneyLiveUpdating.swift`; `Packages/Services/Sources/TripService/RemoteJourneyLiveUpdates.swift`,
  `DTO/JourneyForecastDTOs.swift`, `DTO/JourneyForecastMapper.swift`, `Fixtures/FixtureJourneyForecast.swift`;
  `RoutePlanningService/Fixtures/FixturePlanForecast.swift`; `Packages/Features/Sources/NavigationFeature/`
  `NavigationScreenModel+Live.swift`, `NavigationScreenModel+Replan.swift`, `NavigationScreenModel+Departure.swift`,
  `Components/BatteryCheckCard.swift`; testler `ServicesTests/JourneyLiveUpdatesTests.swift`,
  `FeaturesTests/NavigationLiveTests.swift`, `FeaturesTests/NavigationDepartureTests.swift`.
- Değişen: Domain `JourneyRepository.swift` (bekleyen eylemleri saklama), `JourneyReplanning.swift` (`pendingPlan`);
  TripService `JourneyLocalStore.swift`, `RemoteJourneyRepository.swift`, `JourneyMapper.swift`,
  `JourneyRequests.swift`, `Fixtures/FixtureJourneyBackend.swift`, `+Support.swift`; RoutePlanningService
  `RemoteRoutePlanner.swift`, `Fixtures/FixtureRoutePlanServer.swift`; NavigationFeature `NavigationScreenModel.swift`,
  `+Place.swift`, `+Destination.swift`, `JourneySync.swift`, `PositionReporter.swift`, `PlanUpdater.swift`,
  `NavigationSummary.swift`, `NavigationScreen.swift` (batarya kartı, `scenePhase`), `Components/PlaceActionCard.swift`
  (batarya sorusunda iki düğme); `App/Composition/BackendDependencies.swift`, `AppDependencies.swift`,
  `App/Navigation/DriveCoordinator.swift`; `Localizable.xcstrings` (`navigation.batteryCheck.*`); testler
  `NavigationFeatureTests.swift`, `NavigationPlaceTests.swift`, `NavigationDestinationTests.swift`,
  `NavigationReplanTests.swift`, `JourneyCheckpointTests.swift`; `Docs/Backend/journeys.md`, `README.md`,
  `api-1.5.0-uyum.md`.

**Kararlar**
- Domain eklemeleri (`JourneyForecast`, `JourneyLiveUpdating`, `JourneyReplanning.pendingPlan`, bekleyen eylem
  saklama) koordinatörün onayladığı adım 4 planının parçası.
- Akış `TripService`'te yazıldı; `LiveUpdateService` boş kaldı (yolculuk eşlemesi ve istekleri `TripService`'te,
  ikiye bölmek kopya üretirdi). Hedef değişmedi.
- Koordinatörün düzeltmeleri uygulandı: düğmeye basmadan ayrılış temkinli (şarj edilmemiş sayılır, batarya sorulur);
  sunucunun bekleyen planı öneri kartında. `finish_charging` sözleşmede batarya taşımıyor, sunucu planlanan seviyeyi
  varsayıyor; bu yüzden batarya kartı var.
- Batarya kartı ve yer kartındaki batarya sorusunun metni ve tasarımı proje sahibinin onayına açık.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Domain 83, Services 224, Features (canlı yolculuk, duraktan ayrılma, Uğra,
  Buraya dahil) ✓ — `lint 0:03 · build 0:10 · tests(Domain) 0:04 · tests(Features) 0:32 · tests(Services) 0:06 ·
  toplam 0:55`.
- `verify.sh ui` (iPhone 17): `testSavedPlaceAddStop`, `testGoHereSwitchesDestination`,
  `testDriveOpensNavigationAndEnds` ✓ — `build 0:12 · ui 1:55 · toplam 2:07`.
- iOS 18 denetimi ve simülatörde tahminin alt şeritte gözle görülmesi yapılmadı.

**Bilinen eksikler**
- Bağlantı yokken ekranda "güncel değil" işareti yok; tahmin 5 dakika sonra bırakılıp planın değerlerine dönülüyor.
- `on_route: false` için ayrı yeniden plan yok (sapma SDK'nın yeni rotasıyla ele alınıyor).
- Sunucunun bekleyen planı başka bir kart açıkken gelirse, bir sonraki `journey` olayına kadar sunulmuyor.
- Başka cihazdan bitirilen yolculuk (`journey` olayında bitmiş durum) navigasyonu kapatmıyor; akış bitiyor.

**Sıradaki adım**
- API 1.5.0 adım 5: son planlar (B-22).

## Adım 122 — Navigasyonda manevra kartı ve alt menü modernleşti

**Tarih:** 2026-12-23

**Ne yapıldı**
- Üstteki manevra kartı dolu siyah/beyaz zeminden bulanık, yarı saydam sistem malzemesine (`.regularMaterial`) geçti;
  ince kenar çizgisi (`Theme.borderSubtle`) ve yüzen öğelerin gölgesi (`Theme.shadowFloating`) eklendi. Metin
  `Theme.textPrimary`; "Saydamlığı Azalt" açıkken iOS malzemeyi kendiliğinden dolu zemine çevirir.
- Yön oku yumuşak, yuvarlatılmış bir karonun içine alındı (`Theme.infoSubtle` zemin, `Theme.onInfoSubtle` ok;
  `Radius.field`, iç boşluk `Spacing.md`). Ok `Typography.title` boyutunda; karo yazı boyutuyla birlikte büyür.
- Alt menünün simgeleri `Typography.sectionTitle`'dan `Typography.title`'a büyütüldü.
- Alt menüde arama çizgi hali (`AppIcon.search`) oldu; şarj, Kaydedilenler ve Ayarlar dolu kaldı (proje sahibi).
  Artık kullanılmayan `AppIcon.searchFilled` ve `tabler-search-filled` asset'i silindi.

**Dosyalar**
- Değişen: `Packages/Features/Sources/NavigationFeature/Components/ManeuverBanner.swift`,
  `Components/NavigationMenuBar.swift`, `NavigationMenuItem.swift`, `Packages/Core/Sources/DesignSystem/AppIcon.swift`
- Silinen: `DesignSystem/Resources/Media.xcassets/Tabler/tabler-search-filled.imageset`

**Kararlar**
- Yeni renk token'ı açılmadı; ok karosu mevcut `infoSubtle` çiftini (açık mavi, durum anlamı yok) kullanır ve rota
  rengiyle uyumludur.

**Doğrulama**
- `verify.sh quick`: lint 0:04 · build 0:32 · tests(Core) 0:06 · tests(Domain) 0:02 · tests(Features) 0:45 ·
  tests(Services) 0:12 · toplam 1:42. Geçti.
- `verify.sh ui NavigationPresentationTests/testMapControls` (iPhone 17, iOS 27), açık tema: build 0:11 · ui 1:00 ·
  toplam 1:11; koyu tema: build 0:09 · ui 0:58 · toplam 1:09. İkisi de geçti; ekran görüntüleriyle iki temada
  kart ve menü kontrol edildi.

**Ek düzeltme (proje sahibi, aynı gün)**
- Kartın gölgesi yarı saydam zeminin içinden görünüp yön oku karosu gölgeli gibi duruyordu. Gölge artık ayrı bir
  katmanda ve kartın kapladığı alan maskeyle oyuluyor; yalnızca kartın dışına düşüyor.
- Ok karosu daha yumuşak: yeni `Theme.infoSoft` zemini (açık `blue50`, koyu `blue950` %50), önceki zemin rengi
  `Theme.infoSubtle` artık karonun kenarlığı. Değişen: `SemanticColors.swift`, `ManeuverBanner.swift`.
- Doğrulama: `verify.sh quick` lint 0:04 · build 0:32 · tests(Core) 0:08 · tests(Features) 0:44 · toplam 1:28;
  `verify.sh ui NavigationPresentationTests/testMapControls` açık tema toplam 1:14, koyu tema toplam 1:10. Geçti.

**Bilinen eksikler**
- iOS 18 simülatöründe ayrıca bakılmadı; malzeme ve gölge iOS 17'den beri aynı API.

**Sıradaki adım**
- Proje sahibinin görsel geri bildirimi.

---

## Adım 121 — API 1.5.0 uyumu 3. adım: "Buraya" aynı yolculukta (`/replans` + `destination`)
2026-12-23

**Ne yapıldı**
- "Buraya" artık yeni yolculuk açıp eskisini iptal etmiyor. Aynı yolculuğa `POST /journeys/{id}/replans` gidiyor:
  güncel konum ve `destination`; `via` ve `soc_fraction` gönderilmiyor (batarya sunucuda tahmin ediliyor). Araç,
  tercihler ve kaçınılan istasyonlar etkin plandan sunucuda alınıyor.
- Yeni plan yine öneri kartında; "Uygula" ile `applied-plan` gönderiliyor, navigasyon aynı yolculukla yeniden başlıyor.
  Plan alınamazsa "Yeni plan alınamadı", uygulanamazsa "Yeni hedefe geçilemedi"; eski navigasyon sürüyor.
- `422` + `fields.soc_fraction` → yeni `RoutePlanError.batteryRequired`. Yer kartı açık kalıyor, "Batarya tahmin
  edilemedi..." yazısı ve ±5 batarya satırı çıkıyor (başlangıç: uygulamanın tahmini); "Buraya" yeniden basılınca istek
  bu değerle yineleniyor. Batarya satırı "Şarj bitti" kartıyla ortak bileşene alındı (`BatteryAdjustRow`).
- Sahte backend: `replans` `destination`'ı kullanıyor; `soc_fraction` yoksa `FixtureReplanBattery` tahmin ediyor,
  rotadan 30 km'den uzaksa `422 soc_fraction` dönüyor.
- Silinen: iki yolculuklu akış (`switchDestination`), `NavigationDestinationChanging`, `DriveDestinationPlanner`.

**Dosyalar**
- Eklenen: `Packages/Features/Sources/NavigationFeature/Components/BatteryAdjustRow.swift`,
  `Packages/Services/Sources/RoutePlanningService/Fixtures/FixtureReplanBattery.swift`.
- Değişen: `Packages/Domain/Sources/OnsarjDomain/Protocols/JourneyReplanning.swift` (batarya isteğe bağlı,
  `destination`), `Models/RoutePlanError.swift` (`batteryRequired`); `RoutePlanningService/DTO/JourneyReplanDTO.swift`,
  `RemoteRoutePlanner+Errors.swift`, `Fixtures/FixtureRoutePlanServer.swift`; `NavigationFeature/PlanUpdater.swift`,
  `NavigationScreenModel.swift`, `NavigationScreenModel+Destination.swift`, `NavigationScreenModel+Place.swift`,
  `NavigationScreen.swift`, `Components/PlaceActionCard.swift`, `Components/StopActionCard.swift`;
  `RoutePlanningFeature/PlanResultModel+Failure.swift`; `App/Navigation/DriveCoordinator.swift`;
  `Localizable.xcstrings` (`navigation.place.batteryQuestion`, iki yorum); testler `JourneyReplanTests.swift`,
  `NavigationDestinationTests.swift`, `NavigationPlaceTests.swift`, `NavigationReplanTests.swift`,
  `OnsarjUITests/NavigationPresentationTests.swift` (mesaj); `Docs/Backend/journeys.md`, `README.md`,
  `api-1.5.0-uyum.md`.
- Silinen: `NavigationFeature/NavigationDestinationChanging.swift`, `App/Navigation/DriveDestinationPlanner.swift`.

**Kararlar**
- Domain değişikliği (`JourneyReplanRequest.battery` isteğe bağlı + `destination`, `RoutePlanError.batteryRequired`)
  koordinatörün onayladığı adım 3 planının parçası.
- Batarya sorusu ayrı ekran değil, yer kartında; metin ve tasarım proje sahibinin onayına açık.
- "Uğra", sapma ve durak atlama kendi tahminini göndermeye devam ediyor (adım 4).
- journeys.md'deki "iki bitmemiş yolculuk" sorusu kapandı.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Core 10+73, Domain 83, Services 220, Features 90 test ✓ —
  `lint 0:03 · build 0:11 · tests(Core) 0:04 · tests(Domain) 0:02 · tests(Services) 0:05 · toplam 1:25` (o koşuda
  Features Mapbox gerektiren bir testle çöktü, test çıkarıldı); son koşu `lint 0:04 · build 0:08 ·
  tests(Features) 0:19 · toplam 0:32`.
- `verify.sh ui NavigationPresentationTests/testGoHereSwitchesDestination` (iPhone 17, iOS 27) ✓ —
  `build 0:13 · ui 0:54 · toplam 1:07`. Karaman'a "Buraya" → öneri kartı → "Uygula" → "Yeni hedefe yönlendiriliyor".

**Bilinen eksikler**
- Batarya sorusu kartı birim testle doğrulandı, ekranda (UI testi ya da ekran görüntüsü) görülmedi.
- Başarılı "Uygula"nın birim testi yok (navigasyon oturumu Mapbox anahtarı istiyor); UI testi kapsıyor.
- iOS 18 denetimi yapılmadı.

**Sıradaki adım**
- API 1.5.0 uyumu 4. adım: canlı yolculuk (SSE / yoklama), "Uğra" ve sapmada `soc_fraction`'ın bırakılması.

## Adım 120 — API 1.5.0 uyumu 2. adım: haritada dokunulan yerin ayrıntısı backend'den
2026-12-23

**Ne yapıldı**
- Haritada dokunulan yerin kartındaki ayrıntı artık `GET /places/details`'ten geliyor (B-32). Kart davranışı aynı:
  kısa açılır, gösterge döner; bilgi gelince büyür; `404`, hata ya da boş yanıtta kısa kalır.
- Gösterilenler: fotoğraf şeridi (her fotoğrafın altında yazar ve lisans), puan, açık/kapalı ve haftalık saatler (ya da
  ham metin ve saat kaynağı), adres, telefon, web sitesi; en altta `attributions`. Yorumlar ve oy sayısı gösterilmez
  (backend hep boş verir). Yüklenemeyen fotoğraf sessizce gizlenir. Yanıt cihazda saklanmaz.
- Domain'e `PlaceDetails` modelleri ve `PlaceDetailsProviding` protokolü; Services'e DTO, eşleyici, `RemotePlaceDetails`
  ve DEBUG fixture (Anıtkabir, Bilkent Şehir Hastanesi).
- Commit edilmemiş Google Places UI Kit bağlantısı kaldırıldı: `PlaceDetailsDependencies.swift`, Info.plist anahtarı,
  `Secrets.xcconfig.template` ve `ci_post_clone.sh` satırları (üçü HEAD ile aynı), SwiftLint kuralı, `verify.sh` test
  listesi. Yedek `git stash` içinde (`google-ayrim-gecici`), silinmedi. ADR-0001 "yerini başka karara bıraktı" yapıldı.
- `AppIcon`'a `phone` ve `website` (Tabler `phone`, `world`) eklendi; 5 yeni metin (tr+en).

**Dosyalar**
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/PlaceDetails.swift`, `.../Protocols/PlaceDetailsProviding.swift`;
  `Packages/Services/Sources/PlaceService/DTO/PlaceDetailsDTO.swift`, `PlaceDetailsMapper.swift`,
  `RemotePlaceDetails.swift`, `Fixtures/FixturePlaceDetails.swift`;
  `Packages/Features/Sources/PlaceDetailFeature/PlaceDetailsModel.swift`, `PlaceDetailText.swift`,
  `PlaceDetailsSection.swift`, `Components/PlacePhotoStrip.swift`, `Components/PlaceInfoRows.swift`;
  `Tabler/tabler-phone.imageset`, `Tabler/tabler-world.imageset`; testler `RemotePlaceDetailsTests.swift`,
  `PlaceDetailsModelTests.swift`.
- Değişen: `PlaceRequests.swift`, `FixturePlaceBackend.swift`, `PlaceDetailView.swift` (yorum), `AppIcon.swift`,
  `Localizable.xcstrings`, `App/Composition/BackendDependencies.swift`, `AppDependencies.swift`,
  `App/.../MapSheetContent.swift`, `App/RootView.swift`, `App/Navigation/AppRouter.swift`, `.swiftlint.yml`,
  `Tooling/Scripts/verify.sh`, `Docs/Backend/places.md`, `README.md`, `api-1.5.0-uyum.md`,
  `Docs/Decisions/ADR-0001-google-places-ui-kit.md`.
- Silinen: `App/Composition/PlaceDetailsDependencies.swift`.

**Kararlar**
- `mapbox_id` gönderilmiyor: harita simgesine dokununca kimlik gelmiyor; eşleştirme ad + konumla sunucuda.
- Navigasyondaki yer kartı değişmedi (koordinatörün talimatı).
- `Config/Secrets.xcconfig`'teki Google anahtarına dokunulmadı; silmek proje sahibinde.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Features 3 test ✓ — `lint 0:04 · build 0:09 · tests(Features) 0:16 · toplam 0:29`.
- Aynı adımda önceki koşu: Core 10+73, Domain 83, Services 217 test ✓ —
  `lint 0:03 · build 0:10 · tests(Core) 0:07 · tests(Domain) 0:04 · tests(Services) 0:05 · toplam 0:29`.
- iPhone 17 (fixture): Anıtkabir simgesinde kart büyüdü, puan ve fotoğraf atfı göründü; uzaktaki aynı adlı park
  etiketinde (404) kısa kaldı.

**Bilinen eksikler**
- `Packages/GooglePlacesKit/` klasörü ve proje dosyasındaki `PlaceDetailsKit` bağlantısı duruyor; proje sahibi Xcode'dan
  çıkarınca klasör ve `.swiftlint.yml`'deki `.build` hariç tutması silinecek. Uygulama bu ara halde derleniyor.
- Yüklenemeyen fotoğrafın simülatörde gizlendiği ve kaydırılmış kartın tamamı ekran görüntüsüyle doğrulanamadı
  (simülatör başka oturumca yeniden başlatıldı); model testi gizlemeyi kapsıyor.
- UI testi koşulmadı (proje sahibi test zamanını söyleyecek).

**Sıradaki adım**
- API 1.5.0 uyumu 3. adım: "Buraya".

## Adım 119 — API 1.5.0: sözleşme farkı, uyum planı ve 1. adım (bitiş nedeni, terk edilen yolculuk)

Tarih: 2026-12-23

**Ne yapıldı**
- `Docs/Backend/onsarj-api.json`'ın 1.5.0 olduğu ve backend'in mobil özetiyle uyuştuğu doğrulandı; 1.4.0'a (son commit)
  göre fark şema şema çıkarıldı. Kaldırılan uç ya da şema yok; bugünkü istemciyi bozan değişiklik yok.
- Sekiz adımlık uyum sırası ve her adımın kısa planı `Docs/Backend/api-1.5.0-uyum.md`'ye yazıldı.
- `JourneyDTO`'ya `end_reason` eklendi (cihazdaki kayıtta da saklanır). Davranış `state`'e göre kalır: `abandoned` ve
  `replaced`'da `state` `cancelled` olduğu için açılıştaki sürdürme sorusu sunucunun kapattığı yolculuğu sormaz, cihazdaki
  yolculuk kaydı ve plan kopyası silinir. Domain değişmedi.
- `FixtureJourneyBackend` sözleşmedeki kuralı uyguluyor: bitişte `end_reason` (durumun adı); `created`/`navigating`'de
  12 saat, `at_charger`/`charging`/`paused`'da 36 saat haber gelmezse her istekten önce `cancelled` + `abandoned`.
- `yanki.wav` denetlendi: `App/Resources/Sounds/` altında, depoda kayıtlı ve derlenen `Onsarj.app`'in kökünde
  (16 bit PCM, 0,84 sn). `PushNotifications` modülü boş olduğu için yeni yük biçimi (`type`, `target {screen, id}`,
  `notification_id`) yalnızca `Docs/Backend/notifications.md`'ye yazıldı.

**Dosyalar**
- Eklenen: `Docs/Backend/api-1.5.0-uyum.md`, `Docs/Backend/notifications.md`
- Değişen: `Packages/Services/Sources/TripService/DTO/JourneyDTOs.swift`,
  `Packages/Services/Sources/TripService/Fixtures/FixtureJourneyBackend.swift`,
  `Packages/Services/Sources/TripService/Fixtures/FixtureJourneyBackend+Support.swift`,
  `Packages/Services/Tests/ServicesTests/JourneyRepositoryTests.swift`, `Docs/Backend/journeys.md`,
  `Docs/Backend/README.md`, `PROGRESS.md`

**Kararlar ve açık noktalar**
- `end_reason` Domain'e taşınmadı: bugün onu gösteren ekran yok (yolculuk geçmişi yazılmadı). Gerekirse Domain değişikliği
  olarak sorulur.
- CLAUDE.md K-09 bildirim yükünü eski adlarla (`tip`, `hedef: {ekran, id}`) anlatıyor; karar defterini proje sahibi
  güncellemeli.
- Proje sahibine soru: bağlantı yokken açılışta cihazdaki yolculuk 12/36 saatten eskiyse (sunucu büyük olasılıkla
  kapatmıştır) sürdürme yine sorulsun mu? Bugün soruluyor; navigasyon cihazda sürer, sunucuya giden eylemler atlanır.
- `unpaved`: istemci tanımadığı kaçınmayı atıyor, tercih kaydedilirse başka cihazın seçtiği `unpaved` silinir (adım 7).

**Doğrulama**
- `swift test --filter JourneyRepositoryTests` (Services): 6 test geçti (2 yeni: terk edilen yolculuk, bitiş nedeni).
- `Tooling/Scripts/verify.sh quick`: lint ✓, derleme ✓, Services 211 test ✓ —
  `lint 0:04 · build 0:10 · tests(Services) 0:06 · toplam 0:21`.
- UI testi koşulmadı: yeni ekran ya da akış yok.

**Bilinen eksikler**
- `GET /journeys/{id}` artık `forecast` taşıyor; istemci okumuyor (adım 4). `replaces_journey_id` gönderilmiyor (adım 3).

**Sıradaki adım**
- Adım 2: haritada dokunulan yerin ayrıntısı (`GET /places/details`) ve Google kartının kaldırılması
  (`api-1.5.0-uyum.md`).

---

## Adım 118 — Ana sayfadaki "Araç ekle" düğmesi sadeleşti

Tarih: 2026-12-23

**Ne yapıldı**
- Araç yokken görselin altındaki siyah birincil düğme (`PrimaryButton`) kaba bulunduğu için, görsel gelmeden önceki açık
  gri düğmeye (`ActionTileButton`) dönüldü: zemin `Theme.backgroundCard` (açıkta gri, koyuda koyu gri), yazı
  `Theme.textPrimary`, `Typography.buttonSmall`, yükseklik en az 44 pt.
- Düğmenin zemini kartla aynı ton olduğundan araç yok halinde gri kart zemini kaldırıldı; görsel doğrudan sayfa zemininde,
  düğme altında. Görselle düğme arası `Spacing.md`'ye indi, kartın ek iç boşlukları kalktı.
- Çok büyük yazı boyutunda görsel yine gizlenir, yalnızca düğme kalır. `ActionTileButton` yeniden kullanımda.

**Dosyalar**
- Değişen: `Packages/Features/Sources/HomeMapFeature/Components/VehicleCard.swift`

**Kararlar**
- "Önceki versiyonun rengi" Adım 112'den önceki düz "Araç ekle" düğmesinin rengi olarak okundu.

**Doğrulama**
- `swiftlint` (VehicleCard.swift) temiz; `verify-ios.sh --package Features` geçti (5:10).
- `verify.sh quick` (iPhone 17): lint ✓, derleme ✓; Core, Features, GooglePlacesKit ve Services testleri bu içerikle
  daha önce geçtiği için atlandı. Süre: `lint 0:03 · build 0:09 · toplam 0:12`. İlk koşu, o sırada başka bir görevin
  düzenlediği `FixtureJourneyBackend.swift` yüzünden derlemede kaldı; dosya tamamlanınca geçti.
- Ekran görüntüleri simge görevinin kurulumunda alınıyor.

**Bilinen eksikler**
- `GaragePresentationTests/testEmptyGarageOpensBrandsDirectly` yeniden koşulmadı (erişilebilirlik etiketi "Araç ekle"
  değişmedi).

**Sıradaki adım**
- Proje sahibinin onayıyla commit.

---

## Adım 117 — Harita düğmelerinde ve navigasyon alt menüsünde dolu simgeler

Tarih: 2026-12-22

**Ne yapıldı**
- Proje sahibinin isteğiyle harita üzerindeki yüzen düğmelerin ve navigasyonda haritaya dokununca altta çıkan menünün
  simgeleri Tabler'ın dolu (`-filled`) haline geçti.
- Harita düğmeleri: şimşek (`nearbyChargers`) `bolt` dolu; konumuma dön (`recenter`) `navigation` dolu. Dönüş davranışı
  aynı: takipte uç yukarı, harita kayınca 45° sağ üste. Konumuma dön ana haritada, navigasyonda ve haritadan yer seçmede
  aynı simge olduğu için üçünde de dolu.
- Navigasyon alt menüsü: arama `search` dolu, şarj `bolt` dolu, kaydedilenler `bookmark` dolu (`savedSelected`),
  ayarlar `settings` dolu. `AppIcon`'a `searchFilled`, `chargerFilled`, `settingsFilled` eklendi; aramadaki,
  ayarlardaki ve diğer ekranlardaki çizgi halleri değişmedi.
- Çizgiden oluşan simgeler (menü `menu-2`, yakınlaştır `plus`, uzaklaştır `minus`, kapat `x`) değişmedi: Tabler'ın
  `menu-2`, `plus`, `x` dolu halleri çizgi haliyle birebir aynı, `minus`'un dolu hali yok.

**Dosyalar**
- Eklenen: `DesignSystem/Resources/Media.xcassets/Tabler/tabler-bolt-filled.imageset`, `tabler-search-filled.imageset`,
  `tabler-settings-filled.imageset`
- Değişen: `DesignSystem/AppIcon.swift`, `NavigationFeature/NavigationMenuItem.swift`

**Kararlar**
- Dolu simge yerleri proje sahibinin belirlediği yerlerle sınırlı (CLAUDE.md 6.9). Haritadaki istasyon pinlerine dokunulmadı.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Core 83 test ✓, Features 91 test ✓; GooglePlacesKit atlandı (aynı içerik).
  Süre: `lint 0:03 · build 0:21 · tests(Core) 0:05 · tests(Features) 0:50 · toplam 1:19`.

**Bilinen eksikler**
- Uygulama içi ekran görüntüleri simülatöre yeniden kurulum gerektirdiği için proje sahibinin onayını bekliyor.

**Sıradaki adım**
- Proje sahibinin uygulamada kontrolü; commit onayı.

---

## Adım 116 — Simge seti Lucide'dan Tabler Icons'a geçti

Tarih: 2026-12-22

**Ne yapıldı**
- Uygulamadaki 87 Lucide simgesinin tamamı Tabler Icons (@tabler/icons 3.61.0, MIT) karşılığıyla değişti
  (proje sahibinin kararı, 2026-12-22). Karşılığı olmayan simge kalmadı; Lucide uygulamadan tamamen çıktı.
- Çizgi (outline) hali kullanıldı. Bugün dolu görünen beş yer (yer imi, kalp, yıldız, bayrak, yol tarifi oku)
  Tabler'ın dolu (`-filled`) haliyle kaldı. Başka dolu simge yok; hangilerinin dolu olacağını proje sahibi söyleyecek.
- Aynı anlamda birden çok Tabler simgesi varken daha modern olan seçildi (ev `smart-home`, şarj durağı
  `charging-pile`, manevralar `arrow-bear-*`, `u-turn-left`, `arrow-rotary-straight`, `arrow-merge`). U dönüşü
  artık "geri al"dan ayrı bir simge (önce ikisi de `undo-2` idi), bu yüzden asset sayısı 88.
- "Konumuma dön" Tabler `navigation` (içi boş): takipte uç yukarı, harita kayınca 45° sağ üste; davranış değişmedi.
- Simgeler `Media.xcassets/Tabler/` klasöründe (`tabler-<ad>`). Klasör adı bilerek `Icons` değil: `.gitignore`'daki
  `Icon?` kalıbı `Icons`'a uyuyor (Adım 115 bulgusu); yeni klasör bu kalıba uymadığı için dosyalar git'te görünür.
  SVG'ler Xcode için sadeleştirildi: `currentColor` → `#000000`, `class` ve görünmez 24×24 çerçeve yolu çıkarıldı.
- Hakkında > Açık kaynak lisansları'nda Lucide yerine Tabler Icons (MIT) var. CLAUDE.md 6.9 Tabler'a göre güncellendi.

**Eski → yeni adlar** (Lucide → Tabler)

- `arrow-right` → `arrow-right`
- `arrow-up-down` → `arrows-down-up`
- `arrow-up-left` → `arrow-bear-left`
- `arrow-up-right` → `arrow-bear-right`
- `arrow-up` → `arrow-up`
- `ban` → `ban`
- `banknote` → `cash`
- `battery-charging` → `battery-charging`
- `battery-medium` → `battery-2`
- `bed-double` → `bed`
- `bookmark` → `bookmark`
- `bookmark-fill` → `bookmark` (dolu)
- `briefcase` → `briefcase`
- `car` → `car`
- `check` → `check`
- `chevron-down` → `chevron-down`
- `chevron-left` → `chevron-left`
- `chevron-right` → `chevron-right`
- `circle-alert` → `alert-circle`
- `circle-check` → `circle-check`
- `circle-user` → `user-circle`
- `circle-x` → `circle-x`
- `clock` → `clock`
- `coffee` → `coffee`
- `copy` → `copy`
- `corner-up-left` → `corner-up-left`
- `corner-up-right` → `corner-up-right`
- `credit-card` → `credit-card`
- `ellipsis-vertical` → `dots-vertical`
- `ellipsis` → `dots`
- `flag-fill` → `flag` (dolu)
- `flag` → `flag`
- `grip-horizontal` → `grip-horizontal`
- `hand-heart` → `heart-handshake`
- `heart-fill` → `heart` (dolu)
- `heart` → `heart`
- `history` → `history`
- `house` → `smart-home`
- `id-card` → `id`
- `info` → `info-circle`
- `leaf` → `leaf`
- `locate-fixed` → `current-location`
- `log-out` → `logout`
- `map-pin-pen` → `map-pin-cog`
- `map-pin` → `map-pin`
- `map` → `map`
- `menu` → `menu-2`
- `merge` → `arrow-merge`
- `milestone` → `road`
- `minus` → `minus`
- `monitor-smartphone` → `devices`
- `mosque` → `building-mosque`
- `navigation-2-fill` → `navigation` (dolu)
- `navigation-2` → `navigation`
- `nfc` → `nfc`
- `pencil` → `pencil`
- `pill` → `pill`
- `plug-zap` → `charging-pile`
- `plus` → `plus`
- `rabbit` → `rocket`
- `refresh-cw` → `refresh`
- `rotate-ccw` → `arrow-rotary-straight`
- `route` → `route`
- `search` → `search`
- `settings` → `settings`
- `share` → `share-2`
- `shield-check` → `shield-check`
- `ship` → `ship`
- `shopping-cart` → `shopping-cart`
- `signpost` → `sign-right`
- `sliders-horizontal` → `adjustments-horizontal`
- `smartphone` → `device-mobile`
- `split` → `arrow-fork`
- `square-arrow-out-up-right` → `external-link`
- `square-parking` → `parking`
- `star-fill` → `star` (dolu)
- `toilet` → `toilet-paper`
- `toy-brick` → `horse-toy`
- `trash-2` → `trash`
- `triangle-alert` → `alert-triangle`
- `undo-2` → `arrow-back-up` (geri al), `u-turn-left` (U dönüşü)
- `user-round` → `user`
- `utensils` → `tools-kitchen-2`
- `wifi` → `wifi`
- `x` → `x`
- `zap` → `bolt`
- `zoom-in` → `zoom-in`

**Dosyalar**
- Eklenen: `Packages/Core/Sources/DesignSystem/Resources/Media.xcassets/Tabler/` (88 imageset),
  `Packages/Features/Sources/ProfileFeature/Resources/license-tabler.txt`
- Değişen: `Packages/Core/Sources/DesignSystem/AppIcon.swift` (`Source.lucide` → `Source.tabler`, belge yorumları),
  `Packages/Features/Sources/ProfileFeature/OpenSourceLicense.swift`, `CLAUDE.md` (6.9)
- Silinen: `Packages/Core/Sources/DesignSystem/Resources/Media.xcassets/Icons/` (87 Lucide imageset),
  `Packages/Features/Sources/ProfileFeature/Resources/license-lucide.txt`

**Kararlar**
- Simge kaynağı Tabler Icons (proje sahibi, 2026-12-22). Çizgi varsayılan; dolu hal yalnızca proje sahibinin
  belirlediği yerlerde.
- Açık: `.gitignore`'daki `Icon?` satırı değişmedi; proje sahibinin cevabı bekleniyor. Yeni klasör adı sayesinde bu
  görev için gerekmiyor.

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Core 83 test ✓, Features 38 test ✓; GooglePlacesKit aynı içerikle geçtiği için
  atlandı. Süre: `lint 0:04 · build 0:25 · tests(Core) 0:05 · tests(Features) 0:35 · toplam 1:10`.
- Eski ve yeni simgeler yan yana çizilip tek tek gözle karşılaştırıldı.

**Bilinen eksikler**
- Uygulama içi açık/koyu tema ekran görüntüleri, iPhone 17 simülatörüne yeniden kurulum gerektirdiği için proje
  sahibinin onayını bekliyor.
- `AuthFeature` içinde üç doğrudan `Image(systemName:)` kullanımı var (`PhoneNumberField`, `CountryPicker`); 6.9'a
  aykırı ama bu görevden önce de vardı, dokunulmadı.

**Sıradaki adım**
- Proje sahibinin söyleyeceği yerlerde dolu simgelerin eklenmesi.

---


## Adım 115 — "Konumuma dön" simgesi takip durumunu gösteriyor; commit ayrımı

Tarih: 2026-12-22

**Ne yapıldı**
- "Konumuma dön" düğmesinin simgesi Lucide `locate-fixed` (artı işareti) yerine `navigation-2` (üçgen ok) oldu.
  Çizgi simge; dolu hali kullanılmadı (proje sahibi istemeden doldurulmaz).
- Kamera konumu izlerken sivri uç yukarı (0°) bakar. Kullanıcı haritayı kaydırıp izlemeyi bozunca simge 45° dönerek
  sağ üste bakar. Düğmeye basılınca yeniden yukarı döner. Geçiş dönme hareketiyledir; "Hareketi azalt" açıkken anında.
- `FloatingMapButton`'a `iconRotation` ve `recenterRotation(isFollowing:)` eklendi. Aynı kural üç yerde kullanılıyor:
  - ana harita: `MapCamera.isFollowingUser`;
  - navigasyon: `NavigationCameraControl.isFollowing`;
  - haritadan yer seçme: `MapCamera.isFollowingUser`.
- Commit ayrımı (proje sahibinin onayıyla, `api` dalı): Adım 101–114 ve bu adım commit'e girdi. Google yer kartı
  bilerek dışarıda kaldı ve çalışma alanında duruyor. Dışarıda kalanlar:
  - Adım 109–110'un Google kısmı ve ana haritadaki yer kartı bağlantısı: `Packages/GooglePlacesKit/`,
    `App/Composition/PlaceDetailsDependencies.swift`, `App/Navigation/MapSheetContent.swift`,
    `App/Navigation/AppRouter.swift`, `App/RootView.swift`, `HomeMapView`'daki `onPlaceTapped`.
  - Anahtar ve yapılandırma: `App/Composition/AppDependencies.swift`, `BackendDependencies.swift`
    (`isFixtureRequested`), `App/Support/Info.plist`, `Config/Secrets.xcconfig.template`,
    `ci_scripts/ci_post_clone.sh`.
  - Proje ve araçlar: `Onsarj.xcodeproj` (paket bağlantısı), `Package.resolved`, `.swiftlint.yml`,
    `Tooling/Scripts/verify.sh`, `Docs/Decisions/ADR-0001-google-places-ui-kit.md`.
  - Adım 108'in Google'sız kısmı commit'te: yere dokunma (`PlaceTapLayer`), navigasyondaki yer kartı ve
    `PlaceDetailView`. Ana harita yer simgesine dokunmaya bu commit'te kapalıdır.

**Dosyalar**
- Eklenen: `DesignSystem/Resources/Media.xcassets/Icons/lucide-navigation-2.imageset/`,
  `Packages/Core/Tests/CoreTests/RecenterRotationTests.swift`
- Değişen: `DesignSystem/AppIcon.swift`, `DesignSystem/Components/FloatingMapButton.swift`,
  `HomeMapFeature/Components/RecenterButton.swift`, `HomeMapFeature/HomeMapView.swift`,
  `NavigationFeature/Components/NavigationMapControls.swift`, `SearchFeature/Components/MapPinPickerView.swift`

**Doğrulama**
- Commit'e giren hal tek başına doğrulandı; Google dosyaları bu sırada geçici olarak kenara alındı.
  - `verify.sh quick`: lint ✓, derleme ✓, Core 83 test ✓, Features 79 test ✓. MapboxKit ve Services aynı içerikle
    daha önce geçtiği için atlandı. Süre: `lint 0:03 · build 0:11 · tests(Core) 0:08 · tests(Features) 0:44 · toplam 1:08`.
  - `verify.sh ui NavigationPresentationTests` (iPhone 17, iOS 27): geçti. Süre: `build 0:11 · ui 5:07 · toplam 5:19`.
- Bulgu: `.gitignore`'daki `Icon?` kalıbı (macOS'un `Icon\r` dosyası için) `Icons` klasörüne de uyuyor. Bu yüzden
  `DesignSystem/Resources/Media.xcassets/Icons` altındaki Lucide simgelerinin hiçbiri depoda değildi; temiz bir
  kopyada simgeler boş çizilirdi. Klasör bu commit'e `git add -f` ile eklendi. `.gitignore` değiştirilmedi; kalıbın
  düzeltilmesi proje sahibine bırakıldı.

**Bilinen eksikler**
- iOS 18 denetimi yapılmadı (tek simülatör kuralı).

**Sıradaki adım**
- Google yer kartı için proje sahibinin kararı (ADR-0001, K-02).

---

## Adım 114 — Navigasyonda şarj durakları: kaydırmalı kart şeridi

**Tarih:** 2026-12-22

**Ne yapıldı**
- Alt menüdeki "Şarj" artık sayfa açmıyor; alt şeritte (yer kartının yerinde) kalan şarj duraklarının yana kaydırılan kartları açılıyor. Kaydırma davranışı "Haritada plan" şeridiyle aynı (sonraki kartın kenarı görünür, kart hizalı durur). Proje sahibinin onayı (2026-12-22).
- Kartta yalnızca istasyon adı, tahmini varış (sıradaki durağa canlı kalan süreye göre kaydırılmış), varıştaki batarya ve birden çok durakta sıra ("2 / 5"). Şarj süresi, güç ve "Sıradaki" etiketi sürüşte dikkat dağıtmasın diye kaldırıldı. Tek durakta kaydırma ve sıra yok.
- Açılışta sıradaki durak seçili, harita ona odaklanıyor; her kaydırmada harita o durağa odaklanıyor. Şerit planı değiştirmiyor.
- Şerit X ile, 8 sn dokunulmayınca (kaydırma ve haritaya dokunuş süreyi baştan başlatır) ya da bir kart karar beklemeye başlayınca (durağa varış, öneri, yer kartı) kapanıyor; kamera sürücüyü izlemeye dönüyor. Şerit açıkken alt menü gizli.
- Menü sayfaları ayrı bir tip oldu (`NavigationMenuPage`: Ara, Kaydedilenler, Ayarlar); "Şarj"ın sayfası yok (`NavigationMenuItem.page == nil`).

**Dosyalar**
- Yeni: `Packages/Features/Sources/NavigationFeature/ChargeStopsBrowser.swift`, `Components/ChargeStopsStrip.swift`
- Silinen: `Packages/Features/Sources/NavigationFeature/Components/ChargeStopsPage.swift`
- Değişen:
  - `NavigationFeature/NavigationScreenModel+Charging.swift` (şerit açma, seçme, kapama; `ChargeStopItem` sadeleşti), `NavigationScreenModel.swift` (`chargeStops`, `allowsMenu`), `NavigationScreenModel+Place.swift` (yer kartı şeridi kapatır), `NavigationScreen.swift`, `NavigationMenuItem.swift` (`page`, `NavigationMenuPage`; bağlamdan `chargeStopsPage` kalktı), `NavigationText.swift` (kullanılmayan `power` silindi)
  - `App/Navigation/DrivePresenter.swift` (menü sayfaları `NavigationMenuPage` ile)
  - `Localizable.xcstrings`: `navigation.charging.position` eklendi; `navigation.charging.duration`, `.next`, `.focusHint` silindi
  - `Packages/Features/Tests/FeaturesTests/NavigationChargingTests.swift`, `OnsarjUITests/NavigationPresentationTests.swift` (`testChargingStopsFocus` şeride göre)

**Kararlar**
- Plan ekranının kartı (`ChargeStopCard`) kullanılmadı: `RoutePlanningFeature`'da ve özellik modülleri birbirini import etmez (5.3); içeriği de farklı (sürüşte daha az bilgi). Görünüm ve kaydırma aynı ölçülerle yazıldı.
- Dokunulmadan kapanma süresi 8 sn (harita düğmelerinin 5 sn'sinden uzun: kartı okumaya zaman kalsın).

**Doğrulama**
- `verify.sh quick`: lint 0:05 · build 0:14 · tests(Core) 0:05 · tests(Features) 0:37 · tests(MapboxKit) 0:25 · tests(Services) 0:05 · toplam 1:32. Geçti. Son çalıştırma: lint 0:03 · build 0:08 · toplam 0:11.
- `verify.sh ui NavigationPresentationTests/testChargingStopsFocus` (iOS 27, iPhone 17; proje sahibinin izniyle): build 0:13 · ui 0:55 · toplam 1:09. Geçti (Antalya → Gaziantep, 4 şarj durağı: "1 / 4" → kaydırınca "2 / 4", harita durağa odaklandı; X şeridi kapattı, kamera takibe döndü). iOS 18 denetimi yapılmadı (ikinci simülatör açılmıyor).

**Bilinen eksikler**
- Kartlar açılış anındaki duraklarla kalır; şerit açıkken varış saatleri yenilenmez (8 sn içinde kapanır).

**Sıradaki adım**
- Proje sahibinin cihazda incelemesi; commit onayı.

## Adım 113 — "Plan bulunamadı" teşhisi ve sürüş haritasının açılışı

Tarih: 2026-12-22

**Ne yapıldı**
- Teşhis: "Bu rota için plan bulunamadı" yalnızca backend planı `no_feasible_plan_found` + `no_road_route` ile
  bitirdiğinde çıkıyor; zaman aşımı, 429, bağlantı, menzil ve araç yokluğunun kendi mesajları var. Backend bu uyarıyı
  nokta yola 5 km'den uzaksa, karayolu yoksa ya da nokta hizmet bölgesi dışındaysa veriyor. En olası neden (ölçülmedi):
  planın başlangıcı cihaz konumu, simülatör konumu Türkiye dışında ya da yoldan uzakken plan istenmesi.
- Plan çıkmayan her iş artık `routePlanning` günlüğüne tek satırla yazılıyor: planın kimliği, `feasibility`, uyarı
  kodları (`RoutePlanMapper.infeasibilitySummary`); konum, nokta adı ve uyarı metni yazılmıyor (6.1). Yolda yeniden
  planda da aynı satır yazılıyor.
- `search_budget_exhausted` (sözleşmeye göre yeniden denenebilir) artık `failed(retryable: true)`: ekranda "Rota
  planlanamadı" + "Tekrar dene". Önceden uyarıya göre "plan bulunamadı" ya da "ulaşılamıyor" gösteriyordu.
- Navigasyon haritası artık dünya görünümünden açılmıyor: SDK haritası kurulurken kamera SDK'nın son eşlediği
  konuma, yoksa navigasyonun başlangıcına 15 yakınlıkla hemen yerleşiyor (`NavigationSession.initialMapCenter`).
  Takip kamerası oradan kısa bir geçişle devreye giriyor; zoom 0'dan 16'ya "uçuş" ve o sırada her düzeyin karolarının
  istenmesi (takılmanın kaynağı) ortadan kalkıyor. Ayrı bir yükleniyor ekranı gerekmedi; rota hesaplanırken üstteki
  "rota hesaplanıyor" şeridi zaten var.
- Backend talepleri belgesine B-41 eklendi: `no_road_route` uyarısında sorunlu noktanın sırası (`waypoint_index`) ve
  nedeni (`reason`).

**Dosyalar**
- Değişen: `Packages/Services/Sources/RoutePlanningService/DTO/RoutePlanMapper.swift`,
  `Packages/Services/Sources/RoutePlanningService/RemoteRoutePlanner.swift`,
  `Packages/Services/Tests/ServicesTests/RoutePlanTests.swift`,
  `Packages/MapboxKit/Sources/NavigationEngine/NavigationMap.swift`,
  `Packages/MapboxKit/Sources/NavigationEngine/NavigationSession.swift`, `Docs/Backend/routes.md` (plan çıkmayan
  iş tablosu koda göre düzeltildi), `Docs/Backend/backend-talepleri-2026-12-22.md` (B-41)

**Kararlar ve açık noktalar**
- "Plan bulunamadı"nın hangi rota ve konumda çıktığı proje sahibine soruldu; cevap gelince tahmin kesinleşecek.
- B-41 gelince mesaj sorunlu noktayı ve nedeni söyleyecek şekilde genişletilebilir (yeni metin ve `RoutePlanError`
  değişikliği gerekir; Domain değişikliği olduğu için ayrıca sorulacak).

**Doğrulama** (proje sahibi iPhone 17'yi kullandığı için betiğin simülatör adı geçici bir kopyada iPhone 17e, iOS 27
yapılarak koşuldu; depodaki `verify.sh` değişmedi)
- `verify.sh quick`: derleme ✓ (`build 0:13`); lint ✗ yalnızca
  `Packages/Features/Sources/NavigationFeature/NavigationScreen.swift:13` satır uzunluğu yüzünden. Bu satır bu
  görevin değil, aynı klasörde süren başka bir işin commit edilmemiş değişikliği; dokunulmadı. Lint hatası quick'in
  test adımını durdurduğu için testler `tests` kipiyle koşuldu.
- `verify.sh tests Services` ✓ 209 test — `tests(Services) 0:06`
- `verify.sh tests MapboxKit NavigationEngine` ✓ 14 test — `tests(MapboxKit) 1:04`

**Bilinen eksikler**
- Haritanın yeni açılışı simülatörde ya da cihazda gözle denenmedi (plan için kayıtlı hesap ve gerçek backend
  gerekiyor). Takılmanın simülatöre düşen payı gerçek cihazda bakılmadan kesinleşmez.
- CarPlay haritasının açılışına bakılmadı.

**Sıradaki adım:** Proje sahibinin cihazda sürüş başlatıp haritanın konumda açıldığını görmesi; "plan bulunamadı"
için rota ve konum bilgisi.

---

## Adım 112 — Araç yokken "Araç ekle" kartı (örtülü araç görseli)

Tarih: 2026-12-22

**Ne yapıldı**
- Ana sayfa alt sayfasındaki araç kartının "araç yok" hali yenilendi: düz `ActionTileButton` yerine kart zemininde
  örtülü araç görseli ve altında birincil "Araç ekle" düğmesi (`PrimaryButton`, `+` simgesi). Metin mevcut
  `vehicleCard.addVehicle` anahtarı; yeni metin eklenmedi.
- Görsel proje sahibinin verdiği PNG'den (1774 × 887, saydam) hazırlandı: gövdeye bağlı olmayan silik lekeler ve
  alfa < 6 kırıntılar silindi, saydam pay kırpıldı (8 px pay), 280 / 560 / 840 px genişlikte 1x/2x/3x üretildi
  (toplam ~470 KB; 256 renge indirme kumaşta bantlanma yaptığı için tam renk bırakıldı). Zemindeki yumuşak gölge
  korundu: açık temada aracı yere oturtuyor, koyu temada görünmüyor.
- Görsel `DesignSystem`'e `Illustration.addVehiclePrompt` olarak girdi; doğal genişliği (280 pt) aşmaz. Yazı boyutu
  `xxxLarge` ve üstünde görsel çizilmez, kartta yalnızca düğme kalır (dolu kartın görsel kuralıyla aynı).
- Garaj listesi ve Ayarlar'daki araç satırı araç yokken boş ekran göstermediği için (Ayarlar doğrudan markalara
  gider) kart yalnızca ana sayfaya kondu.

**Dosyalar**
- Eklenen: `Packages/Core/Sources/DesignSystem/Resources/Media.xcassets/vehicle-add-prompt.imageset/` (Contents.json
  ve üç PNG)
- Değişen: `Packages/Core/Sources/DesignSystem/Illustration.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/VehicleCard.swift`

**Kararlar ve açık noktalar**
- `DesignSystem/Components/ActionTileButton.swift` artık hiçbir yerde kullanılmıyor (tek kullanıcısı bu kart
  idi). Silinmedi; proje sahibi karar verecek.
- Eski `vehicle-empty-state` görseli fixture aracının görseli olarak kullanılmaya devam ediyor; dokunulmadı.

**Doğrulama** (proje sahibi iPhone 17'de deneme yaptığı için betiğin simülatör adı geçici bir kopyada iPhone 17e,
iOS 27 yapılarak koşuldu; depodaki `verify.sh` değişmedi)
- `verify.sh quick`: lint ✓, derleme ✓, Core ve Features testleri ✓ —
  `lint 0:04 · build 0:27 · tests(Core) 0:06 · tests(Features) 1:27 · toplam 2:05`
- `verify.sh ui GaragePresentationTests/testEmptyGarageOpensBrandsDirectly` ✓ — `build 0:54 · ui 1:18 · toplam 2:17`
- Koyu tema (iPhone 17e) ve iOS 18 (iPhone 16, 18.5) ekran görüntüleriyle elle bakıldı; görsel iki zeminde de temiz.

**Bilinen eksikler**
- Plan sonucundaki "araç yok" hatası (`routePlanning.error.noVehicle`) hâlâ metin ve düğme; aynı görsel orada da
  kullanılabilir, istenmedi.

**Sıradaki adım:** Proje sahibinin onayı; istenirse `ActionTileButton`'ın kaldırılması.

---

## Adım 111 — Backend'e güncel talep listesi

Tarih: 2026-12-22 · Uygulama kodu yazılmadı; çıktı yalnızca belge.

**Ne yapıldı**
- Açık backend maddeleri tek belgede toplandı: `Docs/Backend/backend-talepleri-2026-12-22.md`. Kaynaklar şunlar:
  - `backend-eksikler.md` ve `backend-eksikler-2026-12.md`;
  - `journeys.md` ve `routes.md`;
  - sözleşme 1.4.0;
  - PROGRESS Adım 68–110.

  Kapanan maddeler (B-02–B-17, B-19) yalnızca özet tabloda.
- Yeni maddeler:
  - "Buraya"dan kalanlar:
    - B-27: iki bitmemiş yolculuk;
    - B-28: `/replans`'ta yeni hedef;
    - B-29: planda sürüş profili;
    - B-30: açık kalan eski yolculuk.
  - B-31: batarya tahmini sunucuda.
  - B-32: haritada yer ayrıntısı backend'den, sağlayıcıdan bağımsız.
  - B-33: kaydedilen yerlerde sağlayıcı şartları.
  - B-34: istasyon fotoğrafı.
  - "İleride" bölümü (B-35–B-40): push türleri, yolculuk paylaşma, toprak yoldan kaçınma, seçilen tahmini yolun plana
    aktarılması, Türkiye dışı arama, abonelik.
- B-32'ye Google şartları uyarısı yazıldı. Kaynak: Service Specific Terms, son değişiklik 2026-12-16, B 15.2, 15.3 ve
  16.1; Terms of Service 3.2.3. Places verisi Google dışı haritayla kullanılamıyor ve saklanamıyor; izinli yol uygulama
  içindeki UI Kit kartı. Sağlayıcı seçimi ve lisans backend'e soru olarak bırakıldı. Google kartının koduna
  dokunulmadı.
- Test ortamında misafir oturumuyla 11 okuma isteği atıldı (2026-12-22): B-18, B-20, B-21, B-24 ve B-23 yeniden
  sınandı, hepsi hâlâ açık.

**Dosyalar**
- Eklenen: `Docs/Backend/backend-talepleri-2026-12-22.md`
- Değişen:
  - `Docs/Backend/backend-eksikler.md` (başa yönlendirme notu);
  - `Docs/Backend/README.md` (belge listesi).

**Kararlar ve açık noktalar**
- Yer ayrıntısı backend'den istenecek (proje sahibi, 2026-12-22). Uç gelince uygulamadaki Google Places UI Kit
  bağlantısı (ADR-0001) kaldırılacak; bu ayrı bir iş. ADR-0001 ve K-02 metni o zaman güncellenmeli.

**Doğrulama**
- Simülatör, derleme ve testler çalıştırılmadı: proje sahibi o sırada simülatörde deneme yapıyordu. `verify.sh quick`
  de koşulmadı. Yalnızca belge değişti.

**Bilinen eksikler**
- Bugün yeniden sınanmayan maddeler belgede eski tarihli kanıtla işaretli: B-07, B-22, B-25–B-31 ve bölüm 6.

**Sıradaki adım:** Proje sahibi listeyi backend ekibine iletir; yanıtlar gelince maddeler sınanıp kapananlara
taşınır.

---

## Adım 110 — Yer kartı: kısa açılış, yükleniyor göstergesi ve zaman aşımı

Tarih: 2026-12-22

**Ne yapıldı**
- Sorun (proje sahibi): yere dokununca kart orta boyda açılıyordu. Ad ve "Yol tarifi al" ortada beyaz bir şeritte
  kalıyor, üstü ve altı bulanık görünüyordu; bekleme hata gibi duruyordu. Neden: boş ayrıntı bölümü (`EmptyView`) alan
  kaplamadığı için kart içerik boyuna iniyor, arka plan sayfayı doldurmuyordu.
- Kartın iki boyu var:
  - Kısa: içerik boyunda; yalnızca ad, kapat ve "Yol tarifi al".
  - Uzun: Google bölümü gelince orta kademe açılır, büyük kademeye de çekilebilir.
  - Kısa kartın yüksekliği ölçülür ve sayfa `.height(...)` kademesinde açılır. Arka plan güvenli alanı da kaplar.
- Eşleşme aranırken adın yanında küçük bir yükleniyor göstergesi döner. Erişilebilirlik etiketi
  `placeDetail.loading` ("Yer bilgileri yükleniyor").
- `GooglePlaceSection` artık durumunu bildiriyor (`searching` / `shown` / `hidden`). Uygulama bunu
  `AppRouter.placeDetailsPhase`'e yazar.
- Arama 8 saniyede bitmezse (`PlaceMatch.searchTimeout`) bölüm gizlenir ve kart kısa kalır; geç gelen sonuç yok sayılır.
  Bu davranışın 2 testi var.
- Kısa kartta arkadaki harita kararmıyor ve dokunmaya açık kalıyor. Bunun için arka plan etkileşimi kartın kendi
  kademesine kadar açılır.
- Navigasyondaki yer kartı (`PlaceActionCard`) değişmedi: orada Google bölümü yok (ADR-0001, sürüşte gösterilmez).

**Dosyalar**
- Değişen: `PlaceDetailFeature/PlaceDetailView.swift`, `PlaceDetailsKit/GooglePlaceSection.swift`,
  `PlaceDetailsKit/GooglePlaceSectionModel.swift`, `PlaceDetailsKit/PlaceMatch.swift`,
  `PlaceDetailsKitTests/GooglePlaceSectionModelTests.swift`, `App/RootView.swift`, `App/Navigation/AppRouter.swift`,
  `App/Navigation/MapSheetContent.swift`, `App/Composition/PlaceDetailsDependencies.swift`,
  `Localization/Resources/Localizable.xcstrings`

**Doğrulama**
- `verify.sh quick`: lint ✓, derleme ✓, Core ✓, GooglePlacesKit 11 test ✓ —
  `lint 0:04 · build 0:10 · tests(Core) 0:07 · tests(GooglePlacesKit) 0:12 · toplam 0:33`. Son düzeltmeden sonra yeniden
  koşuldu: `lint 0:04 · build 0:11 · toplam 0:15`.
- Simülatörde (iPhone 17, iOS 27), dokunuş başına tek arama:
  - "pastane" (doğrulanmadı): kart kısa açıldı ve kısa kaldı.
  - Anıtkabir: kart önce kısa açıldı ve gösterge döndü, sonra Google bölümüyle orta kademeye büyüdü.

**Bilinen eksikler**
- Kısa kartın yükseklik ölçümü ilk karede yapılır; ölçülene kadar sayfa orta kademededir (gözle fark edilmedi).
- iOS 18 denetimi yapılmadı. UI testi Adım 109'daki gerekçeyle yok.

**Sıradaki adım**
- Proje sahibinin commit onayı ve K-02 metni.

---

## Adım 109 — Haritada yer detayı (2/2): Google Places UI Kit ve ana haritada yer kartı

Tarih: 2026-12-22

**Ne yapıldı**
- Yeni paket `Packages/GooglePlacesKit`, ürünü `PlaceDetailsKit`. Bağımlılık `ios-places-sdk` 11.4.1 (tam sürüm),
  proje sahibinin onayıyla eklendi. SDK yalnızca bu hedefte import edilir; SwiftLint kuralı
  `no_googleplaces_outside_adapter` bunu denetler.
- `GooglePlaceSection` nasıl çalışır:
  - Arama Mapbox yer adıyla yapılır. Bunun için gizli bir `PlaceSearchView` kullanılır ve en çok 3 aday istenir.
  - `PlaceMatch` adayları süzer: dokunulan noktaya 100 m içinde **tek** aday varsa Google'ın `PlaceDetailsView`
    kartı gösterilir. Aksi halde Google içeriği de düğmesi de görünmez.
  - Kota, ağ ya da başka bir Google hatasında bölüm sessizce gizlenir.
  - İstek `@State`'te tutulur ve arama bileşeni ilk sonuçta ağaçtan kalkar. Böylece dokunuş başına tek arama yapılır.
- Ana harita bağlandı:
  - `HomeMapView`'a `onPlaceTapped` eklendi.
  - `AppRouter.placeTapped` ile `StationSheet.place(RoutePoint)` açılır ve istasyon sayfasıyla aynı sistem sayfasını
    kullanır. Sayfa orta kademede açılır ve arkadaki harita dokunmaya açıktır.
  - "Yol tarifi al" düğmesi kartı kapatır ve Hedefler'i "Benim konumum → yer" ile açar.
  - Misafir, istasyonda olduğu gibi kayıt modalını görür.
- Sayfa içeriği `RootView`'dan yeni `MapSheetContent`'e taşındı, çünkü `RootView` tip uzunluğu sınırını aşıyordu.
- Anahtar akışı:
  - Info.plist'e `GOOGLE_PLACES_API_KEY` eklendi; değeri `Secrets.xcconfig`'ten gelir.
  - `Secrets.xcconfig.template` dosyasına anahtarın bölümü eklendi.
  - `ci_post_clone.sh` anahtarı isteğe bağlı olarak yazar.
  - `PlaceDetailsDependencies` anahtar boşsa ya da `-onsarjBackend fixture` kipindeyse Google'ı hiç kurmaz. UI testleri
    bu yüzden ücretli sorgu harcamaz.
- Karar belgesi: `Docs/Decisions/ADR-0001-google-places-ui-kit.md` (şartlar, deneme sonuçları, maliyet, açık noktalar).

**Dosyalar**
- Eklenen:
  - `Packages/GooglePlacesKit/` (`Package.swift`, `Package.resolved`; `PlaceMatch`, `GooglePlaces`,
    `GooglePlaceSectionModel` ve `GooglePlaceSection` kaynakları; 2 test dosyası)
  - `App/Composition/PlaceDetailsDependencies.swift`
  - `App/Navigation/MapSheetContent.swift`
  - `Docs/Decisions/ADR-0001-google-places-ui-kit.md`
- Değişen:
  - `App/RootView.swift`, `App/Navigation/AppRouter.swift`
  - `App/Composition/AppDependencies.swift`, `App/Composition/BackendDependencies.swift` (`isFixtureRequested`)
  - `App/Support/Info.plist`, `Config/Secrets.xcconfig.template`, `ci_scripts/ci_post_clone.sh`
  - `HomeMapFeature/HomeMapView.swift`, `PlaceDetailFeature/PlaceDetailView.swift` (dış kaydırma kaldırıldı:
    Google kartı kendi içinde kayar)
  - `.swiftlint.yml`, `Tooling/Scripts/verify.sh` (`GooglePlacesKit` testleri; tek ürünlü pakette şema adı)
  - `Onsarj.xcodeproj` (proje sahibi Xcode'dan ekledi: yerel paket `GooglePlacesKit`; `PlaceDetailsKit` ve
    `PlaceDetailFeature` Onsarj hedefinde)

**Kararlar ve açık noktalar**
- K-02 proje sahibinin onayıyla değişiyor ama karar defterine yazılmadı (bölüm 9'u proje sahibi yazar). Önerilen metin:
  "Yer/işletme verisi Mapbox'tan gelir. Haritada dokunulan yerin fotoğraf, puan ve yorumları Google Places UI Kit ile
  gösterilir; yalnızca eşleşmesi doğrulanan yerde (100 m içinde tek aday). SDK yalnızca `PlaceDetailsKit`'te durur
  (ADR-0001)." Bu, K-26'ya üçüncü istisnadır: istemci Google'a doğrudan bağlanır.
- Google kotasında günlük "Places UI Kit Query" sınırı proje sahibince konuyor. Denemedeki yeniden yükleme döngüsü
  (yaklaşık 2.700 sorgu) uygulama kodunda `@State` istekle önlendi.
- Açık noktalar: sürüşte gösterim ve POI adının Google'a gönderilmesi için Google'dan ve Mapbox'tan yazılı teyit;
  100 m eşiğinin ayarı; deneme klasörünün silinmesi ve anahtardaki `com.onsarj.PlacesSpike` kısıtının kaldırılması.

**Doğrulama**
- `Tooling/Scripts/verify.sh quick`: lint ✓, derleme ✓, Features 26 test ✓ —
  `lint 0:06 · build 0:18 · tests(Features) 1:55 · toplam 2:19`.
- `verify.sh tests GooglePlacesKit`: 9 test, 2 küme ✓ (tek arama, doğrulanmayan, hata sonrası gizleme).
- Simülatörde (iPhone 17, iOS 27) gerçek uygulama ve tek gerçek sorguyla denendi:
  - Anıtkabir simgesine dokununca kart açıldı: Google bölümü Türkçe, 4.9 puan, 147.289 yorum ve 10 fotoğraf gösterdi.
  - "Yol tarifi al" Hedefler'i "Benim konumum → Anıtkabir" ile açtı.

**Bilinen eksikler**
- UI testi yazılmadı. Mapbox yer simgelerinin ekrandaki yeri harita karolarına ve yakınlığa bağlı. Ayrıca fixture
  kipinde Google kapalıdır, bu yüzden kararlı bir dokunma testi kurulamadı. Akış simülatörde elle doğrulandı.
- iOS 18 simülatörü denetimi yapılmadı.
- Yer kartı CarPlay'de yoktur (bilerek).

**Sıradaki adım**
- Proje sahibinin K-02 metnini karar defterine yazması ve commit onayı.

---

## Adım 108 — Haritada yer detayı (1/2): yere dokunma ve Google'sız yer kartı

Tarih: 2026-12-22

**Ne yapıldı**
- `MapEngine`: Mapbox Standard stilindeki yer simgelerine (hastane, müze, AVM…) dokunma eklendi (`PlaceTapLayer`,
  `TapInteraction(.standardPoi)`). Dokunulan yer `RoutePoint.place(name, nil, koordinat)` olarak
  `MapStations.onPlaceTapped` ile bildirilir. `nil` ise yerler dokunmaya kapalıdır (ana harita henüz bağlanmadı,
  davranışı değişmedi). Adı olmayan simge yok sayılır. İstasyon pinleri ve kümeleri, çizim sırası sayesinde önceliklidir.
- `NavigationEngine`: `NavigationMap`'e `onPlaceTapped` eklendi. Navigasyon ekranı bunu Adım 104–107'deki yer kartına
  (`model.showPlace`, `PlaceActionCard`: Uğra / Buraya / Vazgeç) bağlar.
- `PlaceDetailFeature`: ilk gerçek tip `PlaceDetailView` (adı, kapat, "Yol tarifi al" ve uygulama katmanından verilecek
  ayrıntı bölümü). Yer tutucu dosya silindi. Görünüm uygulamaya henüz bağlı değildir (aşağıya bakın).
- Yeni metin anahtarı: `placeDetail.directions` (tr/en).
- Uygulama dışı deneme (`~/Desktop/MobileApplication/onsarj-places-spike`, depoda değil): Google Places UI Kit,
  Türkiye'den 26 noktada denendi. Yalnızca koordinatla eşleştirme zayıf çıktı (7 noktada 1 doğru). Ad ve konumla arama
  (UI Kit `PlaceSearchView`) yaklaşık 20/26 doğru buldu. UI Kit arama sonucu geri çağrıya yalnızca yer kimliği ve konum
  verir (ad ve tür vermez); arama alanı sınırı uygulanmıyor.

**Dosyalar**
- Eklenen: `Packages/MapboxKit/Sources/MapEngine/Places/PlaceTapLayer.swift`,
  `Packages/MapboxKit/Tests/MapboxKitTests/PlaceTapLayerTests.swift`,
  `Packages/Features/Sources/PlaceDetailFeature/PlaceDetailView.swift`
- Değişen: `MapEngine/MapStations.swift`, `MapEngine/MapView.swift`, `MapEngine/MapView+Stations.swift`,
  `NavigationEngine/NavigationMap.swift`, `NavigationFeature/NavigationScreen.swift`,
  `Localization/Resources/Localizable.xcstrings`
- Silinen: `Packages/Features/Sources/PlaceDetailFeature/PlaceDetailFeature.swift` (yer tutucu)

**Kararlar ve açık noktalar**
- Proje sahibinin isteği: eşleşmesi doğrulanan yerde Google içeriği gösterilir; doğrulanmayan yerde Google içeriği de
  düğmesi de görünmez, yalnızca ad ve eylemler kalır. Önerilen kural: arama Mapbox yer adıyla yapılır, en çok 3 aday
  istenir, dokunulan noktaya 100 m içinde tek aday varsa kart gösterilir (eşik gerçek Mapbox koordinatlarıyla
  ayarlanacak).
- Onay bekleyenler: `Packages/GooglePlacesKit` paketi ve bağımlılığı, `Secrets.xcconfig.template`, `ci_post_clone.sh`,
  K-02 güncellemesi. `PlaceDetailFeature` (ve Google paketi) uygulama hedefine Xcode'dan eklenmeli; pbxproj'a dokunulmadı.
- Ana haritada yer kartı için RootView/AppRouter'a istasyon sayfası benzeri bir sayfa eklenecek ("Yol tarifi al" →
  `searchSelected` ile aynı yol).

**Doğrulama**
- `Tooling/Scripts/verify.sh quick`: lint ✓, derleme ✓, Core/Features/MapboxKit testleri ✓ —
  `lint 0:03 · build 0:09 · tests(Core) 0:05 · tests(Features) 0:40 · tests(MapboxKit) 0:24 · toplam 1:21`.
- UI testi koşulmadı: yeni ekran uygulamaya bağlanmadı; navigasyonda Mapbox yer simgesine dokunuş, simgelerin yeri
  sabit olmadığı için UI testine uygun değil. Simülatörde elle denenmedi.

**Bilinen eksikler**
- Kartta yerin türü yok: Mapbox `class`/`maki` değerlerinin Türkçe karşılığı için tablo gerekir; Google kartı türü
  zaten gösterir.
- Ad kırpma kuralı `PlaceTapLayer` ve `NavigationMap`'te ayrı yazıldı; `NavigationEngine`, `MapEngine`'e bağımlı değil.

**Sıradaki adım**
- Onaylar gelince: `GooglePlacesKit` (doğrulamalı arama + detay kartı), ana harita sayfası, Xcode'da ürün bağlama,
  UI testi, ADR ve K-02.

## Adım 107 — Navigasyon alt menüsü (5/5): "Buraya" (yolda hedef değiştirme)

**Tarih:** 2026-12-22

**Ne yapıldı**
- Domain: `RoutePlan.basis` (`RoutePlanBasis`: garaj aracı ve rota tercihleri) eklendi; API `Plan.request`'in `user_vehicle_id` ve `preferences` alanlarından eşlenir (`PlanRequestDTO`, `RoutePlanMapper.basis`). `RoutePreferences` `Hashable` oldu (`RoutePlan` Hashable olduğu için). Fixture yanıtı bu iki alanı istekten yazar.
- Yer kartına "Buraya" eklendi ("Uğra" ile yan yana, sığmazsa alt alta). Plan garaj aracıyla yapılmadıysa ya da kaynak yoksa düğme görünmez.
- "Buraya": bulunulan konumdan yeni hedefe, tahmini bataryayla ve planın aracı ve tercihleriyle yeni plan istenir (`NavigationDestinationChanging`; uygulaması `App/Navigation/DriveDestinationPlanner`, `RoutePlanning` üzerinden). Sonuç öneri kartında "Uygula / Şimdiki planla devam" ile onay bekler; kartta varış farkı gösterilmez (hedef farklı).
- "Uygula": önce yeni plandan yeni yolculuk oluşturulur; başarılıysa eski yolculuk iptal edilir, eylem sırası, konum bildirimi ve yeniden plan yeni yolculuğa geçer, navigasyon yeni planla yeniden başlar ("Yeni hedefe yönlendiriliyor"). Yeni yolculuk alınamazsa eski yolculuk iptal edilmez, navigasyon sürer ("Yeni hedefe geçilemedi…").
- Öneri planının hedef değiştirip değiştirmediği, hedeflerin arasındaki uzaklıkla (>50 m) anlaşılır; yolda yeniden plan hedefi korur.
- `PlanUpdater.compute`: yeniden plan ve "Buraya" aynı iptal ve sessiz hata kurallarıyla yürür.

**Dosyalar**
- Yeni:
  - `Packages/Domain/Sources/OnsarjDomain/Models/RoutePlanBasis.swift`
  - `Packages/Features/Sources/NavigationFeature/NavigationDestinationChanging.swift`, `NavigationScreenModel+Destination.swift`
  - `App/Navigation/DriveDestinationPlanner.swift`
  - `Packages/Features/Tests/FeaturesTests/NavigationDestinationTests.swift`
- Değişen:
  - `Packages/Domain/Sources/OnsarjDomain/Models/RoutePlan.swift` (`basis`), `RoutePreferences.swift` (`Hashable`)
  - `Packages/Services/Sources/RoutePlanningService/DTO/PlanDTOs.swift` (`PlanRequestDTO`), `RoutePlanMapper.swift`, `RoutePlanMapper+Stored.swift`
  - `Packages/Services/Sources/RoutePlanningService/Fixtures/FixtureRoutePlanBackend.swift`, `FixtureRoutePlanBackend+Response.swift`
  - `Packages/Services/Tests/ServicesTests/RoutePlanFixtureTests.swift` (planın girdisi)
  - `NavigationFeature/NavigationScreenModel.swift` (yolculuk geçişi), `NavigationScreenModel+Place.swift`, `PlanUpdater.swift`, `NavigationScreen.swift`, `Components/PlaceActionCard.swift`
  - `App/Navigation/DriveCoordinator.swift`
  - `Localizable.xcstrings`: `navigation.place.goHere`, `navigation.destination.failed`, `navigation.destination.updated` (tr/en)
  - `Docs/Backend/routes.md` (`Plan.request`), `Docs/Backend/journeys.md` (hedef değiştirme akışı, backend'e soru)
  - `OnsarjUITests/NavigationPresentationTests.swift` (`testGoHereSwitchesDestination`)

**Kararlar**
- Proje sahibinin kararı (2026-12-21): "Buraya" istemcide çözülür; planın isteği `RoutePlan`'a eklenir (seçenek 1).
- Sıra değiştirildi: onaydan sonra **önce yeni yolculuk oluşturulur, sonra eski iptal edilir**. Böylece yeni yolculuk alınamazsa eski navigasyon bozulmadan sürer (proje sahibinin şartı).
- `basis` araç, tercihler (kalıcı kaçınılan istasyonlar dahil) ve **bu yolculukta kaçınılan istasyonları** taşır (`Plan.request.constraints.avoid_station_ids`). Değiştirilen, sabitlenen duraklar ve durak süreleri eski rotaya bağlı olduğu için taşınmaz. Sürüş profili API yanıtında yok: yeni planda backend aracın o anki etkin profilini kullanır, yani sürücü yolda profili değiştirdiyse "Buraya" planı yeni profille hesaplanır.
- İki bitmemiş yolculuk: sözleşme `POST /journeys` için yalnızca `409 plan_not_feasible` belgeliyor, yasak yok; backend deposunda (`mavi-elma-backend`) onsarj kodu yok, oradan doğrulanamadı. Teyit sorusu `journeys.md`'de.

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:09 · tests(Core) 0:04 · tests(Domain) 0:03 · tests(Services) 0:09 geçti; Features testleri derleme düzeltmesinden sonra: lint 0:03 · build 0:07 · tests(Features) 0:19 · toplam 0:29. Son çalıştırma: lint 0:04 · build 0:08 · toplam 0:12. Geçti.
- `verify.sh ui NavigationPresentationTests/testGoHereSwitchesDestination` (iOS 27, iPhone 17): build 0:11 · ui 0:46 · toplam 0:57. Geçti (Antalya → Gaziantep yolculuğunda Karaman'a geçildi: 337 km, 1 şarj durağı).
- iOS 18 denetimi yapılmadı (ikinci simülatör açılmıyor).

**Bilinen eksikler**
- Eski yolculuğun iptali bağlantı yokken gönderilemezse sunucuda bitmemiş kalır (yeni yolculuk o anda oluşturulduğu için nadir). Backend'e soru `journeys.md`'de.
- Aynı kullanıcıda iki bitmemiş yolculuğa kısa süre izin verildiği varsayıldı; backend teyidi bekleniyor.

**Sıradaki adım**
- Alt menü işi bitti. Proje sahibinin incelemesi; commit onayı.

## Adım 106 — Navigasyon alt menüsü (4/5): Şarj durakları ve harita odağı

**Tarih:** 2026-12-22

**Ne yapıldı**
- Menüye Şarj düğmesi eklendi (sıra: Arama, Şarj, Kaydedilenler, Ayarlar). Sayfa kalan şarj duraklarını rotadaki sırayla listeler: ağ ve istasyon adı, tahmini varış saati, varıştaki batarya, şarj süresi ve güç. İlk kalan durak "Sıradaki" etiketini taşır; kalan durak yoksa bunu söyleyen satır görünür.
- Varış saatleri planın saatleridir, sıradaki durağa SDK'nın canlı kalan süresine göre kaydırılır; yoldaki gecikme sonraki duraklara da yansır.
- Durağa dokununca sayfa kapanır, harita takibi bırakıp durağa odaklanır (yakınlık 15); konuma dönüş düğmesi takibe döndürür. Kamera komutu `NavigationCameraControl.focus(on:)` (NavigationEngine; Mapbox tipi dışarı açılmaz).
- Yer kartı (Kaydedilenler, Arama) da artık açılınca yere odaklanır; kart kapanınca ("Vazgeç", "Uğra" sonucu ya da hata) kamera takibe döner.
- Sayfa navigasyonun kendi sayfasıdır; uygulama katmanı onu `NavigationMenuContext.chargeStopsPage` ile alır (başka özellik import edilmez).

**Dosyalar**
- Yeni:
  - `Packages/Features/Sources/NavigationFeature/NavigationScreenModel+Charging.swift`, `Components/ChargeStopsPage.swift`
  - `Packages/Features/Tests/FeaturesTests/NavigationChargingTests.swift`
- Değişen:
  - `Packages/MapboxKit/Sources/NavigationEngine/NavigationCameraControl.swift`, `NavigationMap.swift` (`focus(on:)`)
  - `Packages/MapboxKit/Tests/MapboxKitTests/NavigationCameraControlTests.swift` (odak testi)
  - `NavigationFeature/NavigationMenuItem.swift` (`charging`, bağlam modeli tutar), `NavigationScreen.swift`, `NavigationScreenModel+Place.swift` (odak), `NavigationText.swift` (güç biçimi)
  - `App/Navigation/DrivePresenter.swift` (Şarj sayfası)
  - `Localizable.xcstrings`: `navigation.menu.charging`, `navigation.charging.*` (tr/en)
  - `OnsarjUITests/NavigationPresentationTests.swift` (`testChargingStopsFocus`)

**Kararlar**
- Listede canlı soket müsaitliği gösterilmez: plandaki değer plan anınındır ve yolda eskir (5.5); canlı veri K-11'e bağlı.
- Şarj süresi 0 olan durakta süre yazılmaz.

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:12 · tests(Core) 0:04 · tests(Features) 0:24 · tests(MapboxKit) 0:15 · toplam 0:58. Geçti. Son düzeltmeden sonra: lint 0:03 · build 0:09 · tests(Features) 0:16 · toplam 0:28.
- `verify.sh ui NavigationPresentationTests/testChargingStopsFocus` (iOS 27, iPhone 17): build 0:11 · ui 0:44 · toplam 0:55. Geçti.
- iOS 18 denetimi yapılmadı (ikinci simülatör açılmıyor).

**Bilinen eksikler**
- Odaklanılan durak için ayrı bir kart yok; yalnızca harita gösterir.

**Sıradaki adım**
- Alt menü 5/5: "Buraya" (`RoutePlan`'a planın isteği eklenir; yeni plan, onayla eski yolculuğun iptali ve yeni yolculuk).

## Adım 105 — Navigasyon alt menüsü (3/5): Arama

**Tarih:** 2026-12-22

**Ne yapıldı**
- Menünün ilk düğmesi Arama oldu (sıra: Arama, Kaydedilenler, Ayarlar). Ana sayfadaki arama sayfası (`SearchView`, `.browse` kipi) navigasyonun üstünde açılır: kayıtlı yer çipleri, geçmiş, istasyon ve yer önerileri aynıdır.
- Bir satır ya da çip seçilince sayfa kapanır ve yer, 2. adımdaki yer kartında açılır ("Uğra" / "Vazgeç"). Yeni bir özellik API'si gerekmedi; bağlantı uygulama katmanında (`DrivePresenter.menuPage`).

**Dosyalar**
- Değişen:
  - `Packages/Features/Sources/NavigationFeature/NavigationMenuItem.swift` (`search`)
  - `App/Navigation/DrivePresenter.swift` (arama sayfası)
  - `Localizable.xcstrings`: `navigation.menu.search` (tr "Ara", en "Search")
  - `OnsarjUITests/NavigationPresentationTests.swift` (`testSearchOpensPlaceCard`)

**Kararlar**
- "Ara" düğmesi (sonuç listesi) ana sayfadaki gibi bir şey yapmaz; sonuç listesi ana sayfada da henüz yok, ikisi birlikte yazılır.

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:15 · tests(Core) 0:04 · tests(Features) 0:20 · toplam 0:42. Geçti.
- `verify.sh ui NavigationPresentationTests/testSearchOpensPlaceCard` (iOS 27, iPhone 17): build 0:12 · ui 0:38 · toplam 0:50. Geçti.
- iOS 18 denetimi yapılmadı (ikinci simülatör açılmıyor).

**Bilinen eksikler**
- Yer kartı açılınca harita yere odaklanmıyor (4. adımda).

**Sıradaki adım**
- Alt menü 4/5: Şarj düğmesi, kalan şarj durakları ve harita odağı.

## Adım 104 — Navigasyon alt menüsü (2/5): yer kartı, "Uğra" ve Kaydedilenler

**Tarih:** 2026-12-22

**Ne yapıldı**
- Menüye Kaydedilenler eklendi: navigasyonun üstünde kayıtlı yerler sayfası açılır (planlar gösterilmez; `SavedItemsView(scope: .places)`). Ev / iş eklemek için iç içe arama açılır; kaydedilince liste yenilenir.
- Bir yere dokununca sayfa kapanır ve alt şeritte yer kartı (`PlaceActionCard`) açılır: ad, adres, "Uğra" ve "Vazgeç". Kart, ileride fotoğraf ve yorumların eklenebileceği bölümlerle (`details`, `actions`) yazıldı.
- "Uğra": yer, kalan ara durakların önüne eklenip yolculuğun `/replans` ucuna gönderilir (bulunulan konum ve tahmini batarya ile). Hesaplanırken kartta ilerleme ve "Vazgeç" görünür; vazgeçilirse istek iptal edilir, geç gelen sonuç yok sayılır. Sonuç mevcut öneri kartında "Uygula / Şimdiki planla devam" ile ikinci kez onaylanır.
- Hata: yeni plan alınamazsa navigasyon eski planla sürer ve kısa bir uyarı gösterilir ("Yeni plan alınamadı…"); kullanıcı başlattığı için sessiz geçilmez. 5 ara durak doluysa "Uğra" kapalıdır ve kart nedenini yazar.
- Öneri kartının (`ReplanProposalCard`) kapsayıcı kimliği düğmelerin kimliklerini eziyordu (önceden vardı); `.accessibilityElement(children: .contain)` ile düzeltildi.

**Dosyalar**
- Yeni:
  - `Packages/Features/Sources/NavigationFeature/NavigationScreenModel+Place.swift`, `Components/PlaceActionCard.swift`
  - `App/Navigation/DriveSavedPlacesSheet.swift`
  - `Packages/Features/Tests/FeaturesTests/NavigationPlaceTests.swift`
- Değişen:
  - `NavigationFeature/NavigationMenuItem.swift` (`saved`, `NavigationMenuContext.showPlace`), `NavigationScreen.swift` (yer kartı), `NavigationScreenModel.swift` (`placePreview`)
  - `NavigationFeature/Components/ReplanProposalCard.swift` (erişilebilirlik kimliği)
  - `SavedPlacesFeature/SavedItemsView.swift` (`Scope`)
  - `App/Navigation/DrivePresenter.swift` (Kaydedilenler sayfası)
  - `Localizable.xcstrings`: `navigation.menu.saved`, `navigation.place.*` (tr/en)
  - `OnsarjUITests/NavigationPresentationTests.swift` (`testSavedPlaceAddStop`)

**Kararlar**
- Yeni yer ara durakların başına eklenir (sürücü "yolda uğra" der); sıralamayı backend planı yapmaz, istek sırası esas alınır.
- En çok 5 ara durak (API `via` sınırı).

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:09 · tests(Features) 0:15 · toplam 0:27. Geçti.
- `verify.sh tests Features` (NavigationPlaceTests, SavedPlacesSectionTests, SavedPlansModelTests): 13 test geçti.
- `verify.sh ui NavigationPresentationTests/testSavedPlaceAddStop` (iOS 27, iPhone 17): build 0:10 · ui 0:49 · toplam 0:59. Geçti.
- iOS 18 denetimi yapılmadı (ikinci simülatör açılmıyor).

**Bilinen eksikler**
- Yer kartı açılınca harita yere odaklanmıyor; kamera odağı 4. adımda (Şarj) eklenecek ve yer kartı da kullanacak.
- Fotoğraf ve yorumlar yok (ayrı iş: "Haritada yer detaylarını göster").

**Sıradaki adım**
- Alt menü 3/5: Arama düğmesi, aynı yer kartına bağlanır.

## Adım 103 — Navigasyon alt menüsü (1/5): menü çubuğu ve navigasyon ayarları

**Tarih:** 2026-12-22

**Ne yapıldı**
- Navigasyon ekranına alt menü eklendi (`NavigationMenuBar`): alt şeridin altında, harita düğmeleriyle birlikte görünür ve 5 sn sonra kaybolur, VoiceOver açıkken hep görünür. Yalnızca yönlendirme sürerken ve bir kart (durak, öneri, hata) karar beklemiyorken gösterilir. Menü haritanın kamera boşluğuna eklenmedi; her dokunuşta kamera kaymıyor.
- Menü seçenekleri `NavigationMenuItem` ile gelir; bu adımda yalnızca Ayarlar var (hazır olmayan düğme gösterilmez). Sayfa navigasyonun üstünde sistem `.sheet`'i olarak açılır, navigasyon arkada sürer. Sayfanın görünümünü uygulama katmanı verir (`NavigationScreen(model:menuItems:menuPage:)`, özellikler birbirini import etmez). Sayfa açıkken bir kart karar beklemeye başlarsa sayfa kapanır.
- Navigasyon ayarları sayfası (`ProfileFeature/NavigationSettingsView`): sesli yönlendirme anahtarı, ses düzeyi (Düşük / Orta / Yüksek; ses kapalıyken gizli) ve tema (Ekran ve görünüm'deki seçimin aynısı).
- Ses tercihi cihazda saklanır (`VoiceGuidancePreference`, `UserDefaults`); `DrivePresenter` onu uygulamanın tek navigasyon oturumuna anında verir. `NavigationSession.setVoice(isMuted:volume:)` sağlayıcı kurulmadan da çağrılabilir; kurulunca uygulanır.

**Dosyalar**
- Yeni:
  - `Packages/Features/Sources/NavigationFeature/NavigationMenuItem.swift`, `Components/NavigationMenuBar.swift`
  - `Packages/Features/Sources/ProfileFeature/NavigationSettingsView.swift`, `VoiceGuidancePreference.swift`
- Değişen:
  - `Packages/Features/Sources/NavigationFeature/NavigationScreen.swift` (menü, sayfa sunumu), `NavigationScreenModel.swift` (`awaitsDecision`, `allowsMenu`)
  - `Packages/MapboxKit/Sources/NavigationEngine/NavigationSession.swift` (`setVoice`)
  - `App/Navigation/DrivePresenter.swift` (menü sayfaları, ses tercihinin uygulanması)
  - `Packages/Features/Sources/ProfileFeature/SettingsPreviews.swift` (navigasyon ayarları önizleme matrisinde)
  - `Localizable.xcstrings`: 9 metin (`navigation.menu.settings`, `settings.navigation.*`, tr/en)
  - Testler: `Packages/Features/Tests/FeaturesTests/SettingsTests.swift` (`VoiceGuidancePreferenceTests`), `OnsarjUITests/NavigationPresentationTests.swift` (`testMenuOpensSettings`)

**Kararlar**
- Plan proje sahibi ve koordinatörle onaylandı (2026-12-21): menü sırası Ayarlar → yer kartı, "Uğra" ve Kaydedilenler → Arama → Şarj (kalan duraklar) → "Buraya". "Uğra / Buraya" sonucu öneri kartında "Uygula / Vazgeç" ile ikinci kez onaylanır. "Buraya" istemcide yeni plan ve yeni yolculukla yapılır; bunun için `RoutePlan`'a planın isteği (API `Plan.request`) eklenecek (Mehmet onayladı).
- Ses düzeyleri: Düşük 0,4 · Orta 0,7 · Yüksek 1 (varsayılan Yüksek, ses varsayılan açık).
- Ayarlar sayfası tam yükseklikteki sistem `.sheet`'i (Ayarlar ve Arama ile aynı); orta yükseklik iOS 26'daki yüzen görünüm nedeniyle denenmedi (K-22, 2.9).

**Doğrulama**
- `verify.sh quick`: lint 0:04 · build 0:09 · tests(Core) 0:05 · tests(Features) 0:33 · tests(MapboxKit) 0:23 · toplam 1:14. Geçti.
- `verify.sh ui NavigationPresentationTests/testMenuOpensSettings` (iOS 27, iPhone 17): build 0:07 · ui 0:45 · toplam 0:53. 1/1 geçti.
- iOS 18 denetimi yapılmadı: proje sahibi bu iş için ikinci simülatörün açılmamasını istedi.

**Bilinen eksikler**
- Ses düzeyini yalnızca SDK'nın çevrimiçi sesi uygular; bağlantı yokken cihazın kendi motoru (AVSpeechSynthesizer) cihazın ses düzeyini kullanır. Sayfa bunu yazıyor.
- Yandex'teki konum paylaşma, ücretli/toprak yollardan kaçınma, ok göstergesi, harita görünümü bu sürümde yok (backend ya da yeni iş gerektiriyor; bkz. thread planı).

**Sıradaki adım**
- Alt menü 2/5: yer kartı, "Uğra" ve Kaydedilenler.

## Adım 102 — Navigasyon alt şeridi: yolculuk çubuğu ve kalan süre

**Tarih:** 2026-12-22

**Ne yapıldı**
- Alt şeridin satırı: solda varış saati, ortada kalan süre ("11 sa. 9 dk."), sağda kalan km, en sağda "×". Süre diğer sayılarla aynı boyda, bir kademe kalın (`Typography.numericEmphasis`). İlk sürümdeki büyük yazı ve sondaki "min" proje sahibinin isteğiyle kaldırıldı (VoiceOver de "en az" demiyor; `numericStrong` silindi). Saat ve km kesilmez; yer darsa süre küçülür.
- Kalan süre = SDK'nın kalan sürüş süresi (Mapbox `driving-traffic`, trafiği hesaba katar) + kalan şarj duraklarının planlanan şarj süreleri; varış saatiyle tutarlıdır. Dakika yukarı yuvarlanır.
- Yolculuk çubuğu (`JourneyProgressBar`): rotanın tamamı; kalan yol trafik yoğunluğu renginde (açık yeşil, orta turuncu, yoğun kırmızı, çok yoğun koyu kırmızı), trafik bilgisi olmayan yol haritadaki rota mavisinde, geçilen yol gri; aracın yeri koyu işaret, ara duraklar beyaz noktalar.
- Trafik verisi: rotayla gelen Mapbox parça yoğunluğu (`congestion_numeric`, SDK'nın varsayılan aralıkları) ve parça uzunlukları (rota isteğine `distance` özniteliği eklendi). Özet `NavigationEngine/NavigationRouteOverview` (Mapbox tipi açılmaz); rota değişince ya da SDK rotayı tazeleyince (`Refreshed`) yeniden kurulur. Bağlantı yoksa son bilinen kalır. `NavigationStatus.routePosition` rotada gidilen oranı verir.
- Sürenin rengi kalan yolun yoğunluğundan: yoğun/çok yoğun kısım bilinen yolun %10'unu geçerse kırmızı, orta ve üstü geçerse turuncu, yoksa yeşil. Kalan yolun %20'sinden azının bilgisi varsa renk verilmez (düz yazı rengi).

- Kalan süre kartın tam ortasında: satırın iki yanı eşit genişlikte; solda rotanın tamamını gösteren düğme (`AppIcon.routeOverview`, Lucide `route`) ve varış saati, sağda km ve "×". Saat ya da km uzunluğu değişse de süre kaymaz. Satır sığmazsa (büyük yazı) süre üstte ortada, saat ve km altında iki yanda (`ViewThatFits`). Proje sahibinin karar kartı seçimi: "Sola rota ikonu ekle".
- İki yan düğme küçüldü: `CircleIconButton.Size.compact` (`Spacing.xxl` daire, `Typography.buttonSmall` simge), dokunma alanı yine `Spacing.minTapTarget`.
- Rotanın tamamı: `NavigationCameraControl.showRoute()` takibi bırakır, SDK'nın genel bakış kamerasına geçer (kalan rotayı ekrana sığdırır); dönüş mevcut "Konumuma dön" düğmesiyle, seçilen yakınlıkla.

- Çubuktaki şarj durakları plan haritasındaki işaretle aynı: marka renginde daire, beyaz şarj simgesi ve beyaz kenar (`Spacing.xl`). Şarj olmayan ara durak küçük nokta kalır. `NavigationRouteOverview.StopMarker.isCharge`, `NavigationRequest.Stop.isCharge`'dan gelir. Aracın işareti en üstte; beyaz kenar yakın durakları ayırır.
- Trafik verisi doğrulandı: SDK `driving-traffic` profilinde `congestion_numeric`'i her bacak için ister; aynı istek doğrudan Directions'a atıldığında (2026-12-22 gece) Antalya → Gaziantep 759 km'nin %99,5'i bilinmeyen, %0,5'i açık; İstanbul Levent → Bakırköy 20 km %96,6 açık / %3,4 bilinmeyen; Kadıköy → Taksim 17 km %93,9 açık; Antalya şehir içi 12 km %78,5 açık. Eksik bizde değil: şehirlerarası yolda Mapbox bilgi vermiyor, şehir içinde veriyor. Bilinmeyen yol yeşil gösterilmez.

**Dosyalar**
- Yeni: `Packages/MapboxKit/Sources/NavigationEngine/NavigationRouteOverview.swift`, `RouteOverviewMapper.swift`, `Packages/Features/Sources/NavigationFeature/Components/JourneyProgressBar.swift`, `Packages/MapboxKit/Tests/MapboxKitTests/NavigationRouteOverviewTests.swift`
- Değişen: `NavigationSession.swift` (`routeOverview`, `distance` özniteliği, tazeleme dinleme), `NavigationStatus.swift` (`routePosition`), `NavigationTracker.swift`, `NavigationSummary.swift` (`remainingTime`, `routePosition`), `NavigationText.swift` (`remainingTime`), `Components/TripSummaryBar.swift`, `NavigationScreen.swift`, `SemanticColors.swift` (trafik renkleri, `routeTraveled`, `textTraffic*`), `Localizable.xcstrings`, `Typography.swift` (`numericEmphasis`), `AppIcon.swift` (`routeOverview`), `CircleIconButton.swift` (`compact`), `NavigationCameraControl.swift`, `NavigationMap.swift` (`showRoute`), `NavigationCameraControlTests.swift`, `NavigationRouteOverviewTests.swift`, `RouteOverviewMapper.swift`, `JourneyProgressBar.swift`, `NavigationFeatureTests.swift`, `OnsarjUITests/NavigationPresentationTests.swift`

**Kararlar**
- Renk Mapbox'ın "tipik" süresine (`duration_typical`) dayanmaz: tipik süre o saatin olağan trafiğini içerir, her günkü yoğunluğu yeşil gösterirdi. Kalan yolun parça yoğunluğu kullanıldı.
- Trafik bilgisi olmayan yol yeşil değil, rota mavisi: bilgi yokken "akıcı" demek yanıltıcı olurdu; harita da bu parçaları rota renginde çizer.
- Şarj durağı satırı küçük yazıyla kaldı (yönetici onayı).
- Proje sahibinin isteği: testler yalnızca açık iPhone 17 simülatöründe koşar, ikinci simülatör açılmaz.

**Doğrulama** (yalnızca iPhone 17, iOS 27)
- `verify.sh quick`: lint 0:04 · build 0:17 · tests(Core) 0:04 · tests(MapboxKit) 0:23 · toplam 0:49 (Rota özeti 3 test); son düzeltmeden sonra lint 0:04 · build 0:08 · tests(Features) 0:31 · toplam 0:43.
- `verify.sh ui NavigationPresentationTests`: build 0:09 · ui 1:26 · toplam 1:35, 2/2 geçti (kalan süre ve çubuk görünür). Kesilen km düzeltildikten sonra `testDriveOpensNavigationAndEnds`: build 0:10 · ui 0:37 · toplam 0:47.
- "min" kalkıp süre küçülünce: `verify.sh quick` lint 0:03 · build 0:18 · tests(Core) 0:04 · tests(Features) 0:25 · toplam 0:50; `testDriveOpensNavigationAndEnds` build 0:11 · ui 0:36 · toplam 0:47.
- Rota düğmesi ve ortalama: `verify.sh quick` lint 0:03 · build 0:22 · tests(Core) 0:06 · tests(Features) 0:32 · tests(MapboxKit) 0:18 · toplam 1:21 (Navigasyon kamerası 7 test); `verify.sh ui NavigationPresentationTests` build 0:12 · ui 1:58 · toplam 2:10, 3/3 geçti (yeni `testSummaryBarLargeTextAndRouteOverview`: xxxLarge yazı ve rotanın tamamı → konuma dönüş).
- Şarj işaretleri: `verify.sh quick` lint 0:03 · build 0:11 · tests(Features) 0:18 · tests(MapboxKit) 0:15 · toplam 0:47; `testDriveOpensNavigationAndEnds` build 0:10 · ui 0:36 · toplam 0:46.
- iOS 18 denetimi yapılmadı (proje sahibi ikinci simülatör istemedi).

**Bilinen eksikler**
- Antalya → Gaziantep rotasında Mapbox yolun büyük kısmı için yoğunluk vermiyor; çubuk çoğunlukla mavi, süre renksiz. Şehir içinde ve yoğun saatte renkler araçta denenecek.
- CarPlay alt bilgisi bu işin dışında.

**Sıradaki adım**
- Proje sahibinin sahte yolculuk ve araç denemesi.

## Adım 101 — Navigasyon haritası: yakınlık düğmeleri, konuma dönüş, küçük alt şerit

**Tarih:** 2026-12-22

**Ne yapıldı**
- Navigasyon haritasına "+", "−" ve konuma dönüş düğmeleri eklendi (`NavigationMapControls`). Haritaya dokununca görünür, 5 sn dokunulmazsa kaybolur (`MapControlsVisibility`). Kamera takipte değilse konuma dönüş sürekli görünür; VoiceOver açıksa tüm düğmeler hep görünür. Konuma dönüş, Mapbox kaynak gösteriminin (i) üstünde durur.
- Kamera kararları `NavigationEngine/NavigationCameraControl`'de (Mapbox tipi açılmaz). "+"/"−" ve takipteyken iki parmakla yakınlaştırma takibi bozmaz: seçilen yakınlık sabitlenir (SDK'nın otomatik yakınlığı kapanır), araç hareket ederken de aynı kalır ve navigasyon bitene kadar geçerlidir. Kaydırma takibi bırakır; gezinirken yakınlaştırma takibi başlatmaz ve seçilen yakınlığı değiştirmez. Konuma dönüş aracın konumuna, gidiş yönüne ve eğim açısına seçilen yakınlıkla (seçilmediyse otomatik yakınlıkla) döner.
- Önceden: SDK her harita hareketinde (yakınlaştırma dahil) kamerayı takipten çıkarıyordu ve geri getiren düğme yoktu; araç ekrandan çıkıyordu. Yeni rota gelince kamera kendiliğinden takibe zıplıyordu; artık yalnızca takipteyse izler.
- Hareket ayrımı (`NavigationMapContainer`): dokunuş dizisinin kararı tüm hareketler bitince verilir; dizide yakınlaştırma (iki parmak, çift dokunuş, dokun-sürükle) ya da iki parmakla eğme varsa yakınlaştırmadır, yoksa serbest gezinmedir. Yakınlaştırma sırasında kaydırma kapalı (`pinchPanEnabled = false`); döndürme yalnızca serbest gezinmede açık. Seçilen yakınlıkta SDK'nın manevraya yaklaşırken merkezi kaydırıp eğimi sıfırlaması kapalı (`pitchNearManeuver`), yoksa sabit yakınlıkta araç ekrandan çıkıyordu.
- Alt şerit tek satıra indi: varış saati, kalan mesafe ve "Bitir" yerine "×" (VoiceOver "Navigasyonu bitir"; basınca onay sorusu aynen). "Varış"/"Kalan" başlıkları ekranda yazmıyor, VoiceOver okuyor. Sıradaki durak satırı küçük yazıyla kaldı.

**Dosyalar**
- Yeni: `Packages/MapboxKit/Sources/NavigationEngine/NavigationCameraControl.swift`, `Packages/Features/Sources/NavigationFeature/MapControlsVisibility.swift`, `Packages/Features/Sources/NavigationFeature/Components/NavigationMapControls.swift`, `Packages/MapboxKit/Tests/MapboxKitTests/NavigationCameraControlTests.swift`, `Packages/Features/Tests/FeaturesTests/MapControlsVisibilityTests.swift`
- Değişen: `Packages/MapboxKit/Sources/NavigationEngine/NavigationMap.swift`, `Packages/Features/Sources/NavigationFeature/NavigationScreen.swift`, `NavigationScreenModel.swift`, `Components/TripSummaryBar.swift`, `Packages/Core/Sources/DesignSystem/Typography.swift` (`numericStrong`, `numericSmall`), `Localizable.xcstrings` (`navigation.map.zoomIn/zoomOut/recenter`; `navigation.end` artık "Navigasyonu bitir"), `OnsarjUITests/NavigationPresentationTests.swift` (`testMapControls`)

**Kararlar**
- Yönetici onayıyla: takipteyken parmakla yakınlaştırma da seçilen yakınlıktır; takipten yalnızca kaydırma (ve gezinmedeki döndürme) çıkarır; seçilen yakınlık konuma dönüşte korunur.
- Varsayım: gezinirken (takip dışında) "+"/"−" ya da parmakla yakınlaştırma yalnızca ekrandaki haritayı değiştirir, takip yakınlığını değiştirmez. Konuma dönüş en son takipte seçilen yakınlıkla döner. Yanlışsa söyleyin.
- Takipteyken haritayı iki parmakla döndürmek kapalı: yön zaten gidiş yönü ve parmaklar hafifçe dönünce yakınlaştırma yerine döndürme başlıyordu. İki parmakla eğme takipte geçicidir, bırakınca navigasyon açısına döner.
- Seçilebilir yakınlık aralığı 10–18 (Mapbox düzeyi), bir dokunuş 1 düzey.

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:08 · tests(Features) 0:19 · tests(MapboxKit) 0:15 · toplam 0:47 (yeni "Navigasyon kamerası" 6 test ve "Harita düğmelerinin görünürlüğü" 2 test geçti).
- `verify.sh ui NavigationPresentationTests` (iOS 27): build 0:09 · ui 1:24 · toplam 1:33. 2/2 geçti (`testMapControls`: başta gizli, dokununca görünür, 5 sn sonra kaybolur, iki parmakla yakınlaştırmadan sonra takip sürer, kaydırınca konuma dönüş kalır, konuma dönüş takibe döndürür).
- iOS 18.5 (iPhone 16): `testMapControls` geçti (48 sn), düğmeler ve alt şerit ekran görüntüsünde doğru.

**Bilinen eksikler**
- Araçta gerçek sürüşle denenmedi; simülatörde konum simülasyonuyla denendi.
- CarPlay haritası bu işin dışında (CarPlay ayrı iş).

**Sıradaki adım**
- Mehmet'in araç içi denemesi; ardından canlı güncelleme (B-26) ya da CarPlay.

## Adım 100 — API-8: haritada uygulama dilinde yer adları, yarım kalan navigasyonun UI testi

**Tarih:** 2026-12-21

**Ne yapıldı**
- Harita etiketleri uygulamanın dilinde. `MapEngine/MapLanguage.useAppLanguage()` açılışta uygulama dilini Mapbox'ın ortak dil ayarına (`MapboxCommonSettings.language`) yazıyor. Önceden Standard stil cihaz dilini kullanıyordu; navigasyon haritasındaki `localizeLabels` çağrısı Standard'da etkisizdi ve kaldırıldı. Ana harita, navigasyon ve CarPlay aynı ayarı kullanır; çevirisi olmayan yer yerel adıyla görünür.
- Yarım kalan yolculuk, oturum hazırlanmadan aranmıyor. `AppDependencies.startBackend()` artık hazırlığı tek bir görevde yürütüyor ve sonraki çağrılar onun bitmesini bekliyor. `findResumable` önce bunu bekliyor.
- Sürdürme sorusunun sistemin eklediği "Vazgeç" düğmesi (iOS 27'de görüldü) artık soruyu bir sonraki açılışa erteliyor (`postponeResumable`). Önceden soru kapanıyor ama durum temizlenmiyordu. "Devam et" ve "Bitir" sorulan yolculuğu parametre olarak alıyor (`resume(_:dependencies:)`, `end(_:dependencies:)`), böylece kapanış sırasından etkilenmiyor.
- UI testi: `NavigationResumePresentationTests` (Devam et, Bitir, Vazgeç). Yolculuk açılışta fixture'la hazırlanıyor: `-onsarjJourneyScenario unfinished` (`App/Composition/FixtureJourneySeed.swift`, yalnızca `#if DEBUG`).

**Dosyalar**
- Yeni: `Packages/MapboxKit/Sources/MapEngine/MapLanguage.swift`, `App/Composition/FixtureJourneySeed.swift`, `OnsarjUITests/NavigationResumePresentationTests.swift`
- Değişen: `App/OnsarjApp.swift`, `App/Composition/AppDependencies.swift`, `App/Composition/BackendDependencies.swift` (argüman listesi), `App/Navigation/DriveCoordinator+Resume.swift`, `App/Navigation/DrivePresenter.swift`, `Packages/MapboxKit/Sources/NavigationEngine/NavigationMap.swift`

**Kararlar**
- Varsayım: "Vazgeç" yolculuğu bitirmez, yalnızca soruyu bir sonraki açılışa bırakır.
- Haritanın dili cihazın değil uygulamanın dilidir (uygulama başına dil seçimi iOS'ta mümkün).

**Doğrulama**
- `verify.sh quick`: lint 0:04 · build 0:23 · tests(MapboxKit) 0:27 · toplam 0:54 (23 test geçti). "Vazgeç" düzeltmesinden sonra: lint 0:04 · build 0:20 · toplam 0:25 (paket testleri aynı içerikle geçmişti).
- `verify.sh ui NavigationResumePresentationTests` (iOS 27): build 0:11 · ui 0:44 · toplam 0:55. 3/3 geçti.
- `verify.sh ui NavigationPresentationTests` (iOS 27): build 0:08 · ui 0:37 · toplam 0:45. 1/1 geçti. Ekran görüntüsünde yer adları Türkçe (Hıdırlık Kulesi, Kurtuluş Sokak); bazı işletme adları verideki özgün haliyle İngilizce (Dog Park, Sunset Viewpoint).

**Bilinen eksikler**
- iOS 18 simülatöründe ekran görüntüsü alınmadı; değişiklik yeni ekran eklemiyor, yalnızca sistem uyarısı ve harita dili.

**Sıradaki adım**
- Backend'e bağlı olmayan navigasyon işleri bitti. Kalanlar: canlı güncelleme (B-26, backend yanıtı bekleniyor), CarPlay ve Live Activity (MVP kapsamında, ayrı iş).

## Adım 99 — API-8c: yolda yeniden plan (`/replans`, `/applied-plan`)

**Tarih:** 2026-12-21

**Ne yapıldı**
- Domain'e `JourneyReplanning` protokolü ve `JourneyReplanRequest` eklendi (konum, batarya, geçilmemiş ara noktalar). `RemoteRoutePlanner` bunu da karşılıyor: `POST /journeys/{id}/replans` ile hesabı başlatır, ilk planlamadaki gibi izler ve planı `GET /plans/{id}` ile alır. Fixture plan sunucusu `replanRoutes` ile bu ucu karşılıyor ve yeni planı yolculuğun bekleyen planı yapıyor.
- `NavigationEngine`: `rerouted` olayı artık kalan yola eklenen mesafeyi taşıyor (`addedMeters`). Yeni rotanın ilk ilerlemesi eskisiyle karşılaştırılarak bulunuyor.
- `NavigationFeature`:
  - Tetikleyiciler: "Durağı atla", "Şarj bitti" ve kalan yolu en az 5 km uzatan sapma.
  - Plan sürücü onaylamadan değişmez. Yeni plan alt şeritte öneri kartıyla gösterilir (`ReplanProposalCard`): yeni varış saati, mevcut tahmine göre farkı ve şarj durağı sayısı; "Uygula" ve "Şimdiki planla devam".
  - "Uygula": plan `applied-plan` ile etkin yapılır, navigasyon yeni planla yeniden başlar, cihazdaki plan kopyası yenilenir ve "Plan güncellendi" bildirimi (`StatusToast`) çıkar.
  - Şarj kartında batarya gösteriliyor. Planın çıkış bataryasıyla gelir, sürücü −/+ ile 5'er düzeltir; "Şarj bitti" planı bu değerle ister.
  - Hesap `PlanUpdater`'da: yeni istek süreni iptal eder, hata (bağlantı yok, uygulanamaz plan, `stale_plan`) sessizdir ve navigasyon mevcut planla sürer.
- Batarya tahmini (`ReplanInput`): araçtan canlı veri olmadığı için bulunulan bacakta, önceki durağın çıkış bataryasından sıradaki durağın varış bataryasına gidilen yolla doğru orantılı ara değer. Durak atlamada o durağın planlanan varış bataryası.

**Dosyalar**
- Yeni:
  - `Packages/Domain/Sources/OnsarjDomain/Protocols/JourneyReplanning.swift`
  - `Packages/Services/Sources/RoutePlanningService/DTO/JourneyReplanDTO.swift`
  - `Packages/Features/Sources/NavigationFeature/PlanUpdater.swift`, `ReplanInput.swift`, `Components/ReplanProposalCard.swift`
  - `Packages/Core/Sources/DesignSystem/Resources/Media.xcassets/Icons/lucide-minus.imageset` (`AppIcon.decrease`)
  - Testler: `Packages/Services/Tests/ServicesTests/JourneyReplanTests.swift`, `Packages/Features/Tests/FeaturesTests/NavigationReplanTests.swift`
- Değişen:
  - `Packages/Services/Sources/RoutePlanningService/RemoteRoutePlanner.swift`, `PlanRequests.swift`, `Fixtures/FixtureRoutePlanServer.swift`
  - `Packages/Services/Sources/TripService/Fixtures/FixtureJourneyBackend.swift` (`activePlanID`, `setPendingPlan` açıldı)
  - `Packages/MapboxKit/Sources/NavigationEngine/NavigationEvent.swift`, `NavigationSession.swift`, `NavigationTracker.swift`
  - `Packages/Features/Sources/NavigationFeature/NavigationScreenModel.swift`, `NavigationScreen.swift`, `JourneySync.swift` (`adopt`), `Components/StopActionCard.swift`
  - `Packages/Features/Tests/FeaturesTests/NavigationFeatureTests.swift` (sahte depo `applyPlan`)
  - `App/Composition/AppDependencies.swift`, `BackendDependencies.swift` (`replanner`, fixture `replans` ucu), `App/Navigation/DriveCoordinator.swift`
  - `Packages/Core/Sources/DesignSystem/AppIcon.swift`
  - `Localizable.xcstrings`: 13 metin (`navigation.stop.battery*`, `navigation.replan.*`, tr/en)
  - `Docs/Backend/journeys.md`: "Yolda yeniden plan" bölümü, fixture ve açık noktalar

**Kararlar**
- Yeni plan her durumda sürücüye sorulur (Mehmet, 2026-12-21: "Sorulmadan, planda değişiklik yanlış olur").
- Sapma eşiği 5 km (`NavigationScreenModel.detourThresholdMeters`). Batarya düzeltme adımı %5.
- Varsayım: durakta (kart açıkken) gelen öneri gösterilmez; durak kartı kapanınca yeni tetikleyici beklenir.

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:17 · tests(Core) 0:07 · tests(Domain) 0:04 · tests(Features) 0:45 · tests(MapboxKit) 0:27 · tests(Services) 0:13 · toplam 1:56. Geçti: Core 81, Domain 83, Features 9, MapboxKit 3, Services 206.
- `verify.sh ui NavigationPresentationTests` (iOS 27): build 0:11 · ui 0:40 · toplam 0:52. 1/1 geçti.

**Bilinen eksikler**
- Öneri kartı ve şarj bataryası için UI testi yok; simülasyonda sapma ve durağa varış elde edilemiyor. Mantık birim testleriyle korunuyor.
- Batarya tahmini kaba; backend son checkpoint'lerden daha iyi tahmin yapabilirse `soc_fraction` isteğe bağlı olabilir (journeys.md açık noktalar).

**Sıradaki adım**
- Navigasyonda backend'e bağlı olmayan kalanlar: haritada Türkçe yer adları, sürdürme sorusunun UI testi. (Adım 100'de yapıldı.)

## Adım 98 — API-8: yarım kalan navigasyonu sürdürme

**Tarih:** 2026-12-21

**Ne yapıldı**
- Domain'e `NavigationPlanStore` protokolü eklendi. Navigasyondaki planın cihazdaki kopyasını yönetir: `storedPlan`, `refreshPlan` (`GET /plans/{id}`) ve `discardPlans`.
- `RoutePlanningService/RemoteNavigationPlanStore` yazıldı:
  - Plan yanıtı (`PlanDTO`) yerel veritabanına olduğu gibi yazılır ve yalnızca son plan tutulur.
  - Okurken `RoutePlanMapper.storedPlan` önerileni ya da kimliği tutan alternatifi seçer. Noktaları planın `waypoints`'inden kurar.
- Navigasyon başlarken plan arka planda cihaza yazılıyor. Açılışta (kayıtlı kullanıcı, ana harita) yarım kalan yolculuk aranıyor:
  - Önce cihazdaki kayda, kayıt yoksa sunucudaki etkin listeye bakılır. Bağlantı varsa sunucudaki hali esas alınır.
  - Plan önce cihazdaki kopyadan gelir, ardından backend'den tazelenir. Kopya yoksa backend'den istenir.
- Açılışta "Yarım kalan navigasyon" sorusu çıkıyor:
  - "Devam et" navigasyonu sıradaki duraktan sürdürür.
  - "Bitir" yolculuğu iptal eder (`cancel`) ve kopyayı siler.
- Fixture plan sunucusu artık alternatif kimliğiyle `GET /plans/{id}` isteğine de planı dönüyor (B-03 ile aynı davranış).

**Dosyalar**
- Yeni:
  - `Packages/Domain/Sources/OnsarjDomain/Protocols/NavigationPlanStore.swift`
  - `Packages/Services/Sources/RoutePlanningService/RemoteNavigationPlanStore.swift`, `DTO/RoutePlanMapper+Stored.swift`
  - `App/Navigation/DriveCoordinator+Resume.swift`
  - `Packages/Services/Tests/ServicesTests/NavigationPlanStoreTests.swift`
- Değişen:
  - `Packages/Services/Package.swift`: `RoutePlanningService`'e `Storage` bağımlılığı. Mehmet'in kararıyla ("İkisi birden").
  - `Packages/Services/Sources/RoutePlanningService/Fixtures/FixtureRoutePlanServer.swift`
  - `App/Composition/BackendDependencies.swift` (`PlanningServices` tek veritabanını paylaşır), `App/Composition/AppDependencies.swift`, `App/Navigation/DriveCoordinator.swift`, `App/Navigation/DrivePresenter.swift`, `App/RootView.swift`
  - `Localizable.xcstrings`: 5 `navigation.resume.*` metni (tr/en)
  - `Docs/Backend/journeys.md`: "Navigasyon planının kopyası"

**Kararlar**
- Yarım kalan yolculukta planın kaynağı (Mehmet, 2026-12-21): önce cihazdaki kopya, bağlantı varsa backend'den tazeleme.
- Varsayım: soru yalnızca kayıtlı kullanıcıya ve ana haritada sorulur. Plan hiçbir yerden alınamazsa soru çıkmaz, sonraki açılışta yeniden denenir.
- "Bitir" bağlantı yokken gönderilemezse yolculuk sunucuda yarım kalır ve sonraki açılışta yeniden sorulur.

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:31 · tests(Core) 0:05 · tests(Domain) 0:05 · tests(Services) 0:13 · toplam 0:57. Geçti: Core 81, Domain 83, Services 204.
- `verify.sh ui NavigationPresentationTests` (iOS 27): build 0:11 · ui 0:40 · toplam 0:51. 1/1 geçti.

**Bilinen eksikler**
- Sürdürme sorusunun UI testi yok. Fixture kipinde yolculuk ve veritabanı bellekte tutuluyor, uygulama yeniden açılınca kayboluyor. Test, fixture'ın cihazda kalıcı bir kipini gerektirir. (Adım 100'de yapıldı.)
- Sürdürülen planın noktaları yalnızca ad ve konum taşır. İstekteki alt başlık ve istasyon bilgisi cihazda tutulmuyor.

**Sıradaki adım**
- C partisi: yeniden plan (`/replans`, `/applied-plan`). Canlı güncelleme kanalı B-26'ya backend yanıtı bekliyor.

## Adım 97 — API-8b: navigasyon motoru ve ekranı, "Sürüş" bağlantısı, konum bildirimi

**Tarih:** 2026-12-21

**Ne yapıldı**
- Mapbox Navigation SDK 3.33.1 eklendi (`MapboxNavigationCore`, `MapboxDirections`; yalnızca `NavigationEngine`). SDK Maps 11.33.1'i sabitliyor, harita sürümü değişmedi. Swift 6 ile uyumlu; yalnızca SDK'nın kendi kullanımdan kalkma uyarıları var.
- `NavigationEngine` yazıldı:
  - `NavigationSession`: uygulamanın tek oturumu (`@Observable`). `.live` ya da `.simulated` kipte açılır. Rotayı planın durak sırasıyla SDK'ya hesaplatır ve `status` ile `events` yayınlar.
  - Diğer tipler: `NavigationRequest` (plandan durak listesi), `NavigationStatus` (aşama, manevra, kalan mesafe ve süre, konum), `NavigationEvent` (durağa varış, hedefe varış, yeniden rota), `ManeuverMapper`, `NavigationTracker` ve `NavigationMap` (SDK haritası, SwiftUI köprüsü).
- `NavigationFeature` yazıldı:
  - Ekran parçaları: `NavigationScreen`, `ManeuverBanner`, `TripSummaryBar` (varış saati, kalan mesafe, sıradaki durak ve varıştaki batarya), `StopActionCard` (şarja başla, şarj bitti, durağı atla, bitir).
  - Durak akışı yolculuk eylemlerine bağlandı. `JourneySync` eylemleri yerelde hemen uygular, sunucuya sırayla gönderir; bağlantı yokken bekletir ve `versionConflict`'te bir kez yeniden dener.
  - Yarıda kalan yolculuk, son konumun düştüğü bacaktan sürdürülür (`ResumePoint`).
- C partisinden konum bildirimi: `PositionReporter` 12 sn'de bir `POST /journeys/{id}/checkpoints` gönderir; konum değişmediyse göndermez. Her turda bekleyen eylemleri de yeniden dener, bağlantı geri gelince sıra en geç bir turda boşalır.
- `Info.plist`'e arka plan modları eklendi (`location`, `audio`). `AppIcon`'a 8 manevra simgesi (Lucide SVG), String Catalog'a 22 `navigation.*` metni (tr/en) eklendi.
- Canlı güncelleme uç noktası sözleşmede yok. `backend-eksikler.md`'ye B-26 olarak yazıldı.
- Uygulamaya bağlandı:
  - Plan sonucunda "Sürüş" seçili planı bırakır ve Hedefler'i kapatır. Ardından `DriveCoordinator` plandan yolculuk oluşturur (`POST /journeys`) ve navigasyonu tam ekran açar.
  - Yolculuk oluşturulamazsa ana haritada kırmızı bildirim çıkar: "Navigasyon başlatılamadı…".
  - Tek `NavigationSession` `AppDependencies`'te tutulur. Debug'da `-onsarjNavigation simulated` ile konum rota boyunca kendiliğinden ilerler.
  - Yolculuk deposu plan servisleriyle aynı backend kipindedir. Fixture kipinde `FixtureJourneyBackend` planları plan sunucusundan okur (`journeySummary(of:)`) ve kayıtları bellekteki veritabanında tutar.
- Doğrulama sırasında bulunan iki hata düzeltildi:
  - Navigasyon haritası çizilmiyordu, çünkü SDK sağlayıcısı gözlenmiyordu.
  - Mapbox süsleri (pusula, logo, kaynak gösterimi) üst ve alt şeritlerin altında kalıyordu; artık şeritlerin dışında duruyor.

**Dosyalar**
- Yeni:
  - `Packages/MapboxKit/Sources/NavigationEngine/`: `NavigationSession.swift`, `NavigationRequest.swift`, `NavigationStatus.swift`, `NavigationEvent.swift`, `ManeuverMapper.swift`, `NavigationTracker.swift`, `NavigationMap.swift`
  - `App/Navigation/DriveCoordinator.swift`, `App/Navigation/DrivePresenter.swift`, `OnsarjUITests/NavigationPresentationTests.swift`
  - `Packages/Services/Sources/RoutePlanningService/Fixtures/FixturePlanJourneySummary.swift`
  - `Packages/Features/Sources/NavigationFeature/`: `NavigationScreen.swift`, `NavigationScreenModel.swift`, `NavigationSummary.swift`, `NavigationText.swift`, `JourneySync.swift`, `PositionReporter.swift`, `ResumePoint.swift`, `Components/ManeuverBanner.swift`, `Components/TripSummaryBar.swift`, `Components/StopActionCard.swift`
  - `Packages/Core/Sources/DesignSystem/` asset kataloğu: `lucide-arrow-up`, `lucide-arrow-up-left`, `lucide-arrow-up-right`, `lucide-corner-up-left`, `lucide-rotate-ccw`, `lucide-merge`
  - Testler: `Packages/MapboxKit/Tests/MapboxKitTests/NavigationRequestTests.swift`, `Packages/Features/Tests/FeaturesTests/NavigationFeatureTests.swift`
- Değişen:
  - `Packages/MapboxKit/Package.swift`: Navigation SDK bağımlılığı. Mehmet'in onayıyla.
  - `Packages/Core/Sources/DesignSystem/` içinde `AppIcon`, `Localizable.xcstrings`, `App/Support/Info.plist`
  - `Docs/Backend/journeys.md`, `Docs/Backend/backend-eksikler.md` (B-26)
  - `App/Composition/AppDependencies.swift` (yolculuk deposu, navigasyon oturumu), `App/Composition/BackendDependencies.swift` (`PlanningServices.journeys`, yerel veritabanı), `App/Navigation/RouteSheet.swift`, `App/RootView.swift`
  - `Packages/Services/Sources/RoutePlanningService/Fixtures/FixtureRoutePlanServer.swift` (`journeySummary(of:)`)
  - `Onsarj.xcodeproj`: `Storage`, `TripService`, `NavigationFeature` ürünleri Onsarj hedefine bağlandı (Mehmet, Xcode'dan)
  - `Package.resolved` dosyaları (uygulama, Core, MapboxKit, Services): SwiftPM çözümlemesi
- Silinen: `NavigationEngine/NavigationEngine.swift` ve `NavigationFeature` yer tutucuları.

**Kararlar**
- Plandan sapma (yönetici onaylı): SDK'nın yeniden rotalaması açık kalır. Yoldan çıkınca duraklar korunur ve çevrimdışı da çalışır. Şarj planını yenilemek için `rerouted` olayı yayınlanır. Daha hızlı rota ve alternatif arama kapalı.
- Varsayım (yönetici onaylı): hedefe varmadan "Bitir" `cancel` gönderir. Hedefe varınca kendiliğinden `complete` gider.
- Checkpoint'te batarya gönderilmiyor (araçtan canlı veri yok) ve konum doğruluğu gönderilmiyor.
- Varsayım: yolculuk "Sürüş"e basıldıktan sonra Hedefler kapanınca oluşturulur; bu kısa sürede ekranda bekleme göstergesi yok.
- Cihazdaki veritabanı açılamazsa yolculuk kaydı o açılışta bellekte tutulur. Bellekteki veritabanı da açılamazsa uygulama durur (`fatalError`); bu yalnızca süreç belleği tükenince olur.

**Doğrulama**
- `verify.sh quick` (motor ve ekran): lint 0:03 · build 0:18 · tests(Features) 0:32 · toplam 0:55. Geçti: Features 3, MapboxKit 24, Core 81.
- Uygulama bağlantısından sonra `verify.sh quick`: lint 0:03 · build 0:19 · tests(Features) 0:26 · tests(MapboxKit) 0:22 · toplam 1:10. Geçti: Features 4, MapboxKit 3 (Core, Domain, Services aynı içerikle daha önce geçti: Core 81, Services 202).
- `verify.sh ui NavigationPresentationTests` (iOS 27): build 0:11 · ui 0:36 · toplam 0:46. 1/1 geçti: "Sürüş" navigasyonu açıyor, rota ve harita çiziliyor, Mapbox süsleri şeritlerin dışında, "Bitir" ana haritaya dönüyor.

**Bilinen eksikler**
- (Adım 98'de yapıldı.) Açılışta yarım kalan yolculuğu sürdürmek için yolculuğun planı gerekiyor. Planı kimliğiyle almak (`GET /plans/{id}`, Domain'de `RoutePlanning`'e yeni yöntem) ya da planı cihazda saklamak karar istiyor.
- Navigasyon haritasındaki yer adları İngilizce görünüyor (`localizeLabels`); ayrıca bakılacak.
- Bekleyen eylem sırası yalnızca bellekte. Uygulama kapanırsa sunucudaki son durumdan sürülür.
- Navigasyon haritası SDK'nın varsayılan Standard stilini kullanıyor; kendi stilimiz ayrı bir iş.
- `/journeys/{id}/replans` ve `/applied-plan` yazılmadı: yeni planın hesaplanıp kullanıcıya önerilmesi plan akışına ve uygulama katmanına bağlı.
- `LiveUpdateService` yazılmadı: B-26'ya backend yanıtı bekleniyor.

**Sıradaki adım**
- Yarım kalan yolculuğu sürdürme (karar sonrası); ardından yeniden plan (C).

## Adım 96 — API-8a: yolculuk veri katmanı ve yerel veritabanı (GRDB)

**Tarih:** 2026-12-21

**Ne yapıldı**
- K-06 (GRDB) uygulandı. `Storage` hedefine GRDB 7.12.1 eklendi (`.upToNextMinor`). `LocalDatabase` genel bir belge deposudur: kayıtlar tür ve kimliğe göre ham veri olarak tutulur, şema göçleri vardır. Dosya `Application Support/Onsarj/local.sqlite`'tadır ve yedeğe girmez. GRDB yalnızca `Storage`'da import edilir.
- Domain'e eklenenler:
  - Modeller: `Journey`, `JourneyState` (geçiş tablosu `applying`), `JourneyAction`, `JourneyPosition`, `JourneyCheckpoint`, `JourneySummary`, `JourneyError`.
  - Protokol: `JourneyRepository`.
  - `JourneyAction` bir struct'tır (`kind` + `finishCharging` için istasyon). Bu yapı, geçiş tablosunun sözlükle tutulmasını sağlar.
- `TripService` içine şunlar yazıldı:
  - `RemoteJourneyRepository`, DTO'lar, `JourneyMapper` ve `JourneyRequests`.
  - `JourneyLocalStore`. Bitmemiş son yolculuğu ve gönderilemeyen son konumu saklar. Sıra numarası `max(son + 1, şimdiki ms)` ile verilir.
- Fixture `FixtureJourneyBackend` backend gibi doğrular: `404`, `plan_not_feasible`, `invalid_transition`, `version_conflict`, `stale_plan` ve `422`. Her değişiklikte sürüm artar.
- Belgeler: `Docs/Backend/journeys.md` (yeni) ve `README.md` tablosu.

**Dosyalar**
- Yeni:
  - `Packages/Core/Sources/Storage/LocalDatabase.swift`, `LocalDatabaseError.swift`
  - `Packages/Domain/Sources/OnsarjDomain/Models/Journey.swift`, `JourneyState.swift`, `JourneyAction.swift`, `JourneyCheckpoint.swift`, `JourneySummary.swift`, `JourneyError.swift`
  - `Packages/Domain/Sources/OnsarjDomain/Protocols/JourneyRepository.swift`
  - `Packages/Services/Sources/TripService/RemoteJourneyRepository.swift`, `JourneyRequests.swift`, `JourneyLocalStore.swift`, `DTO/JourneyDTOs.swift`, `DTO/JourneyMapper.swift`, `Fixtures/FixtureJourneyBackend.swift`, `Fixtures/FixtureJourneyBackend+Support.swift`
  - Testler: `Packages/Core/Tests/CoreTests/LocalDatabaseTests.swift`, `Packages/Domain/Tests/DomainTests/JourneyStateTests.swift`, `Packages/Services/Tests/ServicesTests/JourneyRepositoryTests.swift`, `JourneyCheckpointTests.swift`
  - `Docs/Backend/journeys.md`
- Değişen:
  - `Packages/Core/Package.swift`: GRDB bağımlılığı. Mehmet'in onayıyla.
  - `Packages/Core/Sources/OnsarjCore/Log.swift`: `.journeys` kategorisi.
  - `Docs/Backend/README.md`
  - `Onsarj.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`: SwiftPM grdb 7.12.1'i ekledi.
- Silinen: `Packages/Services/Sources/TripService/TripService.swift` (yer tutucu).

**Kararlar**
- K-06: GRDB (Mehmet, 2026-12-21).
- K-11: SSE, kopunca yoklama (Mehmet, 2026-12-21). Bu adımda kod yok, C partisinde uygulanacak.
- Mapbox Navigation SDK 3.33.1'in eklenmesi onaylandı (Mehmet, 2026-12-21). B partisinde eklenecek; Maps 11.33.1 değişmiyor.
- Plandan sapma: kalıcı kayıt `Storage`'da `JourneyStore` olarak değil, genel belge deposu (`LocalDatabase`) olarak kuruldu. Yolculuğa özgü kısım `TripService/JourneyLocalStore` içinde. Sebebi: `Core` Domain'i bilmez ve GRDB tek hedefte kalmalı.
- Bağlantı yokken biriken konumlar sıraya alınmıyor, yalnızca son konum saklanıyor. Sebebi: sunucu da yalnızca son konumu tutuyor.

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:22 · tests(Core) 0:05 · tests(Domain) 0:03 · tests(Services) 0:11 · toplam 0:44. Geçti: Core 81, Domain 83, Services 202 test.

**Bilinen eksikler**
- Uygulamaya henüz bağlanmadı. `App/Composition` ve "Sürüş" akışı B partisinde yapılacak.
- `Storage` ve `TripService` ürünleri Onsarj hedefine bağlı değil. Bağlama Xcode'dan yapılıyor (pbxproj).
- Planın çevrimdışı kaydı (navigasyon için plan anlık görüntüsü) B partisinde yapılacak. `RoutePlanningService`'e `Storage` bağımlılığı gerekebilir (Package.swift).
- `/journeys/{id}/replans`, konum bildirimi döngüsü ve canlı güncelleme C partisinde yapılacak.

**Sıradaki adım**
- API-8 B: Navigation SDK, `NavigationEngine`, `NavigationFeature`, "Sürüş" → `POST /journeys` ve yarım kalan yolculuğu sürdürme.

## Adım 95 — Haritada balonlar istasyon pinlerinin üstünde

**Tarih:** 2026-12-21

**Ne yapıldı**
- Tahmini rota ve plan balonları (süre farkı, şarj süresi, varış yüzdesi) artık istasyon pin katmanlarının **üstüne** eklenir; pin balonun başını kapatmaz (Adım 94 bilinen eksiği).
- `RouteLayerSupport.balloonPosition(in:)`: istasyon katmanı varsa `.above(StationLayer.highestLayerID)`, yoksa eskisi gibi `topPosition`.
- `StationLayer.highestLayerID` (= seçili pin katmanı) eklendi; balon konumu katman adını tek yerden alır.
- Plan katmanında şarj durağı simgeleri eski yerinde (`topPosition`, pinlerin altında) kaldı; balonlar varış balonu en üstte kalacak sırayla eklenir.
- Bilerek: balonlar artık altındaki pinleri ve şarj simgelerini kısmen kapatabilir (okunabilirlik önceliği).

**Dosyalar**
- Değişen: `Packages/MapboxKit/Sources/MapEngine/Route/RouteLayerSupport.swift`, `Packages/MapboxKit/Sources/MapEngine/Route/RouteAlternativesLayer.swift`, `Packages/MapboxKit/Sources/MapEngine/Route/RoutePlanLayer.swift`, `Packages/MapboxKit/Sources/MapEngine/Stations/StationLayer.swift`

**Kararlar**
- Yok (yönetici onaylı düzeltme).

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:13 · tests(MapboxKit) 0:19 · toplam 0:35 — geçti (20 test).
- iOS 27 (iPhone 17): `RoutePlanPresentationTests/testLoadingState` (build 0:06 · ui 0:29 · toplam 0:36), `testPlanAlternativesAndBack` (build 0:04 · ui 0:45 · toplam 0:50) geçti.
- Ekran görüntüleri: `/mnt/project-files/api-6g/balon-bekleme.png`, `balon-plan.png`.

**Bilinen eksikler**
- Yok.

**Sıradaki adım**
- API-8 (`/journeys` ve navigasyon); öncesinde K-06 ve K-11 kararları.

## Adım 94 — API-6g: plan akışının doğrulaması ve belgeleri

**Tarih:** 2026-12-21

**Ne yapıldı**
- Fixture plan sunucusuna üç senaryo eklendi (`-onsarjRouteScenario`): `noRoute` (karayolu yok: `no_feasible_plan_found` + `no_road_route`), `offline` (istek `URLError.notConnectedToInternet` ile düşer; `FixtureTransport.Response.notConnected`), `warnings` (önerilen planda `slow_chargers_used` ve gösterilmeyen `weather_not_modeled`).
- UI testleri: `testNoRoute` ("Hedefleri düzenle" Hedefler'e döner), `testOffline`, `testPlanWarning` (turuncu bildirim görünür, kapatılır); API-6f'deki `testRateLimited` ile birlikte `RoutePlanPresentationTests` uzantısında.
- Birim testleri: fixture `noRoute` ve `offline` senaryoları istemcide `RoutePlanError.noRoute` / `.offline`'a, `warnings` senaryosu planın uyarılarına düşer.
- Belgeler: `api-inceleme.md` bölüm 12 (API-6 bulguları: durum → iOS davranışı tablosu, sınanamayanlar, fixture senaryoları), `Docs/Backend/README.md` tablosu (plan bağlı, kaçınılan istasyonlar hesapta).
- API-6'nın bütün plan ekranları iOS 27'de, API-6f ekranları iOS 18'de tek seferde doğrulandı.

**Dosyalar**
- Değişen: `Packages/Core/Sources/Networking/Fixtures/FixtureTransport.swift`; `Packages/Services/Sources/RoutePlanningService/Fixtures/FixtureRoutePlanScenario.swift`, `FixtureRoutePlanServer.swift`, `FixtureRoutePlanBackend.swift`, `FixtureRoutePlanBackend+Response.swift`; `Packages/Services/Tests/ServicesTests/RoutePlanFixtureTests.swift`; `OnsarjUITests/RoutePlanPresentationTests.swift`; `Docs/Backend/api-inceleme.md`, `Docs/Backend/README.md`

**Kararlar**
- Gerçek ortamda uçtan uca plan turu yapılmadı: K-30 planı kayıtlı kullanıcıya açar, test ortamında SMS çalışmıyor (B-07). B-07 düzelince tur yapılacak (`api-inceleme.md` 12.2).

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:13 · tests(Core) 0:04 · tests(Services) 0:06 · toplam 0:27 — geçti (Core 79, Services 195; Features 60/60 aynı içerikle bir önceki koşuda geçti).
- iOS 27 (iPhone 17): `RoutePlanPresentationTests` 8/8 (build 0:06 · ui 4:04 · toplam 4:11), `StopEditPresentationTests` 3/3 (build 0:05 · ui 3:27 · toplam 3:32), `RouteDestinationsPresentationTests` 3/3 (build 0:03 · ui 1:52 · toplam 1:56), `PlanOptionsPresentationTests` 2/2 (build 0:04 · ui 1:22 · toplam 1:26).
- iOS 18.5 (iPhone 16): `testPlanWarning` ve `testLoadingState` 2/2 (58 sn).
- Ekran görüntüleri: `/mnt/project-files/api-6g/` (proje dosyaları).

**Bilinen eksikler**
- Gerçek ortam turu (B-07).
- Haritada istasyon pini, tahmini rota balonunun başını kapatabiliyor (iOS 18 ve 27; bu adımdan önce de vardı). Adım 95'te düzeltildi.

**Sıradaki adım**
- API-6 tamamlandı. Sıradaki büyük iş API-8 (`/journeys` ve navigasyon); öncesinde K-06 ve K-11 kararları gerekir.

## Adım 93 — API-6f: plan sonucunda hata ayrımı, adım adım bekleme ve plan uyarıları

**Tarih:** 2026-12-20

**Ne yapıldı**
- Plan sonucu hataları ayrıldı: karayolu yok → "Bu rota için plan bulunamadı" + "Hedefleri düzenle" (geri döner); bağlantı yok ve istek sınırı kendi mesajlarıyla + "Tekrar dene". Diğer hatalar ve ulaşılamıyor / araç yok önceki gibi. Planın sunucudaki süresi dolduysa (`expired`) bir kez sessizce yeniden istenir.
- Bekleme ekranında "Rota hesaplanıyor → Duraklar seçiliyor → Doğrulanıyor" adımları (`PlanStageProgress`): biten adımda onay, sürende dönen gösterge, sıradakiler soluk; bilgi backend'in SSE aşamalarından (`RoutePlanning.plan(onStage:)`) gelir, yapay bekleme yok. Eski "Rota planlanıyor…" metni kaldırıldı.
- Plan uyarıları (`PlanWarningNotice`): seçili planda başlangıç bataryası rezervin altında, araç verisi eksik ya da yavaş şarj cihazı varsa bildirim bir kez görünür; başka plana geçilince o planınki de bir kez. Bilgi uyarıları (hava, tahmini araç verisi, canlı müsaitlik, yükselti, arama süresi) gösterilmez.
- `StatusToast`'a turuncu gradyanlı **uyarı** türü eklendi (`.warning`): üçgen simge, ses çalmaz, hafif titreşim (proje sahibinin onayı, 2026-12-20).
- Fixture: `FixtureTransport` akışta olayları aralıklı verebilir (`eventStream(_:interval:)`); `slow` senaryosunda aşamalar 1,5 sn arayla gelir (önceki toplu 4 sn gecikmenin yerine).
- App bağlantısı ve alternatif planın kendi kimliğiyle çalışması zaten yapılmıştı; değişiklik gerekmedi.

**Dosyalar**
- Eklenen: `Packages/Features/Sources/RoutePlanningFeature/PlanResultModel+Failure.swift`, `PlanWarningNotice.swift`, `Components/PlanStageProgress.swift`; `Packages/Features/Tests/FeaturesTests/PlanResultFeedbackTests.swift`
- Değişen: `RoutePlanningFeature/PlanResultModel.swift`, `PlanResultPage.swift`; `Core/Sources/DesignSystem/Components/StatusToast.swift`, `StatusToastView.swift`, `StatusToastHost.swift`, `StatusToastSound.swift`, `StatusToastModifier.swift` (önizleme), `SemanticColors.swift` (`toastWarningTint`, `toastWarning`); `Core/Sources/Networking/Fixtures/FixtureTransport.swift`; `Services/Sources/RoutePlanningService/Fixtures/FixtureRoutePlanServer.swift`, `FixtureRoutePlanScenario.swift`; `Core/Tests/CoreTests/StatusToastTests.swift`; `OnsarjUITests/RoutePlanPresentationTests.swift` (`testLoadingState` güncellendi, `testRateLimited` eklendi); `Localization/Resources/Localizable.xcstrings` (14 anahtar eklendi, `routePlanning.planning` silindi)

**Kararlar**
- Uyarı bildirimi turuncu, sessiz, hafif titreşimli (proje sahibinin onayı, 2026-12-20).
- Kısıt uyarıları (`constraint_*`) yalnızca plan alınamadığında geldiği için başarılı planda bildirilmez.

**Doğrulama**
- `verify.sh quick`: lint 0:03 · build 0:12 · tests(Core) 0:07 · tests(Features) 0:26 · tests(Services) 0:08 · toplam 0:56 — geçti.
- `verify.sh ui RoutePlanPresentationTests/testLoadingState`: build 0:06 · ui 0:37 · toplam 0:44 — geçti.
- `verify.sh ui RoutePlanPresentationTests/testRateLimited`: build 0:04 · ui 0:25 · toplam 0:30 — geçti.
- `verify.sh ui RoutePlanPresentationTests/testUnreachable`: build 0:04 · ui 0:29 · toplam 0:33 — geçti.
- Ekran görüntüleri: `/mnt/project-files/plan-asamalari/` (proje dosyaları).

**Bilinen eksikler**
- "Karayolu yok" ve "bağlantı yok" hallerinin fixture senaryosu yok; birim testiyle sınandı, UI testi yok.
- Uyarı bildirimi için UI testi yok (fixture planları uyarı taşımıyor); birim testiyle sınandı.
- iOS 18 ekran denetimi yapılmadı.

**Sıradaki adım**
- API-6g: doğrulama ve belgeler (`plans/api-6-plan.md`).

## Adım 92 — API-6e: kalıcı kaçınılan istasyonlar hesapta

**Tarih:** 2026-12-20

**Ne yapıldı**
- "Her zaman kaçın" ile eklenen istasyonlar artık cihazda değil, kullanıcının hesabında (`GET`/`PUT /me/route-preferences`, `avoided_station_ids`) saklanıyor. `PUT` istasyonlar dahil nesnenin tamamını gönderir.
- `RemoteRoutePreferencesStore` yeniden yazıldı: son bilinen değer bellekte tutulur (okuma başarısızsa o döner), aynı değer yeniden gönderilmez, hatalar `offline` / `unavailable` olarak eşlenir.
- Tek seferlik geçiş: cihazdaki eski kayıt ilk okumada backend'e taşınır. Backend'de kayıt yoksa (`updated_at == null`) cihazdaki tercihler, varsa backend'inkiler geçer; istasyonlar iki tarafta birleşir (önce backend'dekiler, en çok 50). Taşıma başarısız olursa cihazdaki kayıt kalır ve sonraki okumada yeniden denenir.
- Fixture backend: `updated_at` döner, istasyon listesi en çok 50 ile doğrulanır, tekrarlar atılır.
- Çevrimdışında değişiklik kaydedilemez; ekran geri döner ve mevcut "Değişiklik kaydedilemedi" bildirimi görünür (özellik kodunda değişiklik gerekmedi).
- `StopEditPresentationTests`: açılışta rota tercihleri sıfırlanır (yarıda kalan çalıştırmanın kaçındığı istasyon sonraki planı bozuyordu); "Plan seçenekleri"ne dokunmadan önce üstteki bildirimin kapanması beklenir (bildirim düğmenin üzerinde duruyordu).

**Dosyalar**
- Eklenen: `Packages/Services/Sources/RoutePlanningService/DTO/StoredRoutePreferencesDTO.swift`
- Değişen: `RoutePlanningService/DTO/UserRoutePreferencesDTO.swift`, `DTO/PlanCreateDTO.swift`, `RoutePreferencesRequests.swift`, `RemoteRoutePreferencesStore.swift`, `UserDefaultsRoutePreferencesStore.swift` (yalnızca belge), `Fixtures/FixtureRoutePreferencesBackend.swift`; `OnsarjDomain/Protocols/RoutePreferencesStoring.swift` (yalnızca belge yorumu); `Services/Tests/ServicesTests/RemoteRoutePreferencesStoreTests.swift`, `RouteServicesFixtureTests.swift`; `OnsarjUITests/StopEditPresentationTests.swift`; `Docs/Backend/route-preferences.md`, `backend-eksikler-2026-12.md`, `api-inceleme.md`

**Kararlar**
- Geçişte istasyonlar birleşir, toplam en çok 50 (proje sahibinin onayı, 2026-12-20).
- Çevrimdışı kayıt kuyruğu yok; "Değişiklik kaydedilemedi" gösterilir (proje sahibinin onayı, 2026-12-20).

**Doğrulama**
- `verify.sh quick` (kod değişikliği sonrası): lint 0:03 · build 0:13 · tests(Domain) 0:03 · tests(Services) 0:10 · toplam 0:29 — geçti.
- `verify.sh ui PlanOptionsPresentationTests`: 2/2 geçti.
- `verify.sh ui StopEditPresentationTests/testReplaceUndoAndAvoid` (test düzeltmesi sonrası): build 0:14 · ui 1:36 · toplam 1:50 — geçti.
- Not: son `quick` koşusunda lint, başka bir görevin üzerinde çalıştığı iki dosyada (`SearchFeature/Components/PreviewSearchSources.swift:46`, `PlaceService/RemotePlaceSearch.swift:19`, satır uzunluğu) kaldı; bu adımın dosyalarında lint hatası yok.

**Bilinen eksikler**
- Fixture istasyon kimliklerinin varlığını ve biçimini denetlemez (fixture kimlikleri UUID değil).
- Backend'in 422 yanıtındaki alan adı tutarsızlığı `backend-eksikler-2026-12.md`'de açık.

**Sıradaki adım**
- API-6f: arayüzde hata ayrımı, plan adım animasyonu, plan uyarıları, alternatif düğmeleri (`plans/api-6-plan.md`).

## Adım 91 — Ev, iş ve kayıtlı yeri haritada iğneyle seçme

Tarih: 2026-12-20

**Ne yapıldı**
- Kaydetme aramasının ("Ev ekle", "İş ekle", "Kayıtlı ekle", "Konumu değiştir") ilk satırı "Haritada seç". Tam ekran
  harita açılıyor: ortada türün simgesiyle sabit bir iğne, altta adres kartı ve "Bu konumu kaydet". Kullanıcı haritayı
  kaydırıyor; harita durunca iğnenin altındaki adres geliyor. Sağ üstte kapat, kartın üstünde "Konumuma dön" var.
- Harita kullanıcının son konumu çevresinde sokak düzeyinde açılıyor; konum bilinmiyorsa konumu izliyor.
- Adres `GET /places/reverse` ile geliyor. Domain'e `PlaceSearching.address(at:)` eklendi (proje sahibinin onayı,
  2026-12-20). Kaydedilen koordinat iğnenin noktası; adres bulunamazsa ya da bağlantı yoksa yer "Seçilen konum"
  adıyla kaydedilebiliyor.
- Kayıt, aramadaki kayıtla aynı yoldan gidiyor (`SearchModel.savePicked`): başarılıysa sayfalar kapanıyor ve çip
  doluyor, başarısızsa kaydetme aramasında kırmızı bildirim çıkıyor.
- Fixture backend ters geocoding'i yanıtlıyor (25 km içindeki en yakın örnek adres, yoksa `404`).

**Dosyalar**
- Yeni: `SearchFeature/MapPinPickerModel.swift`, `SearchFeature/Components/MapPinPickerView.swift`,
  `SearchFeature/SearchViewPreviews.swift` (önizlemeler `SearchView.swift`'ten taşındı, 400 satır sınırı),
  `FeaturesTests/MapPinPickerModelTests.swift` (4 test), `FeaturesTests/FakeSearch.swift` (`SearchModelTests`'ten
  taşındı)
- Değişen: `OnsarjDomain/Protocols/PlaceSearching.swift`; `PlaceService/RemotePlaceSearch.swift`, `PlaceRequests.swift`,
  `PlaceMapper.swift`, `Fixtures/FixturePlaceBackend.swift`; `SearchFeature/SearchModel.swift`, `SearchView.swift`,
  `Components/SearchRowView.swift`, `Components/PreviewSearchSources.swift`; `DesignSystem/AppIcon.swift`
  (`chooseOnMap`); `Localizable.xcstrings` (6 anahtar: `mapPicker.*`); `ServicesTests/RemotePlaceSearchTests.swift`,
  `RouteServicesFixtureTests.swift`; `Docs/Backend/places.md`

**Kararlar**
- Ekran arama özelliğinin içinde (`fullScreenCover`); App/ ve `AppRouter` değişmedi.
- İğnenin noktası görünen bölgenin Mercator ortasından hesaplanıyor (`MapEngine`'e dokunmadan, `onCameraIdle` ile).
- Adres bulunamayınca kayda izin verilmesi ve "Seçilen konum" adı benim varsayımım; ürün kararı farklıysa değişir.
- `SearchFeature` `LocationKit`'e bağlı olmadığı için (bağımlılık listesi değişmedi) konum hiç yoksa harita dünya
  görünümünde açılıyor.

**Doğrulama**
- `verify.sh quick` ✓ — `lint 0:03 · build 0:04 · tests(Core) 0:05 · tests(Domain) 0:03 · tests(Features) 0:24 ·
  tests(Services) 0:07 · toplam 0:46`
- iOS 27 (iPhone 17) ve iOS 18.5 (iPhone 16) simülatöründe fixture backend ile denendi: "Ev ekle" → "Haritada seç" →
  adres "Yeniköy Mahallesi" geldi → harita kaydırıldı → "Bu konumu kaydet" → "Yer kaydedildi", çip "Ev" oldu.
- UI testi yazılmadı.

**Bilinen eksikler**
- Harita ekranı için UI testi yok.
- Mapbox logosu, ana sayfadaki gibi, alttaki kartın altında kalıyor; bilgi butonu görünür.

**Sıradaki adım**
- Proje sahibinin incelemesi; istenirse "Haritada seç" için UI testi.

---

## Adım 90 — Aramadaki kayıtlı yer çipleri bağlandı (Ev, İş, Kayıtlı ekle)

Tarih: 2026-12-20

**Ne yapıldı**
- Arama açılınca kayıtlı yerler yükleniyor (`SearchModel.loadSavedPlaces`). Ev ya da iş kayıtlıysa çip "Ev" / "İş"
  olarak görünüyor, diğer kayıtlı yerler adlarıyla yanında duruyor. Yüklenemezse çipler "Ev ekle" / "İş ekle" kalıyor.
- Dolu çipe dokunmak yeri doğrudan seçiyor, konum yeniden aranmıyor. Ana aramada Hedefler "Benim konumum → Ev" ile
  açılıyor, Hedefler'in seçim aramalarında (durak, başlangıç, hedef) nokta olarak yazılıyor.
- "Ev ekle", "İş ekle", "Kayıtlı ekle" ve dolu çipe basılı tutunca çıkan "Konumu değiştir", aramanın üstünde aynı
  kaynaklarla kaydetme aramasını açıyor (`SearchMode.save`). Kaydedilince sayfa kapanıyor, çip doluyor ve "Yer
  kaydedildi" görünüyor. Basılı tutunca çıkan "Sil" onay soruyor; silinemezse çip geri geliyor ve kırmızı bildirim
  çıkıyor.
- `SearchView`'ın kullanılmayan `onSetHome`, `onSetWork`, `onAddSaved` kapanışları kaldırıldı. Kaydetme arama
  özelliğinin içinde yapıldığı için App/'te yeni geçiş yok. `CategoryChip`'e hazır metinli başlatıcı eklendi.

**Dosyalar**
- Yeni: `Packages/Features/Tests/FeaturesTests/SearchSavedPlacesTests.swift` (5 test)
- Değişen: `SearchFeature/SearchModel.swift`, `SearchView.swift`, `Components/SavedPlacesChips.swift`,
  `Components/PreviewSearchSources.swift` (önizlemede kayıtlı ev); `DesignSystem/Components/CategoryChip.swift`;
  `App/RootView.swift`, `App/Navigation/RouteSheet.swift`, `App/Navigation/SavedItemsSheet.swift` (kaldırılan
  kapanışlar); `FeaturesTests/SearchModelTests.swift` (`FakeSearch` artık dosya dışından görülebiliyor)

**Kararlar**
- Yeni metin anahtarı yok; "Kaydedilenler"in anahtarları kullanılıyor (`saved.places.home/work`,
  `saved.menu.changeLocation`, `saved.places.deleteTitle`, `saved.places.saved`).
- Kayıtlı yerin adı ve simgesi `SearchSavedPlaceText`'te, `SavedPlacesFeature/SavedText`'teki eşlemeyle aynı. Özellikler
  birbirini import edemediği için iki yerde duruyor (birkaç satır). Üçüncü kullanım çıkarsa ortak yere taşınmalı.
- Evi haritada iğneyle seçmek onaylandı ve Adım 91'de yapıldı.

**Doğrulama**
- `verify.sh quick` ✓ — `lint 0:03 · build 0:04 · tests(Features) 0:11 · toplam 0:18`
- iOS 27 simülatörde (fixture backend, kayıtlı kullanıcı) elle denendi: "Ev ekle" → "Gazi" → Gaziantep kaydedildi, çip
  "Ev" oldu; "Ev"e dokununca Hedefler açıldı; "Durak ekle" aramasında da "Ev" çipi görünüyor. Bu adım için UI testi
  yazılmadı.

**Bilinen eksikler**
- iOS 18 denetimi Adım 91 ile birlikte yapıldı.

**Sıradaki adım**
- Adım 91 (haritada seçme).

---

## Adım 89 — Ortak nötr avatar; telefon ve kod sayfaları ortalı düzene geçti

Tarih: 2026-12-20

**Ne yapıldı**
- Ortak kişi rozeti `DesignSystem/Components/InitialsAvatar` eklendi. Nötr gri geçişli, ince kenarlı; baş harf yoksa
  kişi simgesi gösteriyor. Ad sayfası, Ayarlar'daki profil kartı ve Profili düzenle artık bu rozeti kullanıyor. Düz siyah
  (`actionPrimary`) rozet kalktı.
- Telefon ve SMS kodu sayfaları ad sayfasıyla aynı dile geçti: simge, başlık ve açıklama ortalı. "Kod gelmedi mi?"
  satırı ortalı. Numara alanı ve ülke düğmesi hap biçimli.
- Kullanılmayan `FormTextField` silindi. Tüm dosyası korunan dosya sayısı 4'e indi (6.8 eşiği 5).
- `IconBadge` çapı sabit sayı yerine `Spacing` token'ından geliyor (56 pt, aynı boyut).

**Dosyalar**
- Eklenen: `DesignSystem/Components/InitialsAvatar.swift`
- Değişen:
  - `AuthFeature/NameEntryView.swift`, `PhoneEntryView.swift`, `VerificationCodeView.swift`
  - `AuthFeature/Components/PhoneNumberField.swift`, `IconBadge.swift`, `ResendCodeButton.swift`
  - `ProfileFeature/Components/SettingsProfileCard.swift`, `EditProfilePage.swift`
  - `PROGRESS.md` "Şu an neredeyiz" (korunan dosya listesi)
- Silinen: `DesignSystem/Components/FormTextField.swift`

**Kararlar**
- Avatar her yerde nötr ve tek bileşen (proje sahibinin onayı, 2026-12-20).

**Doğrulama**
- `verify.sh quick` geçti: `lint 0:02 · build 0:09 · tests(Core) 0:07 · tests(Features) 0:30 · toplam 0:49`.
- `verify.sh ui GuestPromptPresentationTests SignInPresentationTests AccountSettingsPresentationTests` geçti, 7/7:
  `build 0:07 · ui 2:29 · toplam 2:36`.
- Ekran görüntüleri: `/mnt/project-files/kayit-sayfalari/`.

**Bilinen eksikler**
- Telefon ve kod sayfalarında üst çubuk başlığı ("Giriş yap" / "Hesap oluştur") duruyor; geri ve X için gerekli.
- `PrimaryButton` köşeli; hap biçimi tüm uygulamayı etkileyeceği için değiştirilmedi.

**Sıradaki adım**
- Backend: API-6 kalanı.

---

## Adım 88 — Ad-soyad sayfası yenilendi (Luma dili), kayıtta onay kutusu kalktı

Tarih: 2026-12-20

**Ne yapıldı**
- Ad-soyad sayfası proje sahibinin referanslarındaki düzene göre yeniden yapıldı (görseller kopyalanmadı). "Hesap
  oluştur" üst çubuğu ve gri simge kalktı. Üstte Onsarj simgesinden (halka ve şimşek) açık gri desen var; durum
  çubuğunun arkasına uzanıyor, aşağı doğru soluyor. Ortada nötr gri geçişli rozet var: ad boşken kişi simgesi, ad
  yazıldıkça baş harfler (ör. "AK") gösteriyor. Başlık ve açıklama ortalı.
- "Ad" ve "Soyad" alanları etiketli, hap biçimli, açık gri dolgulu. Yer tutucuları "Adını yaz" ve "Soyadını yaz".
  Alt düğme "Devam" yerine "Hesabı oluştur".
- Onay kutusu ve pazarlama anahtarı kayıttan kaldırıldı (proje sahibinin kararı, 2026-12-20). Düğmenin altında tek
  satır not var: "Hesabı oluşturarak Kullanım Şartları'nı kabul etmiş ve Aydınlatma Metni'ni okumuş olursun." Belge
  adları bağlantı. Düğmeye dokunmak kabul sayılır ve `terms` / `privacy` yazılır. Pazarlama izni yalnızca Ayarlar →
  Gizlilik ve veri'de; kaydı olmayan izin kapalı sayılır.
- Baş harf kuralı (`AccountInitials`) iki özellik kullandığı için `OnsarjCore`'a `NameInitials` olarak taşındı.
- Desen ortak bileşen oldu (`DesignSystem/Components/BrandPatternBackdrop`); profil sayfalarında da kullanılabilir.
  Logonun simgesi tek renkli şablon olarak ayrıldı (`brand-mark.imageset`, `BrandAsset.mark`).

**Dosyalar**
- Eklenen:
  - `Core/Sources/OnsarjCore/NameInitials.swift`, `Core/Tests/CoreTests/NameInitialsTests.swift`
  - `DesignSystem/Components/BrandPatternBackdrop.swift`
  - `DesignSystem/Resources/Media.xcassets/brand-mark.imageset`
  - `DesignSystem/Resources/Media.xcassets/Icons/lucide-user-round.imageset`
  - `AuthFeature/Components/SignUpConsentNotice.swift`
- Değişen:
  - `AuthFeature/NameEntryView.swift` (yeniden yazıldı), `NameEntryModel.swift`, `ConsentAgreementModel.swift`
    (yalnızca zorunlu belgeler), `ConsentUpdateView.swift` (`linkKey` buraya taşındı)
  - `DesignSystem/AppIcon.swift` (`.person`), `BrandAsset.swift` (`mark`), `SemanticColors.swift` (`backdropPattern`, `avatarGradientStart`,
    `avatarGradientEnd`, `onAvatar`, `avatarBorder`; hepsi nötr gri / ink)
  - `ProfileFeature/EditProfilePage.swift`, `Components/SettingsProfileCard.swift` (`NameInitials`)
  - `Localizable.xcstrings`: eklenen `signup.name.action.create`, `signup.name.prompt.first` / `.last`,
    `consent.signup.notice`; silinen `signup.name.navTitle`, `signup.name.action.continue`, `consent.required.label`,
    `consent.marketing.label`, `consent.marketing.note`
  - `Features/Tests/FeaturesTests/ConsentFeatureTests.swift`, `AccountSettingsTests.swift` (baş harf testleri Core'a)
  - `OnsarjUITests/GuestPromptPresentationTests.swift`
  - `Docs/Backend/account.md` (kayıtta rıza akışı)
- Silinen:
  - `AuthFeature/Components/ConsentAgreementSection.swift`
  - `ProfileFeature/AccountInitials.swift`
  - `AuthFeature/Resources/Media.xcassets/user-entry-icon.imageset`

**Kararlar**
- Kayıtta onay kutusu yok; düğmenin altındaki bağlantılı not kabul sayılır. Kampanya izni kayıtta sorulmaz (açık rıza
  ayrı ve isteğe bağlı olmalı), Ayarlar'da kalır. Proje sahibinin onayı, 2026-12-20.

**Doğrulama**
- `verify.sh quick` geçti (son hâl): `lint 0:03 · build 0:18 · tests(Core) 0:05 · toplam 0:26`; Features testleri bir
  önceki koşuda geçti: `lint 0:03 · build 0:21 · tests(Core) 0:07 · tests(Features) 0:30 · toplam 1:01`.
- `verify.sh ui GuestPromptPresentationTests` geçti, 3/3: `build 0:06 · ui 1:06 · toplam 1:12`.
  `ConsentPresentationTests` ve `AccountSettingsPresentationTests` bu görev içinde geçti.
- `brand-mark` derlenen uygulamanın `Core_DesignSystem.bundle/Assets.car` dosyasında var.
- Ekran görüntüleri: `/mnt/project-files/ad-soyad/`.

**Bilinen eksikler**
- Telefon ve SMS kodu sayfaları hâlâ eski düzende (sol hizalı başlık, gri simge); bu sayfayla aynı dile getirilmeli.
- Ayarlar ve Profili düzenle'deki rozet hâlâ düz koyu (`actionPrimary`); bu sayfadaki nötr rozetle eşitlenmeli.
- `PrimaryButton` köşeli; referanstaki hap biçimi tüm uygulamayı etkileyeceği için değiştirilmedi.

**Sıradaki adım**
- Telefon ve kod sayfalarını aynı dile getirmek; API-6 kalanı.

---

## Adım 87 — İstasyon detay modalı yeniden tasarlandı

Tarih: 2026-12-20

**Ne yapıldı**
- Proje sahibinin geri bildirimiyle (Yandex Go ve Uber örnekleri) pin detayı baştan düzenlendi. Üstte sabit başlık:
  küçük ağ logosu (`Station.network.logoURL`, gri daire; logo yoksa şimşek), ağ adı `sectionTitle` (eskiden `title`),
  altında istasyon adı. Sağda gölgesiz, açık gri yuvarlak paylaş ve kapat düğmeleri (eskiden harita düğmesi: beyaz
  yüzey ve gölge).
- "Yol tarifi al" kayan içerikten çıkıp altta sabit çubuğa taşındı; yanında favori, aynı yükseklikte gri yuvarlak
  düğme. Kalp artık nötr (`textPrimary`), yeşil ve büyük değil; detay yüklenirken soluk ve pasif.
- "Aşağıda içerik var" ipucu: sistem tutamacı, alt çubuğun üstünde solma (içerik altından kayar, orta kademede bir
  sonraki kart yarım görünür) ve açılışta bir kez kaydırma çubuğu (`scrollIndicatorsFlash`, iOS 17+).
- Listeden itilen detayda üstte geri + paylaş + kapat, altında başlık. Plan sonucundan itilen detayda alt çubuk yok,
  favori üstte paylaşın yanında (yönetici onayı). Oylar sayfasının geri/kapat düğmeleri de aynı gri daireye geçti.
- DesignSystem'e `CircleIconButton` eklendi (sayfa içi gri yuvarlak düğme; `regular` 44 pt, `large` birincil düğme
  yüksekliği; `ShareLink` için `circleIconButtonSurface()`).

**Dosyalar**
- Yeni: `Packages/Core/Sources/DesignSystem/Components/CircleIconButton.swift`,
  `Packages/Features/Sources/StationDetailFeature/Components/NetworkLogo.swift`
- Değişen: `StationDetailFeature/StationDetailView.swift`, `StationDetailFeature/StationRatingsPage.swift`,
  `StationDetailFeature/Components/FavoriteButton.swift`, `OnsarjUITests/StationRatingsPresentationTests.swift`
  ("Oyları göster" sabit alt çubuğun üstüne çıkana kadar kaydırılıyor)

**Kararlar**
- Sistem `.sheet` (orta/büyük) korunuyor (Adım 42, 2.9); App/ katmanı, Domain ve API değişmedi, yeni metin anahtarı yok.
- `ModalHeader`'ın X dairesi `CircleIconButton` ile aynı görünüyor ama bu adımda ona dokunulmadı (paralel Luma işi
  dosyayı değiştiriyordu). İki iş birleşince `ModalHeader` bu bileşeni kullanabilir.

**Doğrulama**
- `verify.sh quick` ✓ — `lint 0:03 · build 0:05 · tests(Core) 0:06 · tests(Features) 0:28 · toplam 0:44`
- `verify.sh ui StationDetailPresentationTests StationRatingsPresentationTests`: detay testi ✓; oylar testi ilk koşuda
  "Oyları göster" alt çubuğun altında kaldığı için başarısız oldu, test düzeltildi ve yeniden koşuldu:
  `verify.sh ui StationRatingsPresentationTests` ✓ — `build 0:05 · ui 0:44 · toplam 0:49`
- iOS 27 (iPhone 17) pinden açılan detay ve iOS 18.5 (iPhone 16) listeden açılan detay ekran görüntüsüyle denetlendi.

**Bilinen eksikler**
- Backend'de ağların çoğunda logo yok (backend-eksikler.md); o istasyonlarda başlıkta şimşek görünür.
- SE × xxxLarge matrisi yalnızca önizlemelerle (mevcut `StationDetailViewPreviews`) sağlanıyor; simülatörde denenmedi.

**Sıradaki adım**
- Proje sahibinin görsel onayı; istenirse `ModalHeader`'ın `CircleIconButton`'a geçirilmesi.

---

## Adım 86 — API-7d: rızalar (kayıtta onay, güncel şartlar, pazarlama izni)

Tarih: 2026-12-20

**Ne yapıldı**
- Domain'e rıza modeli eklendi: `ConsentKind` (şartlar, aydınlatma, pazarlama; ilk ikisi zorunlu), `Consent`,
  `LegalDocument` ve `ConsentRepository` protokolü. `AppConfig` yasal belgeleri (tür, sürüm, https adresi) taşıyor.
- Servis: `RemoteConsentRepository` (`GET` / `PUT /me/consents`; 401 → oturum yok, 422 → reddedildi), DTO + eşleme;
  app-config'te `legal_documents` (B-24). Fixture backend kullanıcı başına rıza tutuyor; `-onsarjConsentScenario
  outdated` eski sürümle açar.
- Kayıt akışı: ad ekranında zorunlu onay kutusu ("Kullanım şartlarını ve aydınlatma metnini okudum…"), belge
  bağlantıları ve isteğe bağlı pazarlama anahtarı. Onaylanmadan "Devam" açılmıyor; kayıt sırasında önce rızalar yazılıyor.
- Şartlar güncellenince (ya da rızası olmayan eski hesapta) açılışta bir kez tam ekran "Şartlarımız güncellendi"
  çıkıyor: belgeler, "Kabul ediyorum" ve "Çıkış yap". Kapatılamıyor. Kabul edildikten sonra bir daha çıkmıyor.
- Ayarlar → Gizlilik ve veri'ye "İletişim izinleri" bölümü ve "Kampanya ve duyurular" anahtarı eklendi; kaydedilemezse
  `common.saveFailed` bildirimi gösteriliyor ve anahtar eski hâline dönüyor.

**Dosyalar**
- Eklenen:
  - `Domain/Sources/OnsarjDomain/Models/Consent.swift`, `Protocols/ConsentRepository.swift`,
    `Domain/Tests/DomainTests/ConsentTests.swift`
  - `Services/Sources/AuthService/DTO/ConsentDTOs.swift`, `DTO/ConsentMapper.swift`, `RemoteConsentRepository.swift`
  - `Services/Tests/ServicesTests/ConsentRepositoryTests.swift`
  - `AuthFeature/ConsentServices.swift`, `ConsentAgreementModel.swift`, `ConsentUpdateModel.swift`,
    `ConsentUpdateView.swift`, `Components/ConsentAgreementSection.swift`, `Components/PreviewConsentSources.swift`
  - `ProfileFeature/MarketingConsentModel.swift`
  - `Features/Tests/FeaturesTests/ConsentFeatureTests.swift`
  - `App/Navigation/ConsentUpdate.swift`, `App/Navigation/ConsentUpdatePresenter.swift`
  - `OnsarjUITests/ConsentPresentationTests.swift`
- Değişen:
  - `OnsarjDomain/Models/AppConfig.swift` (`legalDocuments`)
  - `AuthService/AuthRequests.swift`, `Fixtures/FixtureAuthBackend.swift`
  - `EntitlementService` app-config DTO, eşleme ve fixture JSON'u (`legal_documents`)
  - `Services/Tests` `AuthHarness`, `AppConfigProviderTests`
  - `AuthFeature/NameEntryModel.swift`, `NameEntryView.swift`, `SignInFlow.swift`
  - `ProfileFeature/PrivacyPage.swift`, `SettingsView.swift`, `SettingsPreviews.swift`
  - `App/Composition/BackendDependencies.swift`, `AppDependencies.swift`; `App/Navigation/AppRouter.swift`
    (`consentUpdate`), `RootView.swift`, `SignInSheet.swift`
  - `Localizable.xcstrings`: `consent.*`, `privacy.section.communication`
  - `OnsarjUITests/GuestPromptPresentationTests.swift` (kayıtta onay kutusu)
  - `Docs/Backend/account.md` ("Rızalar (API-7d)"), `Docs/Backend/backend-eksikler.md` (B-24)

**Kararlar** (proje sahibinin onayı, 2026-12-20)
- Belge sürümleri ve adresleri backend'den app-config ile gelir (B-24).
- Şartlar güncellenince açılışta bir kez onay istenir. Rızası olmayan mevcut hesaplar da aynı ekranı görür.
- `AppRouter`'a `consentUpdate` durumu eklendi (onaylanan plan kapsamında). Yeni `Route` yok; ekran tam ekran modal.
- Misafirden rıza istenmez; hesap oluşturunca istenir.

**Doğrulama**
- `verify.sh quick` geçti: `lint 0:03 · build 0:14 · tests(Core) 0:05 · tests(Domain) 0:04 · tests(Features) 0:31 ·
  tests(Services) 0:12 · toplam 1:09` (Domain 80, Features 108, Services 189 test).
- `verify.sh ui ConsentPresentationTests GuestPromptPresentationTests SettingsPresentationTests
  AccountSettingsPresentationTests` geçti, 8/8: `build 0:07 · ui 2:57 · toplam 3:05`.
- Ekran görüntüleri: `/mnt/project-files/rizalar/`.

**Bilinen eksikler**
- Backend `legal_documents` göndermeden (B-24) Release'de onay kutusu ve güncelleme ekranı görünmez; fixture'da görünür.
- Başka bir alt sayfa açıkken güncelleme ekranı açılamazsa bir sonraki tetikte ya da açılışta yeniden denenir.
- Belge bağlantıları fixture'da `example.com` adreslerine gidiyor; gerçek adresler backend'den gelecek.

**Sıradaki adım**
- API-6 kalanı (6e/6f/6g), aramada kayıtlı yer çipleri, B-22 sonrası "Son planlar".

---

## Adım 85 — Bildirim kartı yenilendi (koyu kart, ses, kayarak giriş)

Tarih: 2026-12-20

**Ne yapıldı**
- `StatusToast` renkli haptan, proje sahibinin örnek görselindeki karta geçti. Kart kenar boşluğundan kenar
  boşluğuna uzanıyor; zemin soldan sağa türün tonundan (başarıda koyu yeşil, hatada koyu kırmızı) yarı saydam koyuya
  geçen doğrusal geçiş (malzeme üstünde), ince açık kenarlı, iki temada aynı.
  Solda halkalı simge var: başarıda yeşil `circle-check`, hatada kırmızı `circle-alert`. Ortada beyaz başlık,
  altında isteğe bağlı gri açıklama (`detail`); sağda her zaman X var.
- Kart 3 sn sonra kendiliğinden kapanıyor (VoiceOver açıkken kapanmıyor); X ile ya da yukarı kaydırınca da kapanıyor.
  Tam genişlik olduğundan görünür kaldığı sürece üst köşe düğmelerini örtüyor (proje sahibinin onayladığı plan).
- Kart yukarıdan yaylı hareketle kayarak giriyor; "Hareketi Azalt" açıkken solarak geliyor.
- Ses eklendi (proje sahibinin isteği, 2026-12-20): tasarımcının sesleri. Başarıda `eklendi.wav`, hatada
  `eklenemedi.wav` çalıyor (`AudioServicesPlaySystemSound`: sessiz anahtarına uyuyor, ses oturumuna dokunmuyor).
  Uygulamanın kendi push sesi `yanki.wav` `App/Resources/Sounds/`'ta; backend'den `aps.sound` istendi (B-25).
- Açıklama satırı şimdilik yalnızca "Plan kaydedildi."de var: "Kaydedilenler'de bulabilirsin."

**Dosyalar**
- Eklenen:
  - `DesignSystem/Components/StatusToastSound.swift`
  - `DesignSystem/Resources/Sounds/eklendi.wav`, `eklenemedi.wav`, `App/Resources/Sounds/yanki.wav`
  - `DesignSystem/Resources/Media.xcassets/Icons/lucide-circle-alert.imageset`
  - `Packages/Core/Tests/CoreTests/StatusToastTests.swift`
- Değişen:
  - `DesignSystem/Components/StatusToast.swift`: `detail`, `announcement`; `.centered` yer kaldırıldı.
  - `StatusToastView.swift` (yeniden yazıldı), `StatusToastHost.swift`, `StatusToastModifier.swift`
  - `DesignSystem/SemanticColors.swift`: `feedbackError` / `feedbackSuccess` / `onFeedback` yerine `toastBackground`,
    `toastSuccessTint`, `toastErrorTint`, `toastBorder`, `onToast`, `onToastSecondary`, `toastSuccess`, `toastError`.
  - `DesignSystem/AppIcon.swift`: `.failure` → `circle-alert`.
  - `RoutePlanningFeature/PlanSaveModel.swift`
  - `Localizable.xcstrings`: `routePlanning.save.done.detail`.
  - `OnsarjUITests/StatusToastPresentationTests.swift`, `SavedPlansPresentationTests.swift`
  - `Docs/Backend/backend-eksikler.md` (B-24, B-25)

**Kararlar**
- Bildirim sesleri tasarımcıdan geldi (eklendi, eklenemedi, yankı). B-24 (yasal belge sürümü) ve B-25 (push sesi)
  `Docs/Backend/backend-eksikler.md`'ye yazıldı.

**Doğrulama**
- `verify.sh quick` geçti: `lint 0:03 · build 0:22 · tests(Core) 0:08 · tests(Features) 0:34 · toplam 1:07`.
- `verify.sh ui StatusToastPresentationTests SavedPlansPresentationTests` geçti: `build 0:07 · ui 2:22 · toplam 2:29`;
  renk geçişinden sonra yeniden: `build 0:06 · ui 2:11 · toplam 2:18`.
- Ekran görüntüleri: `/mnt/project-files/bildirim-yenileme/`.

**Bilinen eksikler**
- Ses cihazda denenmedi; simülatörde dinlenemiyor.
- Push bildirimleri bağlı değil; `yanki.wav` backend `aps.sound` gönderince çalacak.

**Sıradaki adım**
- API-7d: rızalar (B-24, veri katmanı, kayıt akışında onay, güncel şartlar onayı, pazarlama izni).

---

## Adım 84 — Profili düzenle sayfası (Luma örneği)

Tarih: 2026-12-20

**Ne yapıldı**
- Ayarlar'daki "Profili düzenle" satırı ve Hesap'taki "Ad soyad" satırı artık ayrı bir **Profili düzenle** sayfası
  açıyor (Ayarlar yığınında, `SettingsPage.editProfile`): üstte baş harf rozeti, altında Luma örneğindeki gibi
  etiket solda / alan sağda **Ad** ve **Soyad** kartı, sağ üstte onay (Kaydet) dairesi. Değişiklik yokken ya da ad
  geçersizken onay pasif; kaydedince Hesap'a dönülür, hata olursa global bildirim çıkar.
- Ad ve soyad kuralı Domain'de ortak tip oldu: `PersonName` (birleştirme, boşluk temizliği, uzunluk sınırı,
  tam addan ayırma: son kelime soyad). Kayıt ekranındaki ad girişi (`NameEntryModel`) de bu tipi kullanıyor;
  iki ekran aynı kuralla doğruluyor.
- Backend tek `full_name` tuttuğu için sayfa iki alanı birleştirip mevcut `PATCH /me` ile gönderiyor; sözleşme değişmedi.
- Backend'den profil fotoğrafı (`avatar_url`, yükleme/silme) ve ayrı `given_name` / `family_name` istendi (B-23).
  Fotoğraf gelene kadar rozet baş harfleri gösteriyor.
- Örnekteki "Bio" ve "Sosyal bağlantılar" bilerek eklenmedi: bir şarj/rota uygulamasında karşılığı yok.
- `ModalHeader.CircleAction`'a `isEnabled` eklendi (pasif onay dairesi için).

**Dosyalar**
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/PersonName.swift`,
  `Packages/Domain/Tests/DomainTests/PersonNameTests.swift`,
  `Packages/Features/Sources/ProfileFeature/EditProfileModel.swift`,
  `Packages/Features/Sources/ProfileFeature/EditProfilePage.swift`
- Değişen: `AuthFeature/NameEntryModel.swift`, `ProfileFeature/AccountModel.swift` (`save` sonucu döner),
  `ProfileFeature/AccountPage.swift`, `ProfileFeature/SettingsView.swift`, `ProfileFeature/SettingsListPage.swift`,
  `ProfileFeature/SettingsPreviews.swift`, `ProfileFeature/Components/SettingsProfileCard.swift`,
  `DesignSystem/Components/ModalHeader.swift`, `Localization/Resources/Localizable.xcstrings` (açıklama),
  `Features/Tests/FeaturesTests/AccountSettingsTests.swift` (`EditProfileModelTests`),
  `OnsarjUITests/AccountSettingsPresentationTests.swift`, `Docs/Backend/backend-eksikler.md` (B-23),
  `Docs/Backend/account.md`

**Kararlar**
- Domain'e `PersonName` eklendi (Domain değişikliği; proje sahibine karar kartıyla soruldu, önerilen seçenekle ilerlendi).
- Profil fotoğrafı ve ayrı ad/soyad alanları backend'e B-23 olarak yazıldı (P3).

**Doğrulama**
- `verify.sh ui AccountSettingsPresentationTests SettingsPresentationTests SignInPresentationTests`: 5/5 geçti,
  `build 0:07 · ui 1:59 · toplam 2:06`.
- `verify.sh quick` ilk koşuda lint'e takıldı (AccountPage doküman satırı 174 karakter); satır bölündü. Yeniden koşu
  geçti (Domain 76, Features 99 test): `lint 0:03 · build 0:11 · tests(Core) 0:06 · tests(Domain) 0:03 ·
  tests(Features) 0:27 · toplam 0:50`.

**Bilinen eksikler**
- Profil fotoğrafı yok (B-23 bekleniyor). Backend ayrı ad/soyad verene kadar "son kelime soyad" ayrımı çok kelimeli
  soyadlarda yanlış bölebilir; kullanıcı düzeltip kaydedebilir.

**Sıradaki adım**
- API yol haritasına dönüş: 7d (onaylar), API-6 kalanı (6e/6f/6g), aramada kayıtlı yer çipleri, B-22 sonrası Son planlar.

---

## Adım 83 — Ayarlar yapısı Luma örneğine göre (profil kartı, bölümler, çıkış)
2026-12-20

### Ne yapıldı
- Ayarlar listesinin üstünde **profil kartı** (`SettingsProfileCard`): baş harf rozeti, ad, "Profili görüntüle" (Hesap
  sayfası) ve "Profili düzenle" (ad soyad değer modalı). Hesap okunamadıysa "Hesap" yazar, düzenle satırı gizlenir.
- Liste gri başlıklı bölümlere ayrıldı: **Sürüş** (Araç, Şarj, Rotalama), **Tercihler** (Ekran ve görünüm, Gizlilik
  ve veri), **Kaynaklar** (Destek Merkezi, Hakkında). Ayrı "Hesap" satırı kaldırıldı; profil kartı onun yerini aldı.
- **"Çıkış yap"** listenin sonuna, kırmızı karolu kendi grubuna taşındı (onay uyarısıyla); Hesap sayfasından kaldırıldı.
- Hesap sayfası: rozet/ad başlığı kaldırıldı (profil kartında); "Temel bilgiler" bölümü ve kendi grubunda sola
  hizalı kırmızı **"Hesabı sil"** satırı.
- `SettingsRow`'a `accessory: .none` ve `isDestructive` eklendi; `AppIcon.signOut` (Lucide `log-out`) eklendi.

### Dosyalar
- Yeni: `ProfileFeature/Components/SettingsProfileCard.swift`,
  `DesignSystem/Resources/Media.xcassets/Icons/lucide-log-out.imageset/`
- Değişen: `ProfileFeature/SettingsListPage.swift`, `SettingsView.swift`, `AccountPage.swift`,
  `SettingsPreviews.swift`, `Components/SettingsRow.swift`; `DesignSystem/AppIcon.swift`;
  `Localizable.xcstrings` (`settings.profile.view`, `settings.profile.edit`, `settings.section.driving`,
  `settings.section.preferences`, `settings.section.resources`; `account.section.personal` → "Temel bilgiler");
  UI testleri `AccountSettingsPresentationTests`, `SignInPresentationTests`, `GuestPromptPresentationTests`,
  `VehicleSettingsPresentationTests` (profil kartı `settings.profile` kimliğiyle, çıkış listeden).

### Kararlar
- Proje sahibinin isteği (Luma ayarlar görüntüsü). Araç karosu maviye geçti (Hesap satırı kalktığı için).

### Doğrulama
- `verify.sh quick` ✓ — `lint 0:03 · build 0:09 · tests(Core) 0:05 · tests(Features) 0:26 · toplam 0:44`.
- `verify.sh ui AccountSettingsPresentationTests SettingsPresentationTests SignInPresentationTests
  GuestPromptPresentationTests VehicleSettingsPresentationTests` 10/10 ✓ — `build 0:06 · ui 3:45 · toplam 3:52`.
- Görüntüler: `/mnt/project-files/ayarlar-yapisi/`. iOS 18 denetimi yapılmadı.

### Bilinen eksikler
- Ekran ve görünüm'deki tema seçimi hâlâ bölümlü seçici (önizlemeli kutucuk önerildi, karar bekliyor).

### Sıradaki adım
- Proje sahibinin değerlendirmesi.

---

## Adım 82 — Ayarlar ve Hesap ekranları Luma tarzında
2026-12-20

### Ne yapıldı
- **Renkli simge karosu** `IconTile` (DesignSystem): yuvarlatılmış kare içinde beyaz simge, yazıyla büyür. Tonlar
  paletin 500 basamakları (`blue, green, amber, indigo, violet, purple, red, gray`); simge rengi yeni
  `Theme.onIconTile` token'ı (iki temada beyaz).
- Ayarlar listesi satırları renkli karolu: Hesap mavi, Araç yeşil, Şarj turuncu, Rotalama çivit, Ekran ve görünüm
  mor, Gizlilik gri, Destek Merkezi eflatun, Hakkında gri. Liste gövdesi üç gruba (`accountGroup`, `preferencesGroup`,
  `infoGroup`) bölündü.
- Bölüm başlıkları (Profil ve Garaj `SettingsSection`) küçük, gri ve satır metniyle aynı hizada.
- Hesap: ad/telefon/e-posta "Kişisel bilgiler" başlıklı bölümde; "Çıkış yap" ve "Hesabı sil" kapsül yerine kartlarla
  aynı köşeli grup satırı (`SettingsActionButton`).
- Ekran ve görünüm: "Harita türü" etiketi başlıkla aynı hizaya alındı.

### Dosyalar
- Yeni: `Packages/Core/Sources/DesignSystem/Components/IconTile.swift`
- Değişen: `DesignSystem/SemanticColors.swift` (`onIconTile`), `Localization/Resources/Localizable.xcstrings`
  (`account.section.personal`), `ProfileFeature/Components/SettingsRow.swift` (`iconTone`),
  `ProfileFeature/Components/SettingsPageChrome.swift`, `ProfileFeature/Components/SettingsActionButton.swift`,
  `ProfileFeature/SettingsListPage.swift`, `ProfileFeature/AccountPage.swift`, `ProfileFeature/DisplaySettingsPage.swift`,
  `GarageFeature/Components/SettingsRow.swift`

### Kararlar
- `IconTile.Tone` renk adı taşır: ton anlam taşımaz, satırları yalnızca birbirinden ayırır (6.5'in bilinçli istisnası,
  dosyada gerekçesiyle yazılı).

### Doğrulama
- `verify.sh quick` ✓ — `lint 0:03 · build 0:19 · tests(Core) 0:07 · tests(Features) 0:31 · toplam 1:01`.
- `verify.sh ui SettingsPresentationTests AccountSettingsPresentationTests VehicleSettingsPresentationTests` 5/5 ✓ —
  `build 0:06 · ui 2:18 · toplam 2:24`.
- Görüntüler (açık ve koyu) incelendi: `/mnt/project-files/ayarlar-yenileme/`. iOS 18 denetimi yapılmadı.

### Bilinen eksikler
- Ekran ve görünüm'deki tema seçimi Luma'daki çerçeveli önizleme kutucukları yerine hâlâ bölümlü seçici.

### Sıradaki adım
- Proje sahibinin görüntüleri değerlendirmesi.

---

## Adım 81 — Luma tarzı yüzeyler, yeni seçenek menüsü ve modaldan bağımsız bildirim
2026-12-20

### Ne yapıldı
- **Yüzey token'ları ters çevrildi** (proje sahibinin isteği, Luma örneği): açık temada `Theme.backgroundSheet` beyaz,
  `Theme.backgroundCard` açık gri (`gray100`). Koyu tema değişmedi. Kartın içindeki yuvarlak simge zeminleri
  `backgroundSubtle` yerine `backgroundSheet` kullanır (aksi halde gri kartta görünmez kalırdı): istasyon kartı yol
  tarifi düğmesi ve fotoğraf zemini, "Standart" etiketi, kayıtlı yer kutucuğu ve boş plan simgesi.
  Plan özeti kartının kenar çizgisi kaldırıldı.
- **Seçenek menüsü (`ActionMenu`) yeniden yazıldı:** tek beyaz yüzey, tutamak, simge + ad başlığı, açık gri gruplar;
  gölge ve iç içe kart yok. Aşağı sürüklemek kapatır.
- **Bildirim modaldan bağımsız:** `StatusToastCenter` (DesignSystem) uygulamanın tek bildirim noktası; `statusToast`
  değiştiricisi ortamda bu nokta varsa bildirimi oraya iletir. `StatusToastHost` bildirimi ekranın en üstünde,
  ortada çizer; iki yanda köşe düğmelerinin yeri boş kalır. Host, uygulama penceresinin üstündeki saydam
  `StatusToastWindow`'da (App/Scenes) kurulur; pencere dokunuşu yalnızca bildirim alanında alır.
- Bildirim gelince başarı ya da hata titreşimi (`sensoryFeedback`). **Ses yok:** proje sahibi tasarımcının ses dosyası
  vermesini seçti; gelince eklenecek.
- Hap artık içeriği kadar geniş (`StatusToastView` metni tam genişliğe yayılmıyor).

### Dosyalar
- Yeni: `Packages/Core/Sources/DesignSystem/Components/StatusToastCenter.swift`, `StatusToastHost.swift`,
  `App/Scenes/StatusToastWindow.swift`
- Değişen: `DesignSystem/SemanticColors.swift`, `Components/ActionMenu.swift`, `StatusToast.swift` (`centered`
  yerleşimi), `StatusToastModifier.swift`, `StatusToastView.swift`; `App/OnsarjApp.swift`;
  `StationDetailFeature/Components/StationListCard.swift`, `GarageFeature/DrivingProfilesView.swift`,
  `SavedPlacesFeature/SavedPlansSection.swift`, `SavedPlacesFeature/Components/SavedPlaceTile.swift`,
  `RoutePlanningFeature/Components/PlanSummaryCard.swift`, `OnsarjUITests/VehicleSettingsPresentationTests.swift`

### Kararlar
- Bildirim sesi tasarımcıdan gelecek (proje sahibi, 2026-12-20). Apple Pay'in sesi uygulamalara açık değil.
- `statusToast`'un `placement` parametresi yalnızca bildirim noktası olmayan önizlemelerde kullanılıyor; çağrı
  yerleri bu adımda değiştirilmedi.

### Doğrulama
- `verify.sh quick` ✓ — `lint 0:03 · build 0:10 · tests(Core) 0:08 · tests(Features) 0:31 · toplam 0:52`
  (Core 75, Features 108 test). Ses kaldırıldıktan sonra yeniden: `lint 0:03 · build 0:10 · tests(Core) 0:07 ·
  toplam 0:20` ✓.
- `verify.sh ui` tüm 19 sınıf (iOS 27): 41 testten 36 geçti, 3 atlandı (StationLayer yoğun senaryolar), 2 başarısız —
  `build 0:07 · ui 21:01 · toplam 21:09`.
  - Başarısız: `VehicleSettingsPresentationTests` (2 test): eski "Araç ayarları" düğmesini arıyordu. Araç kartındaki
    düğme Adım 77'den beri plan seçeneklerini ("Seçenekler") açıyor. **Düzeltildi** (yönetici isteği): test araç
    ayarlarına Menü → Ayarlar → Araç ile giriyor; aracı silince Ayarlar listesine dönüldüğünü doğrulayıp "Kapat" ile
    kapatıyor. `verify.sh ui VehicleSettingsPresentationTests StatusToastPresentationTests` 4/4 ✓ —
    `build 0:06 · ui 1:36 · toplam 1:43`.
- Ana ekranların görüntüleri incelendi, regresyon görülmedi (`/mnt/project-files/luma-yenileme/`, 19 görüntü).
- iOS 18 denetimi yapılmadı.

### Bilinen eksikler
- Ses dosyası bekleniyor.
- Ayarlar/Hesap ekranlarının Luma tarzı (renkli kare simgeler, bölüm başlıkları) yenilenmesi ayrı adım.

### Sıradaki adım
- Proje sahibinin görüntüleri onaylaması; ardından Ayarlar/Hesap yenilemesi.

---

## Adım 80 — Kaydedilenler yeniden tasarım, Lucide simgeleri ve kayıtlı yerler (API-7c)
2026-12-19

### Ne yapıldı
- **Simge seti Lucide'a geçti** (proje sahibinin kararı): 77 şablon SVG `DesignSystem/Resources/Media.xcassets/Icons`
  altında (`lucide-<ad>`, dolu sürümler `-fill`); `AppIcon` kaynakları ve belgesi güncellendi, `CaseIterable` oldu,
  önizleme ayrı dosyada. Şarj soketleri SF Symbols'ta kaldı. Eksik olan cami simgesi de böylece geldi. Lisans
  Hakkında > Açık kaynak lisansları'na eklendi. CLAUDE.md 6.9 karara göre güncellendi.
- **`ActionMenu`** (DesignSystem): kartların üç noktasıyla açılan, alttan yükselen gruplanmış seçenek menüsü; yıkıcı
  seçenek kırmızı ve ayrı grupta. `Theme.scrim` token'ı eklendi.
- **Kaydedilenler yeniden tasarlandı:** sekmesiz tek sayfa; üstte yan yana kayıtlı yer kartları (Ev, İş, diğerleri,
  "Yer ekle"), altta plan kartları (ad, başlangıç/hedef, simgeli süre/km/durak, tarih). Kaydırarak silme kaldırıldı;
  plan menüsü: Planı aç, Adı düzenle, Sil; yer menüsü: Rota oluştur, Adı düzenle (diğer) / Konumu değiştir (ev, iş),
  Sil. Yerler ve planlar ortak `SavedListModel<Item>` ve ortak ad düzenleme modalını kullanır.
- **Kayıtlı yerler veri katmanı** (`/me/saved-places`): Domain `SavedPlace`, `SavedPlaceError`, `SavedPlaces`;
  `SavedPlacesService` (DTO, eşleme, istekler, `RemoteSavedPlaces`, `FixtureSavedPlaceBackend`).
- **Yer ekleme:** aramaya kayıt kipi (`SearchMode.save`) eklendi; "Ev ekle" vb. kart aramayı "Ev konumunu seç"
  başlığıyla Kaydedilenler'in üstünde açar, seçilen yer kaydedilir, liste yenilenir, yeşil bildirim çıkar. Yer kartı
  Hedefler'i "Benim konumum → yer" ile açar.
- Plan sonucundaki kaydet düğmesi yuvarlak içinde yer imi oldu. Bağlantı hatası yardımcısı (`isConnectionProblem`)
  `Networking`'e public taşındı (uygulamanın açılmamasına yol açan derleme hatası).

### Dosyalar
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/SavedPlace.swift`, `SavedPlaceError.swift`,
  `Protocols/SavedPlaces.swift`, `Tests/DomainTests/SavedPlaceTests.swift`;
  `Packages/Services/Sources/SavedPlacesService/` (`DTO/SavedPlaceDTOs.swift`, `DTO/SavedPlaceMapper.swift`,
  `SavedPlaceRequests.swift`, `RemoteSavedPlaces.swift`, `Fixtures/FixtureSavedPlaceBackend.swift`),
  `Tests/ServicesTests/SavedPlacesTests.swift`; `DesignSystem/Components/ActionMenu.swift`, `AppIconPreview.swift`,
  `Resources/Media.xcassets/Icons/` (77 simge); SavedPlacesFeature: `SavedListModel.swift`, `SavedListSources.swift`,
  `SavedPlacesSection.swift`, `SavedPlansSection.swift`, `SavedItemMenus.swift`, `Components/SavedPlanCard.swift`,
  `SavedPlaceTile.swift`, `SavedMoreButton.swift`, `SavedRenameSheet.swift`, `SavedSectionTitle.swift`,
  `PreviewSavedPlaceList.swift`; `Tests/FeaturesTests/SavedPlacesSectionTests.swift`;
  `ProfileFeature/Resources/license-lucide.txt`; `App/Navigation/SavedItemsSheet.swift`, `PlaceSaveRequest.swift`;
  `Docs/Backend/saved-places.md`.
- Değişen: `AppIcon.swift`, `SemanticColors.swift`, `Networking/APIError.swift`,
  `RoutePlanningService/RemoteRoutePlanner+Errors.swift`, `SavedItemsView.swift`, `SavedItemsSources.swift`,
  `SavedText.swift`, `SavedItemsPreviews.swift`, `SearchFeature/SearchModel.swift`, `SearchView.swift`,
  `SearchMode.swift`, `SearchSources.swift`, `PreviewSearchSources.swift`, `PlanSummaryCard.swift`,
  `OpenSourceLicense.swift`, `Localizable.xcstrings` (+29 anahtar, `saved.tab.plans` silindi),
  `App/Composition/AppDependencies.swift`, `BackendDependencies.swift`, `App/Navigation/AppRouter.swift`,
  `App/RootView.swift`, testler (`SavedPlansModelTests`, `SearchModelTests`), UI testi
  `SavedPlansPresentationTests.swift`, `Docs/Backend/README.md`, `CLAUDE.md` (6.9).
- Silinen: `SavedPlacesService.swift` (yer tutucu), `SavedPlansModel.swift`, `SavedPlansList.swift`,
  `Components/SavedPlanRow.swift`, `Components/SavedPlanRenameSheet.swift`.

### Kararlar
- Simge seti Lucide (proje sahibi, 2026-12-19); bağımlılık değil, SVG kopyası (lucide-static 1.94.0, ISC).
- Kaydedilenler tek sayfa (yerler üstte kart, planlar altta); kaydırarak silme yok, üç nokta menüsü (proje sahibi).
- Ev ve iş kartında başlık türün adı, alt satır kayıt adı; ev/işin konumu yeni `POST` ile değişir (tekil tür).
- Son planlar sekmesi backend uç noktası (B-22) gelince yapılacak.
- K-29 açığı kayıtlı planlarla aynı: aramadan gelen koordinat backend'de saklanıyor (api-inceleme md. 1).

### Doğrulama
- `verify.sh quick` ✓: `lint 0:03 · build 0:04 · tests(Features) 0:10 · toplam 0:17` (Features 103 test / 21 grup;
  aynı turda Core 75, Domain 71, Services 185 test geçmişti). Not: lisans testi ilk koşuda test paketindeki bayat
  kaynak kopyası yüzünden kaldı; DerivedData'daki `FeaturesTests.xctest` silinip yeniden koşulunca geçti.
- `verify.sh ui SavedPlansPresentationTests` ✓ (iOS 27, 2 test: kaydet/adı değiştir/aç/sil ve ev ekle/rota):
  `build 0:07 · ui 1:40 · toplam 1:48`. Ekran görüntüleri incelendi.
- iOS 18 denetimi yapılmadı.

### Bilinen eksikler
- Aramadaki "Ev ekle", "İş ekle", "Kayıtlı ekle" çipleri henüz bağlı değil; kayıtlı yerler aramada çip olarak
  görünmüyor.
- Son planlar (B-22) yok. Uygulamanın diğer ekranlarının yeni simgelerle görsel denetimi yapılmadı.

### Sıradaki adım
- Proje sahibinin tasarım geri bildirimi ve hata listesi; ardından aramadaki kayıtlı yer çipleri.

## Adım 79 — API-7b: kayıtlı planlar (veri katmanı, "Kaydedilenler" ekranı, plan sonucunda Kaydet)

**Tarih:** 2026-12-19

### Ne yapıldı
- Domain: `SavedPlan` (girdi + kayıt anındaki özet, `validName` 1–80 karakter), `SavedPlanError`, `SavedPlans`
  protokolü (listele, kaydet, yeniden adlandır, sil). Proje sahibinin onayıyla.
- Servis: `RemoteSavedPlans` (`/me/saved-plans`), DTO'lar ve eşleme; hata eşlemesi `409 saved_plans_full` →
  `listFull`, kaydederken `404/410` → `planExpired`, `422` → `invalidName`, bağlantı → `offline`. Fixture
  `FixtureSavedPlanBackend` planları `FixtureRoutePlanServer`'dan okur (önerilen ya da alternatif `plan_id`),
  backend gibi doğrular (ad, 50 kayıt sınırı, 404).
- Ekran: `SavedPlacesFeature` içinde "Kaydedilenler" (`SavedItemsView`): başlık, X, sekme denetimi (şimdilik
  yalnızca Planlar). Satır: ad, güzergâh, süre · mesafe · şarj durağı, kayıt tarihi, kalemle yeniden adlandırma
  (`ValueEditSheet`), sola kaydırıp onaylı silme (iyimser, hata olursa geri gelir), boş ve hata halleri, aşağı çekip
  yenileme. Plana dokununca modal kapanır, Hedefler kaydın noktalarıyla açılır ve plan kendiliğinden hesaplanır
  (`SavedPlanLaunch`): kayıtlı girdiden `POST /me/saved-plans/{id}/plans` ile (`RoutePlanRequest.savedPlanID`);
  başlangıç "Benim konumum" ise o anki konumdan `POST /plans` ile. Taslak değişir ya da durak kısıtı eklenirse normal
  plan isteği.
- Plan sonucu: her özet kartının sağ üstünde yer imi; ad modalı ("Antalya → Gaziantep" önerisiyle) ve kayıt
  (`PlanSaveModel`). Kaydedilince yer imi dolar, yeşil bildirim; sınır dolu / süre dolmuş / bağlantı yok mesajları
  modalda kalır.
- Simge: kalp yerine yer imi (`AppIcon.saved`, `.savedSelected`, `.edit`; `savedPlans` kaldırıldı). Ana sayfa düğmesinin
  etiketi "Kaydedilenler". Kalp yalnızca favori istasyonlarda.
- Süre ve mesafe biçimi ortak yere alındı: `OnsarjCore/TravelFormat` (`PlanFormat` ona devreder).

### Dosyalar
- Eklendi: `Packages/Domain/Sources/OnsarjDomain/Models/SavedPlan.swift`, `Models/SavedPlanError.swift`,
  `Protocols/SavedPlans.swift`, `Packages/Domain/Tests/DomainTests/SavedPlanTests.swift`
- Eklendi: `Packages/Services/Sources/RoutePlanningService/RemoteSavedPlans.swift`, `SavedPlanRequests.swift`,
  `DTO/SavedPlanDTOs.swift`, `DTO/SavedPlanMapper.swift`, `Fixtures/FixtureSavedPlanBackend.swift`,
  `Packages/Services/Tests/ServicesTests/SavedPlansTests.swift`
- Eklendi: `Packages/Core/Sources/OnsarjCore/TravelFormat.swift`
- Eklendi: `Packages/Features/Sources/SavedPlacesFeature/` — `SavedItemsView.swift`, `SavedItemsSources.swift`,
  `SavedPlansModel.swift`, `SavedPlansList.swift`, `SavedText.swift`, `SavedPlan+RouteDraft.swift`,
  `SavedItemsPreviews.swift`, `Components/SavedPlanRow.swift`, `Components/SavedPlanRenameSheet.swift`,
  `Components/PreviewSavedPlanList.swift`
- Eklendi: `Packages/Features/Sources/RoutePlanningFeature/PlanSaveModel.swift`, `Components/PlanSaveSheet.swift`,
  `Components/PreviewSavedPlans.swift`; `Packages/Features/Tests/FeaturesTests/SavedPlansModelTests.swift`;
  `OnsarjUITests/SavedPlansPresentationTests.swift`
- Silindi: `Packages/Features/Sources/SavedPlacesFeature/SavedPlacesFeature.swift` (yer tutucu)
- Değişti: `Fixtures/FixtureRoutePlanServer.swift` (`savedPlanSource(of:)`), `RoutePlanningFeature/DestinationsView.swift`,
  `DestinationsSources.swift` (`savedPlans`), `PlanResultPage.swift`, `Components/PlanSummaryCard.swift`, `PlanFormat.swift`,
  `DestinationsPreviews.swift`, `PlanResultPreviews.swift`, `DesignSystem/AppIcon.swift`,
  `DesignSystem/Components/ActionTileButton.swift`, `HomeMapFeature/Components/MapSearchBar.swift` (yalnızca simge adı),
  `Localizable.xcstrings` (26 yeni anahtar, `home.action.savedPlans` metni), `App/Composition/BackendDependencies.swift`
  (`planning` → `PlanningServices`), `App/Composition/AppDependencies.swift`, `App/RootView.swift`,
  `App/Navigation/AppRouter.swift` (`isSavedItemsPresented`, `savedPlanSelected`), `App/Navigation/RouteSheet.swift`,
  `Docs/Backend/routes.md` ("Kayıtlı planlar (API-7b)"), `Docs/Backend/README.md`, `Docs/Backend/backend-eksikler.md`
  (B-22), `OnsarjDomain/Models/RoutePlanRequest.swift` (`savedPlanID`), `RemoteRoutePlanner.swift` (`creation(for:)`),
  `PlanResultModel.swift` (`Input.savedPlanID`), `DestinationsSources.swift` (`SavedPlanLaunch`)
- Proje dosyası: `SavedPlacesFeature` ürünü uygulama hedefine proje sahibi tarafından Xcode'dan bağlandı.

### Kararlar
- Ekran `SavedPlacesFeature`'da: "Kaydedilenler" yerleri, planları ve son planları birlikte taşıyacak (proje sahibi).
- Ana sayfadan yeni geçiş (Kaydedilenler modalı) ve Domain eklemesi yönetici onayıyla.
- Elle sıralama ("Sırala: Özel") yok: sözleşmede sıra alanı yok; liste en yeniden eskiye.
- Kayıtlı plana dokununca plan hemen yeniden hesaplanır (proje sahibi, 2026-12-19).
- "Son planlar" backend'den gelecek (proje sahibi): önerilen uç `Docs/Backend/backend-eksikler.md` B-22.
- Başlangıç kayıtta adsızsa ("Benim konumum"dan kaydedildi) listede ve açılışta "Benim konumum" (yönetici kararı:
  ad önerisiyle tutarlı); plan o anki konumdan hesaplanır.
- Domain: `RoutePlanRequest.savedPlanID` eklendi (7b Domain onayı kapsamında).

### Doğrulama
- `verify.sh quick` ✓ — swiftlint ve swift-format temiz, uygulama derlemesi (Debug, iPhone 17) geçti.
  Domain 68 test / 15 grup, Features 55 test / 9 grup, Services 179 test / 26 grup geçti; Core değişmediği için atlandı.
  Süre: `lint 0:03 · build 0:12 · tests(Domain) 0:03 · tests(Features) 0:26 · tests(Services) 0:09 · toplam 0:53`
- `verify.sh ui SavedPlansPresentationTests` ✓ (iOS 27): kaydet, adı değiştir, aç → hemen yeniden hesaplama, sil.
  Süre: `build 0:06 · ui 1:04 · toplam 1:11`
- `verify.sh ui RoutePlanPresentationTests` ✓ (iOS 27): 4 test, 0 hata. Süre: `build 0:04 · ui 2:38 · toplam 2:42`
- iOS 18 denetimi bu adımda yapılmadı.

### Bilinen eksikler
- Yerler ve Son planlar sekmeleri yok (sırada).
- Kaydedilmiş planı plan sonucundan kayıttan çıkarma yok; silme "Kaydedilenler"den.
- Arama ekranında yer geçmişi K-29 açığı (Mapbox yazılı izni) nedeniyle yok; yalnızca istasyonlar.

### Sıradaki adım
API-7c: `/me/saved-places` veri katmanı, "Kaydedilenler"de Yerler sekmesi (Ev, İş, diğer), yer detayında Kaydet.

---

## Adım 78 — API-7a: favori düğmesi ve oylar sayfası (ekranlar)

**Tarih:** 2026-12-19

### Ne yapıldı
- İstasyon detayının başlığına favori düğmesi (boş/dolu kalp): iyimser güncellenir, istek başarısızsa eski haline döner ve kırmızı StatusToast "Favori güncellenemedi" çıkar; dokunsal geri bildirim, VoiceOver etiketi duruma göre. Misafire de açık.
- Oylar sayfası (`StationRatingsPage`): büyük ortalama ve oy sayısı, 5'ten 1'e dağılım çubukları, "Oyunuz" (beş yıldız) ve "Oyumu sil". Oy kaydedilince/silinince yeşil, başarısızsa kırmızı bildirim; oysuzda "Henüz oy yok", yüklenemezse `RetryMessage`. Değişen özet ve oy detaydaki derecelendirmeye yansır.
- Sayfa "Oyları göster" ile **detayın içinde** açılır (kendi geri/kapat düğmeleri, kayarak geçiş; hareket azaltmada solma). Detay üç yerde açıldığı (pin sayfası, liste yığını, plan yığını) için ev sahibinin yığınına itilmez; `AppRouter` ve `Route` değişmedi.
- "Oyları göster" olanaklar bölümünde kalır; olanak yoksa derecelendirme başlığının yanında çıkar (oylara giden tek yol kalmasın diye).
- Oy vermeden önce hesap istenir (K-30): `AuthGate.authorize(_:)` (yeni `Purpose.rating`); `authorizePlan()` aynı yolu kullanır. Vazgeçilirse oy gönderilmez.
- Detay ve liste artık tek kaynak paketi alır (`StationDetailSources`: istasyonlar, favoriler, oylar, oy izni); `onShowReviews` kapanışları kalktı. `App/Composition`: favori ve oy istemcileri bağlandı (fixture kipinde favoriler yerel logoları kabul eden istemciyle).

### Dosyalar
- Eklenen: `Packages/Features/Sources/StationDetailFeature/StationDetailSources.swift`, `StationRatingsModel.swift`, `StationRatingsPage.swift`, `StationRatingsPreviews.swift`, `Components/FavoriteButton.swift`, `Components/RatingSection.swift` (AmenitiesSection'dan ayrıldı, `ShowReviewsLink` ile), `Components/RatingOverview.swift`, `Components/MyRatingPicker.swift`, `Components/PreviewStationRatings.swift`; `Packages/Features/Tests/FeaturesTests/StationRatingsModelTests.swift` (5 test), `StationUserDataFakes.swift`; `OnsarjUITests/StationRatingsPresentationTests.swift`
- Değişen: `StationDetailFeature/StationDetailView.swift`, `StationDetailModel.swift`, `StationListView.swift`, `StationDetailPreviews.swift`, `StationListPreviews.swift`, `Components/AmenitiesSection.swift`; `Packages/Features/Sources/AuthFeature/AuthGate.swift`; `Packages/Core/Sources/DesignSystem/AppIcon.swift` (`favorite`, `favoriteSelected`: `heart`, `heart.fill`, iOS 13); `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings` (16 yeni anahtar, TR/EN); `Packages/Features/Tests/FeaturesTests/StationDetailModelTests.swift`; `App/Composition/AppDependencies.swift`, `App/Composition/BackendDependencies.swift`, `App/RootView.swift`, `App/Navigation/RouteSheet.swift`
- Silinen: yok

### Kararlar
- Ekran yerleşimi proje sahibinin onayladığı öneriye göre (`plans/api-7a-ekran-onerisi.md`, 2026-12-17).
- Oy yazma iyimser değil (sunucu yanıtıyla güncellenir); favori iyimser.
- Favori listesi ekranı yok (ayrı karar).

### Doğrulama
- `verify.sh ui StationRatingsPresentationTests` ✓ — `build 0:03 · ui 0:43 · toplam 0:47` (iOS 27). İlk deneme başka bir ajanın aynı simülatörde eşzamanlı koşan UI testi yüzünden öldü; tek başına tekrarında geçti.
- `verify.sh tests Features` ✓ — `tests(Features) 0:17` (33 grup, 207 test); `verify.sh tests Services` ✓ — `tests(Services) 0:06` (25 grup, 173 test).
- Derleme ✓. `verify.sh quick`'in lint adımı bu görevin dışındaki iki satırda düşüyor (Adım 77'nin `HomeBottomSheet.swift:8` ve `MapSearchBar.swift:10` belge satırları 120 karakteri aşıyor); bu görevin dosyaları swiftlint ve swift-format'tan ayrı ayrı temiz geçti.

### Bilinen eksikler
- `OnsarjUITests` swiftlint kapsamında değil; yeni UI test dosyası diğerleri gibi `XCUIApplication!` kullanıyor ve test fonksiyonu 30 satırı aşıyor (açık yol verilince swiftlint uyarıyor).
- Misafirin kayıt modalı UI testiyle sınanmadı (fixture misafirin `403`'ünü taklit etmez; uygulama modalı oy göndermeden açar).
- Ana sayfadaki "Kayıtlı planlar" simgesi de `heart`; favori kalbiyle aynı simge. Tasarımda ayrılması gerekebilir.
- iOS 18 ekran görüntüsü denetimi yapılmadı.

### Sıradaki adım
- 7b: kayıtlı planlar (veri katmanı, sonra liste ve "Kaydet").

## Adım 77 — Ana sayfa: Kayıtlı planlar ve Seçenekler düğmelerinin taşınması

**Tarih:** 2026-12-20

### Ne yapıldı
- Arama alanının yanındaki yapay zekâ asistanı dairesi kaldırıldı; yerine kalp simgeli "Kayıtlı planlar" dairesi geldi (boyut ve yazı boyutuyla büyüme davranışı aynı). Kayıtlı planlar ekranı henüz yok; istek App'te boş, misafirde küçük modal açılır.
- Araç kartındaki dişli simgesi kaydırıcı (`AppIcon.options`) oldu ve artık plan seçeneklerini açar; VoiceOver etiketi "Seçenekler".
- Alt sayfanın altındaki "Seçenekler" ve "Kayıtlı planlar" düğmeleri (`HomeBottomActions`) kaldırıldı. Orta kademe içeriğe göre hesaplandığı için sayfa kendiliğinden kısaldı; şimşek ve konumuma dön düğmeleri sayfayla aşağı indi.
- `HomeMapView`'dan `onAssistant` ve `onVehicleSettings` kapanışları kaldırıldı. Ana sayfadan açılan araç ayarları modalı (`AppRouter.vehicleSettings`, `VehicleSettingsPresentation`, `RootView.vehicleSettingsSheet`) kaldırıldı; araç ayarlarına Menü → Ayarlar → Araç yolundan ulaşılır.
- Kullanılmayan metinler (`home.accessibility.assistant`, `vehicleCard.settings`) silindi; `home.action.options` ve `home.action.savedPlans` açıklamaları yeni yerlerine göre güncellendi.

### Dosyalar
- Silinen: `Packages/Features/Sources/HomeMapFeature/Components/HomeBottomActions.swift`
- Değişen: `Packages/Features/Sources/HomeMapFeature/HomeMapView.swift`, `Components/HomeBottomSheet.swift`, `Components/HomeSheetActions.swift`, `Components/MapSearchBar.swift`, `Components/VehicleCard.swift`; `Packages/Core/Sources/DesignSystem/Components/ActionTileButton.swift` (yalnızca belge); `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`; `App/RootView.swift`, `App/Navigation/AppRouter.swift`
- Eklenen: yok

### Kararlar
- Proje sahibinin isteği (2026-12-19): asistan şimdilik yok, ileriki fazda gelirse yeniden yerleştirilir. `AppIcon.assistant` ve simge varlığı tasarım sisteminde kaldı.
- Kart simgesi dişli yerine kaydırıcı (yönetici onayı): dişli araç ayarlarını çağrıştırıyordu.

### Doğrulama
- `verify.sh quick` ✓ — `lint 0:03 · build 0:04 · tests(Core) 0:12 · tests(Features) 0:32 · toplam 0:51` (Features 207 test, Core 75 test).
- `verify.sh ui PlanOptionsPresentationTests` ✓ — `build 0:04 · ui 1:19 · toplam 1:23` (Seçenekler artık araç kartındaki simgeden açılıyor). İlk koşu, başka bir görevin aynı simülatörde eşzamanlı UI testi yüzünden yarıda kesildi; tekrar koşu temiz geçti.
- Ekran görüntüsü: iPhone 17 (iOS 27, araçlı) ve iPhone 16 (iOS 18.5, araçsız) — yerleşim doğru.

### Bilinen eksikler
- `GarageFeature.VehicleSettingsView` (kendi yığınını kuran araç ayarları modalı) artık uygulamada kullanılmıyor; yalnızca önizlemesi var. Kaldırılması GarageFeature'a dokunduğu için bu adımda yapılmadı, proje sahibinin kararına bırakıldı.
- Araç yokken kartta seçenekler simgesi olmadığı için plan seçeneklerine ana sayfadan ulaşılmaz (Ayarlar → Rotalama yolu açık).

### Sıradaki adım
- Kayıtlı planlar ekranı (7b veri katmanıyla birlikte).

## Adım 76 — API-7a: favori istasyonlar ve oylar (veri katmanı)

**Tarih:** 2026-12-17

### Ne yapıldı
- Domain'e (proje sahibinin onayıyla, 2026-12-17) yalnızca ekleme: `FavoriteStations` ve `StationRating` protokolleri, `RatingDistribution` modeli (özet + 1–5 dağılımı). Mevcut imzalar değişmedi.
- Gerçek istemciler: `RemoteFavoriteStations` (`GET /me/favorites`, `PUT`/`DELETE /me/favorites/{id}`) ve `RemoteStationRating` (`GET`/`PUT`/`DELETE /stations/{id}/rating`; 1–5 dışındaki puan gönderilmez). İstekler `StationUserRequests`, DTO'lar `StationRatingDTO`, eşleme `RatingDistributionMapper`.
- İstasyon uçlarının hata eşlemesi ve günlüğü `StationRequestSender`'a alındı; `RemoteStationRepository` ve yeni istemciler aynı yolu kullanır (`404` → `stationNotFound`).
- Fixture (yalnızca Debug): `FixtureStationBackend+User` ve bellekteki `FixtureStationUserState`. Kullanıcının oyu topluluk dağılımına eklenir, ortalama bir ondalıkla yeniden hesaplanır; istasyon detayındaki `is_favorite`, `my_rating` ve özet bu hale göre dolar.
- `Docs/Backend/stations.md` (yeni bölüm "Favoriler ve oylar") ve `Docs/Backend/README.md` güncellendi.

### Dosyalar
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Protocols/FavoriteStations.swift`, `Protocols/StationRating.swift`, `Models/RatingDistribution.swift`; `Packages/Domain/Tests/DomainTests/RatingDistributionTests.swift`; `Packages/Services/Sources/StationService/RemoteFavoriteStations.swift`, `RemoteStationRating.swift`, `StationUserRequests.swift`, `StationRequestSender.swift`, `DTO/StationRatingDTO.swift`, `DTO/RatingDistributionMapper.swift`, `Fixtures/FixtureStationBackend+User.swift`, `Fixtures/FixtureStationUserState.swift`; `Packages/Services/Tests/ServicesTests/StationUserDataTests.swift` (6 test)
- Değişen: `Packages/Services/Sources/StationService/RemoteStationRepository.swift` (gönderim ortak yere), `DTO/StationDetailMapper.swift` (`rating(from:)` modül içine açıldı), `DTO/StationDetailDTO.swift` (belge), `Fixtures/FixtureStationBackend.swift` (detay kullanıcı haliyle, yeni rotalar); `Docs/Backend/stations.md`, `Docs/Backend/README.md`
- Silinen: yok

### Kararlar
- Favori listesi `StationListItem` döner (güç ve ünite sayısı liste satırı için; uzaklık yok).
- İstemciler uygulamaya (`App/Composition`) ekranlarla birlikte bağlanacak; kullanılmayan bağlantı eklenmedi.

### Doğrulama
- `verify.sh quick` ✓ — `lint 0:02 · build 0:13 · tests(Services) 0:06 · toplam 0:21` (Services 25 grup, 173 test). Domain bir önceki turda koştu: 14 grup, 66 test ✓ (aynı içerik).
- Ara turlarda iki düzeltme: 121 karakterlik belge satırı; fixture'da favori yolundaki istasyon kimliği yanlış bölümden okunuyordu (`/me/favorites/{id}` → 3. bölüm).

### Bilinen eksikler
- Ekran yok: istasyon detayında favori düğmesi ve "Oyları göster" sayfası ayrı adım (yerleşim önerisi proje sahibinde).
- Fixture, misafirin oy yazmasını (`403 registration_required`) taklit etmez; oturum türünü bilmez.
- Favoriler ve oylar yalnızca bellekte; çevrimdışı önbellek K-06'ya bağlı.

### Sıradaki adım
- 7a ekranları (onaylanırsa) ya da 7b: kayıtlı planlar veri katmanı (`/me/saved-plans`).

## Adım 75 — API-6d-2: plan fixture'ı taşıma katmanında, uygulama gerçek istemciye bağlı

**Tarih:** 2026-12-16

### Ne yapıldı
- `FixtureRoutePlanServer` (yalnızca Debug): plan uç noktalarını `FixtureTransport` rotaları olarak taklit eder. `POST /plans` planı hesaplar, saklar ve `202 queued` döner; olay akışı `queued`, üç `stage` ve `completed`; `GET /plans/{id}`, `cancel` ve durak alternatifleri saklanan işten.
- `FixtureRoutePlanner` silindi. Fixture artık gerçek istemcinin (`RemoteRoutePlanner`) yolundan geçer: istek, SSE, hata eşlemesi ve `Plan` eşlemesi gerçek kod.
- İş kimlikleri `plan_1`, `plan_2`…; önerilen plan işin kimliğini, alternatifler `plan_N_2`, `plan_N_3`… taşır.
- Yeni senaryolar: `failed` (`routing`'den sonra `failed`, yeniden denenebilir) ve `rateLimited` (`429 rate_limited`, `Retry-After: 30`). `slow` artık olay akışını ve alternatifleri 4 sn geciktirir.
- `App/Composition`: `BackendDependencies.routePlanner(vehicles:estimator:)` her kipte `RemoteRoutePlanner` döner; fixture kipinde (`-onsarjBackend fixture`) istemci `FixtureRoutePlanServer`'a bağlanır. `UnavailableRoutePlanner` kalktı; Release planı gerçek backend'den ister.
- `routes.md` ve `Docs/Backend/README.md` yeni bağlantıya göre güncellendi.

### Dosyalar
- Eklenen: `Packages/Services/Sources/RoutePlanningService/Fixtures/FixtureRoutePlanServer.swift`, `Packages/Services/Tests/ServicesTests/RoutePlanHarness.swift`
- Değişen: `Fixtures/FixtureRoutePlanBackend.swift`, `FixtureRoutePlanBackend+Response.swift`, `FixtureRoutePlanBackend+Alternatives.swift` (belge), `FixtureRoutePlanScenario.swift`; `Tests/ServicesTests/RoutePlanFixtureTests.swift`, `RoutePlanConstraintsFixtureTests.swift`; `App/Composition/BackendDependencies.swift`, `App/Composition/AppDependencies.swift`; `Docs/Backend/routes.md`, `Docs/Backend/README.md`
- Silinen: `Packages/Services/Sources/RoutePlanningService/Fixtures/FixtureRoutePlanner.swift`

### Kararlar
- Release'de plan gerçek backend'e bağlanır (yöneticinin 6c/6d onayı, madde 2).
- Debug'ın fixture olmayan kipi de planı gerçek backend'den ister.

### Doğrulama
- `verify.sh quick` ✓ — `lint 0:03 · build 0:14 · tests(Services) 0:08 · toplam 0:26` (Services 24 süit, 167 test; diğer paketler değişmediği için atlandı).
- `verify.sh ui RoutePlanPresentationTests` ✓ — `build 0:06 · ui 2:50 · toplam 2:57` (iOS 27).
- `verify.sh ui StopEditPresentationTests` ✓ — `build 0:04 · ui 3:16 · toplam 3:20` (iOS 27).

### Bilinen eksikler
- Ekranda aşama animasyonu, yeni hata türlerinin ayrımı ve plan uyarıları yok (6f). `failed` ve `rateLimited` senaryolarının UI testi 6f-1'de.
- Gerçek ortamda uçtan uca plan denenemedi (K-30 + SMS, B-07). TestFlight'ta plan için kayıtlı test hesabı gerekir.

### Sıradaki adım
- API-6e: kalıcı kaçınılan istasyonlar `PUT /me/route-preferences` içindeki `avoided_station_ids`'e.

## Adım 74 — API-6d-1: gerçek plan istemcisi (RemoteRoutePlanner)

**Tarih:** 2026-12-16

### Ne yapıldı
- `RemoteRoutePlanner` (RoutePlanningService): `POST /plans?geometry=none` (yeni `Idempotency-Key`; yanıtı kaybolan istek aynı anahtarla bir kez tekrar) → `GET /plans/{id}/events` (aşamalar `onStage`'e, sırayla ve birer kez) → `GET /plans/{id}` (varsayılan `simplified` çizgi) → 6b eşlemesi.
- Akış uç olaysız biterse ya da koparsa durum 2 sn arayla `?geometry=none` ile yoklanır; toplam 90 sn aşılırsa hesap iptal edilir, `failed(retryable: true)`.
- Görev iptal edilince `POST /plans/{id}/cancel` gönderilir (sonucu beklenmez). `429 too_many_active_plans` sonrası `Retry-After` kadar (en çok 5 sn) bekleyip bir kez yeniden denenir.
- Hata eşlemesi: bağlantı → `offline`; 429 → `rateLimited`; 503 / `status: failed` → `failed(retryable:)`; 410 ve plan uçlarında 404 → `expired`; diğerleri `unavailable`.
- Durak alternatifleri `GET /plans/{plan.id}/charge-stops/{sıra}/alternatives?limit=8`; şarj durağı olmayan sırada istek gitmez.
- `Log` kategorisi `routePlanning` eklendi.

### Dosyalar
- Eklenen: `Packages/Services/Sources/RoutePlanningService/RemoteRoutePlanner.swift`, `RemoteRoutePlanner+Errors.swift`, `PlanRequests.swift`, `DTO/PlanEventDTO.swift`; `Packages/Services/Tests/ServicesTests/RemoteRoutePlannerTests.swift` (8 test)
- Değişen: `Packages/Core/Sources/OnsarjCore/Log.swift` (kategori), `Packages/Services/Sources/RoutePlanningService/DTO/PlanDTOs.swift` (durum sabitleri), `Packages/Services/Tests/ServicesTests/RoutePlanTests.swift` (`PlanJSON` testler arasında paylaşıldı), `Docs/Backend/routes.md` (istemci akışı ve hata tablosu)
- Silinen: yok

### Kararlar
- Final `GET` sunucunun varsayılan `simplified` çizgisini alır (plan önizlemesi). Navigasyon için tam çizgi gerekirse API-8'de `full` istenir.
- `403 registration_required` planlayıcıda `unavailable`; misafir modalı istemcinin genel sinyaliyle açılır (K-30).

### Doğrulama
- `verify.sh quick` ✓ — `lint 0:03 · build 0:11 · tests(Core) 0:03 · tests(Services) 0:06 · toplam 0:23` (Core 65 + 10 XCTest, Services 166 test).

### Bilinen eksikler
- İstemci uygulamaya henüz bağlı değil; Debug fixture'ı ve Release hâlâ eski yoldan (6d-2).
- Gerçek ortamda uçtan uca deneme yapılamadı (K-30 + SMS, B-07).

### Sıradaki adım
- API-6d-2: plan fixture'ı `FixtureTransport` rotalarına (202, SSE, GET, cancel, alternatifler), `FixtureRoutePlanner` silinir, `App/Composition` fixture ve gerçek kipte `RemoteRoutePlanner`.

## Adım 73 — API-6c: plan hataları ve aşama bildirimi (Domain)

**Tarih:** 2026-12-16

### Ne yapıldı
- `RoutePlanError`'a dört durum eklendi: `failed(retryable:)` (hesap bitmedi; `failure.retryable`, `503 planner_busy`), `rateLimited(retryAfter:)` (429), `expired` (410, plan yeniden istenir), `offline` (bağlantı yok / zaman aşımı). Mevcut `unreachable`, `noRoute`, `unavailable` korundu.
- Yeni `RoutePlanStage` (`queued`, `routing`, `optimizing`, `verifying`; sözleşmedeki SSE `stage` sırası).
- `RoutePlanning.plan(_:onStage:)`: aşamalar geri bildirim kapanışıyla bildirilir (proje sahibi/yönetici kararı: kapanış, akış değil). Uzantıdaki `plan(_:)` eski çağrıyı korur; ekran kodu değişmedi. İptal `Task.cancel` ile kalır.
- `FixtureRoutePlanner` aşamaları sırayla bildirir; `slow` senaryosunda 4 sn gecikme aşamalara eşit bölünür.
- Protokole uyan önizleme kaynağı, test sahteleri ve App'teki `UnavailableRoutePlanner` yeni imzaya geçti (yalnızca imza).

### Dosyalar
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/RoutePlanStage.swift`
- Değişen: `Packages/Domain/Sources/OnsarjDomain/Models/RoutePlanError.swift`, `Protocols/RoutePlanning.swift`; `Packages/Services/Sources/RoutePlanningService/Fixtures/FixtureRoutePlanner.swift`, `FixtureRoutePlanScenario.swift` (yorum); `Packages/Features/Sources/RoutePlanningFeature/Components/PreviewPlanSources.swift`; `App/Composition/AppDependencies.swift` (`UnavailableRoutePlanner` imzası); testler `Domain/Tests/DomainTests/RoutePlanTests.swift`, `Services/Tests/ServicesTests/RoutePlanFixtureTests.swift`, `Features/Tests/FeaturesTests/PlanResultModelTests.swift`, `StopEditTests.swift`
- Silinen: yok

### Kararlar
- Aşama bildirimi kapanışla (öneri A); 6d-2'de Release'de plan gerçek backend'e bağlanır (yönetici onayı, 2026-12-16). Plan: `/mnt/project-files/plans/api-6cd-plan.md`.
- Yeni hata türleri ekranda henüz ayrılmıyor; ekran `unreachable` dışındakileri "Tekrar dene" olarak gösterir (6f).

### Doğrulama
- `verify.sh quick` ✓ — `lint 0:03 · build 0:21 · tests(Domain) 0:03 · tests(Features) 0:27 · tests(Services) 0:11 · toplam 1:06` (Domain 65, Features 54, Services 158 test).

### Bilinen eksikler
- Yeni hata türlerini üreten gerçek istemci yok (6d). Ekranda aşama animasyonu ve hata ayrımı yok (6f).

### Sıradaki adım
- API-6d-1: `RemoteRoutePlanner` (POST + SSE + GET, yoklama, iptal, 429/410, `Idempotency-Key`, alternatifler) ve birim testleri.

## Adım 72 — API-6b: plan sözleşmesi DTO'ları, eşleme ve fixture (sözleşme 1.4.0)

**Tarih:** 2026-12-16

### Ne yapıldı
- Plan isteği ve yanıtı sözleşmeye (`onsarj-api.json` 1.4.0) taşındı: `POST /plans` gövdesi (`PlanCreateDTO`, `WaypointDTO`, UTC `departure_time`, `start_soc_fraction`), kısıtlar (`PlanConstraintsDTO`: saniye ve 0…1 kesir), yanıt (`PlanDTO`, `PlanResultDTO`, `RoutePointDTO`, `PlanLegDTO`, `ChargeStopDTO`, `PlanWarningDTO`), durak alternatifleri (`ChargeStopAlternativesDTO`, `ChargeStopAlternativeDTO`). Eski `/routes/plan` DTO'ları silindi.
- Eşleme yeniden yazıldı: `RoutePlanMapper` (yalnızca `succeeded` iş; `feasibility` dışı → `noRoute` / `unreachable` / `unavailable`; alternatifler kendi `plan_id`'siyle, en çok 2) ve yeni `RoutePlanStopMapper` (duraklar `waypoints` ile birebir, yüzdeler bacaklardan ya da şarj durağından, istasyon özeti yoksa durağın alanlarından).
- İstasyon özeti tek yerde: `StationSummaryDTO` / `StationSummaryMapper` `StationDTO` hedefine taşındı; harita listesi (`StationMapDTO`, `StationMapMapper`) ve plan aynı eşlemeyi kullanır. Eski `StationDTO` / `StationMapper` silindi.
- Domain: `RoutePlanWarning` (12 kod) ve `RoutePlan.warnings` (varsayılan boş; 6c onaylı Domain değişikliği).
- `UserRoutePreferencesDTO`'ya `avoided_station_ids` eklendi; yalnızca plan isteğinde gönderilir.
- Plan fixture'ı sözleşme biçiminde yanıt üretir (`plan_1`, `plan_2`…; ulaşılamayan istekte `no_feasible_plan_found`); kısıt ve alternatif hesapları yeni birimlere çevrildi. Fixture hâlâ bitmiş planı doğrudan döner (SSE ve yoklama 6d).

### Dosyalar
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/RoutePlanWarning.swift`; `Packages/Services/Sources/StationDTO/StationSummaryDTO.swift`, `StationSummaryMapper.swift`; `Packages/Services/Sources/StationService/DTO/StationMapDTO.swift`, `StationMapMapper.swift`; `Packages/Services/Sources/RoutePlanningService/DTO/PlanCreateDTO.swift`, `PlanConstraintsDTO.swift`, `PlanDTOs.swift`, `ChargeStopAlternativeDTOs.swift`, `RoutePlanStopMapper.swift`
- Değişen: `Domain/.../RoutePlan.swift`; `RoutePlanningService/DTO/RoutePlanMapper.swift`, `UserRoutePreferencesDTO.swift`, `RoutePreferencesDTO.swift` (yorum); `RoutePlanningService/Fixtures/FixtureRoutePlanner.swift`, `FixtureRoutePlanBackend.swift`, `+Response.swift`, `+Alternatives.swift`, `+Constraints.swift`, `+Routes.swift`; `StationService/RemoteStationRepository.swift`, `DTO/StationDetailDTO.swift`, `DTO/StationDetailMapper.swift`, `Fixtures/DenseStationGenerator.swift`, `Fixtures/FixtureStationBackend+Queries.swift` (`import StationDTO`); testler `RoutePlanTests.swift` (sözleşme JSON'uyla yeniden yazıldı), `RoutePlanFixtureTests.swift` (profil testi aracın etkin profilini değiştirir), `RoutePlanConstraintsFixtureTests.swift`, `StationRepositoryTests.swift`; `Docs/Backend/routes.md` (plan ve alternatif bölümleri sözleşmeye göre yeniden yazıldı), `Docs/Backend/README.md`
- Silinen: `StationDTO/StationDTO.swift`, `StationDTO/StationMapper.swift`, `StationService/DTO/StationSummaryDTO.swift`, `StationService/DTO/StationSummaryMapper.swift`, `RoutePlanningService/DTO/RoutePlanRequestDTO.swift`, `RoutePlanConstraintsDTO.swift`, `RoutePlanDTOs.swift`, `StopAlternativesDTOs.swift`

### Kararlar
- Plan isteği profil kimliği taşımaz; backend aracın etkin profilini kullanır (`PlanCreate`). `RoutePlanRequest.drivingProfileID` Domain'de kalır, istekte kullanılmaz.
- Durak kimliği `"{plan_id}_{sıra}"`.
- Açık: plan sonrası "Sürüş" rotayı nerede açacak (uygulama içi navigasyon / harici harita) karar kartında bekliyor; CLAUDE.md sabit kararı "harici uygulamaya yönlendirme yok" ile çelişiyor.

### Doğrulama
- `verify.sh quick` ✓ — `lint 0:03 · build 0:12 · tests(Services) 0:07 · toplam 0:22` (Services 157 test; Domain 64 test önceki koşuda geçti).
- `verify.sh ui RoutePlanPresentationTests` ✓ — `build 0:23 · ui 3:11 · toplam 3:41` (iOS 27).
- `verify.sh ui StopEditPresentationTests` ✓ — `build 0:05 · ui 3:15 · toplam 3:21` (iOS 27).

### Bilinen eksikler
- Fixture iş akışını (202, SSE, `GET /plans/{id}`) taklit etmez; uyarı üretmez; `request`, `soc_profile` gibi kullanılmayan alanları doldurmaz.
- `status: failed`, 429 ve süresi dolan plan bugün `unavailable`; ayrı hatalar 6d.
- Uyarılar modelde var, ekranda gösterilmiyor (6f).

### Sıradaki adım
- API-6c/6d: `RoutePlanError` yeni durumları, aşama ilerleme protokolü, `RemoteRoutePlanner` (POST + SSE + GET, iptal, `Idempotency-Key`, 429).

## Adım 71 — API-6a: SSE okuyucu (Networking)

Tarih: 2026-12-16 · **Durum: tamamlandı.**

**Ne yapıldı**
- `ServerSentEventParser`: `text/event-stream` gövdesini parça parça okur (WHATWG). `\n`, `\r\n`, `\r` satır sonları,
  parça sınırı satır ya da `\r\n` ortasında; `: ping` yorumları, `retry` ve tanınmayan alanlar yok sayılır; `id`
  sonraki olaylara taşınır; `data`'sız olay ve boş satırsız biten yarım olay gönderilmez; UTF-8 olmayan satır atlanır.
- `APIClient.events(_:resumingAfter:policy:)` (`APIClient+EventStream.swift`): başlıklar, kimlik ve `401 invalid_token`
  yenilemesi `send` ile aynı; `Accept: text/event-stream`, varsa `Last-Event-ID`. Uç olay (`EventStreamPolicy.isTerminal`)
  gelince akış biter, sonrası yok sayılır (B-04 savunması). Uç olaysız kapanan ya da kopan bağlantı son `id` ile yeniden
  açılır; yeni olay getirmeyen ardışık bağlantı sınırı aşılırsa ağ hatası fırlatılır ya da akış uç olaysız biter
  (çağıran `GET /plans/{id}` ile sorar). `2xx` dışı yanıt `APIError` (yeniden denenmez); `403 registration_required`
  bildirimi korunur.
- `HTTPTransport.stream`: yeni gereksinim; varsayılanı `send` ile tüm gövdeyi tek parça verir. `URLSessionTransport`
  `URLSession.bytes` ile satır satır verir.
- `APIClient`: `401` yenilemesi (`refreshedToken(replacing:after:)`) ve `2xx` dışı yanıt hatası (`failure(from:…)`)
  ortak yardımcılara alındı; `send` ve `events` ikisini de kullanır.
- `FixtureTransport.Response.eventStream(_:)`; `Content-Type` verilirse korunur (varsayılan `application/json`).

**Dosyalar**
- Eklendi: `Packages/Core/Sources/Networking/ServerSentEvent.swift`, `ServerSentEventParser.swift`,
  `EventStreamPolicy.swift`, `APIClient+EventStream.swift`; `Packages/Core/Tests/CoreTests/ServerSentEventParserTests.swift`,
  `APIClientEventStreamTests.swift`.
- Değişti: `Packages/Core/Sources/Networking/APIClient.swift`, `HTTPTransport.swift`, `Fixtures/FixtureTransport.swift`.

**Kararlar**
- API-6 planı (6a–6g) proje sahibince onaylandı. Yeni bağımlılık yok, Domain değişmedi.
- Sözleşme 1.4.0 (B-01, B-03, B-04, B-08, B-14 ve `429` kod ayrımı) 6b ve 6d'de kullanılacak.

**Doğrulama**
- İlk `verify.sh quick`: lint ✗ (`optional_data_string_conversion`, ayrıştırıcı); düzeltildi.
- `verify.sh tests Core` ✓ — `tests(Core) 0:05 · toplam 0:05`.
- `verify.sh quick` ✓ — `lint 0:03 · build 0:11 · tests(Core) 0:04 · tests(Domain) 0:01 · tests(Features) 0:48 ·
  tests(MapboxKit) 0:55 · tests(Services) 0:10 · toplam 2:15`. Core 75, Domain 64, Features 5, MapboxKit 20, Services 154
  test geçti.
- UI testi ve iOS 18 denetimi yok: ekran değişmedi.

**Bilinen eksikler**
- Gerçek ortamda SSE (2 dakikalık kapanma, kopma sonrası devam) sınanmadı; 6d'de.
- Akış henüz hiçbir serviste kullanılmıyor.

**Sıradaki adım:** API-6b — sözleşme DTO'ları ve eşleme, fixture'ın sözleşme biçimine geçmesi, `routes.md`.

---

## Adım 70 — Sözleşme 1.4.0: backend düzeltmelerinin doğrulanması ve küme açılma yakınlaşması

Tarih: 2026-12-16 · **Durum: tamamlandı.**

**Ne yapıldı**
- Backend'in 2026-12-14 eksik listesine (B-01–B-19) verdiği yanıtlar canlı test ortamında misafir oturumuyla sınandı (açılan planlar iptal edildi, kayıt yazılmadı, SMS gönderilmedi). B-02, B-03, B-04, B-06, B-08, B-09, B-11, B-14, B-15, B-16 ve B-17 kapandı. B-18 kısmen kapandı.
- Proje sahibi sözleşmeyi güncelledi (`onsarj-api.json`, `info.version` 1.0.0 → 1.4.0). Eski sözleşmeyle farkı çıkarıldı. Bağlı uçlarda kırıcı bir değişiklik yok, mevcut DTO'lar yeni yanıtları çözüyor.
- Backend kümesine dokununca harita artık sabit iki düzey yakınlaşmıyor. Kümenin üzerine, backend'in verdiği `expansion_zoom` düzeyine gidiyor (`StationLayer`, `serverClusterZoomStep` kaldırıldı).
- `StationCluster` (Domain) `expansionZoom` aldı. DTO'ya `expansion_zoom` eklendi. Eşleyici bu alanı zorunlu tutuyor ve 1–20 aralığını denetliyor. Fixture backend gibi değer üretiyor: kutunun ~390 pt'ye sığdığı düzey, en az istek + 1, en çok 20.
- Yeni sürekli eksik listesi `Docs/Backend/backend-eksikler.md` açıldı. Bulunan yeni eksikler bu belgeye eklenecek. B-20 (özette `amenities` boş) ve B-21 (detayda olanaklar her istasyonda aynı) bu turda bulundu.

**Dosyalar**
- Eklenen: `Docs/Backend/backend-eksikler.md`.
- Değişen: `Packages/Domain/Sources/OnsarjDomain/Models/StationCluster.swift`; `Packages/Services/Sources/StationService/DTO/StationSummaryDTO.swift`, `StationSummaryMapper.swift`, `Fixtures/FixtureStationBackend+Queries.swift`; `Packages/MapboxKit/Sources/MapEngine/Stations/StationLayer.swift`; testler `ServicesTests/StationRepositoryTests.swift`, `FixtureStationBackendTests.swift`, `FeaturesTests/StationFeedTests.swift`; `Docs/Backend/README.md`, `stations.md`, `api-inceleme.md` (9.4 çözüldü).
- Sözleşme (`Docs/Backend/onsarj-api.json`) proje sahibi tarafından güncellendi.

**Kararlar**
- Proje sahibinin onayıyla `OnsarjDomain` modeli değişti (`StationCluster.expansionZoom`).
- `bbox` okunmuyor. Sözleşme kutuya sığdırmayı öneriyor, ama alttaki sayfa haritanın bir kısmını kapatıyor. Bu yüzden iOS kümenin ortasına `expansion_zoom` ile yakınlaşıyor; sözleşme bu yolu da veriyor.
- `GET /places/suggest`'e `limit` eklenmedi. Ekran, varsayılan 8 önerinin tamamını gösteriyor; daha az öneri isteyen bir ürün kararı yok.
- B-06: Backend misafire 3 plan hakkı tanıyor (`guest_plan_limit`). iOS'ta K-30 geçerli, kodda değişiklik yok.
- API-6'yı etkileyenler (bu adımda koda alınmadı, API-6 işinde ele alınacak):
  - Alternatif planın kendi `plan_id`'si var. "Sürüş" ve "Durağı düzenle" bu kimlikle çalışır; `pinned_station_ids` ile yeniden plan istemeye gerek kalmadı.
  - Yeni alanlar: `Plan.failure` ve SSE `failure_reason`; `RoutePoint.name` artık `null` olabilir.
  - Çizgi varsayılan olarak sadeleştirilmiş geliyor; seçenekler `?geometry=` ve `polyline6`.
  - `429` iki ayrı kodla geliyor: `too_many_active_plans` ve `rate_limited`.

**Doğrulama**
- `verify.sh quick`: swift-format ✓, build ✓. Swiftlint ✗: kalan tek hata (`optional_data_string_conversion`) bu adımın dosyası değil; API-6 çalışmasının commit edilmemiş `Networking/ServerSentEventParser.swift` dosyasında. Bu adımın iki satır uzunluğu hatası düzeltildi. lint 0:02 · build 0:06 · toplam 0:08.
- Lint hatası quick'in test adımını atladığı için testler ayrı koşuldu:
  - `verify.sh tests Services`: 154 test ✓ (0:10).
  - `verify.sh tests Domain`: 64 test ✓ (0:03).
  - `verify.sh tests Features FeaturesTests/StationFeedTests`: 5 test ✓ (1:00).
- UI testi koşulmadı. Yeni ekran yok. Küme dokunma UI testi (`testClustersExpandOnTap`) iOS 26 ve üstünde atlanıyor, ayrıca backend kümesini değil istemci kümesini sınıyor.

**Bilinen eksikler**
- Backend kümesine dokunma gerçek ortamda simülatörde elle denenmedi.
- B-01 (`failure`), B-05 (`429` kodları) ve B-07 (SMS) test ortamında sınanmadı (`backend-eksikler.md`, "Doğrulanmayı bekleyenler").
- Sözleşmede eklenen ürün alanları bağlanmadı: çalışma saatleri, fiyat, son şarj, istasyon araması, e-posta, `support_code`, marka logosu, nominal kapasite, konnektör düzenleme.

**Sıradaki adım**
- API-6 (plan) yukarıdaki sözleşme değişiklikleriyle bağlanır.
- `support_code` Ayarlar'daki destek kimliğine bağlanır (Adım 69'daki eksik).

---

## Adım 69 — Hap bildirimi: tüm hata ve başarı mesajları (StatusToast)

Tarih: 2026-12-15 · **Durum: tamamlandı.**

**Ne yapıldı**
- `DesignSystem`'e `StatusToast` eklendi (`StatusToast.swift`: değer ve yer; `StatusToastView.swift`: hap; `StatusToastModifier.swift`: `.statusToast(...)` ve önizleme matrisi). Hata kırmızı zemin + `exclamationmark.triangle.fill`, başarı yeşil zemin + `checkmark.circle.fill`; üstten kayarak gelir ("Hareketi Azalt"ta solar), 3 sn (eylemliyse 6 sn) sonra kapanır, VoiceOver'a duyurulur, VoiceOver açıkken kapatma düğmesi çıkar. Yer üst çubuğa göre seçilir (`StatusToastPlacement`: `screenHeader`, `modalHeader`, `floatingButtons`, `top`); geri oku ve X dokunulabilir kalır.
- Yeni token'lar: `Theme.feedbackError` (red600/red700), `feedbackSuccess` (green700/green800), `onFeedback` (beyaz); `AppIcon.failure`, `AppIcon.success` (ikisi de iOS 13).
- `NoticeBanner` silindi; yerine geçti: oturum bitti (ana harita), garaj bildirimleri, "Değişiklik kaydedilemedi" (rota tercihleri), plan değişikliği ("Geri al" bildirimin içinde, üstte; başarılıysa yeşil, plan alınamadıysa kırmızı).
- Sistem uyarısı olan hatalar bildirime geçti: telefon girişindeki sunucu hataları, yanlış SMS kodu (alanın altındaki yazı kalktı, kırmızı çerçeve kaldı; yeni rakam yazılınca bildirim kalkar), ad kaydedilemedi, yer alınamadı (arama), hesap kaydet/çıkış/silme hataları, "Araç bilgisi yüklenemedi" ("Tekrar dene" bildirimin içinde).
- Başarı bildirimleri: "Araç eklendi" (ana sayfadan eklenince haritada, Ayarlar'dan eklenince Ayarlar listesinde), "Kopyalandı" / "Adres kopyalandı" (`CopyButton` artık yerinde yazı göstermez, sayfa yeşil bildirimi gösterir).

**Dosyalar**
- Eklenen: `Packages/Core/Sources/DesignSystem/Components/StatusToast.swift`, `StatusToastView.swift`, `StatusToastModifier.swift`; `Packages/Features/Sources/AuthFeature/SignInFailure.swift`; `Packages/Features/Sources/ProfileFeature/SettingsNotice.swift`; `Packages/Features/Sources/RoutePlanningFeature/Components/PreferencesSaveFailure.swift` (eski `PreferencesSaveFailureBanner.swift`'in yerine); `OnsarjUITests/StatusToastPresentationTests.swift`.
- Silinen: `DesignSystem/Components/NoticeBanner.swift`, `Packages/Core/Tests/CoreTests/CopyFeedbackTests.swift`, `RoutePlanningFeature/Components/PreferencesSaveFailureBanner.swift`.
- Değişen: `DesignSystem/AppIcon.swift`, `SemanticColors.swift`, `Components/CopyButton.swift`; `Localizable.xcstrings`; `App/RootView.swift`, `App/Navigation/AppRouter.swift`, `SettingsSheet.swift`, `SignInSheet.swift`; `AuthFeature` (`VerificationCodeModel/View`, `PhoneEntryModel/View`, `NameEntryModel/View`); `GarageFeature` (`GarageView`, `GarageHostedFlow`, `VehicleSettingsView`, `Components/GarageNotice`); `ProfileFeature` (`SettingsModel`, `SettingsView`, `SettingsListPage`, `AccountModel`, `AccountPage`, `AccountDeletionPage`); `SearchFeature` (`SearchModel`, `SearchView`); `StationDetailFeature` (`StationDetailView`, `Components/StationInfoCard`); `RoutePlanningFeature` (`PlanResultPage`, `PlanOptionsPage`, `ChargingNetworksView`, `NetworkPickerView`); testler: `OnsarjTests/AppRouterTests.swift`, `FeaturesTests/SettingsTests`, `AccountSettingsTests`, `SearchModelTests`, `NameEntryModelTests`, `VerificationCodeModelTests`.

**Kararlar**
- Proje sahibinin onayı (2026-12-15): tüm uyarı/başarı mesajları üstte hap bildirimi; onay soruları ve içerik durumları (`RetryMessage`) kapsam dışı; başarı mesajları şimdilik yalnızca "Araç eklendi" ve "Kopyalandı".
- Arayüz değişikliği: `GarageView` `onAdded` alır; `GarageHostedFlow` `onVehiclesChanged` yerine `onAdded` ve `onDeleted` alır; `SettingsView.destination`'ın üçüncü parametresi `(SettingsVehicleChange) -> Void` oldu. `AppRouter.sessionEndedNotice` yerine `homeToast` (`sessionDidEnd()`, `vehicleAdded()`).
- Yeni metinler: `account.failure.save/signOut/delete`, `search.resolveFailed`, `garage.vehicleAdded`; `signup.name.error.saveFailed` artık ne yapılacağını da söyler. Kullanılmayan `signup.error.title`, `account.failure.message`, `account.signOut.failed`, `account.delete.failed`, `search.resolveFailed.title/.message`, `common.ok` silindi.

**Doğrulama**
- `verify.sh quick`: ilk koşuda 6 satır uzunluğu (lint) hatası; yalnızca satır kaydırmayla düzeltildi. İkinci koşu: swiftlint ✓, swift-format ✓, build ✓, Core testleri 10 + 49 ✓, Features testleri 175 ✓ — lint 0:02 · build 0:06 · tests(Core) 0:07 · tests(Features) 0:25 · toplam 0:40.
- `verify.sh ui StatusToastPresentationTests StopEditPresentationTests` (iPhone 17, iOS 27): 5/5 geçti — build 0:07 · ui 3:48 · toplam 3:55. Ekran görüntüleri incelendi: yanlış kodda kırmızı hap geri okunun yanında; araç eklenince haritada menü düğmesinin solunda yeşil hap.

**Bilinen eksikler**
- iOS 18 ekran görüntüsü denetimi yapılmadı.
- Destek kimliği backend'de yok (`supportID` `nil`), bu yüzden Ayarlar'daki "Kopyalandı" UI testiyle sınanmadı.
- SE / Pro Max × xxxLarge matrisi yalnızca `StatusToastPreviews` önizlemesinde; Xcode kanvasında gözle bakılmalı.

**Sıradaki adım**
- Yeni başarı bildirimleri (ör. profil kaydedildi) ürün kararıyla eklenebilir; iOS 18'de bildirim görünümünün tek ekran görüntüsüyle denetlenmesi.

---

## Adım 68 — Misafir yalnızca haritayı görür; küçük modal ve sayfa geçişiyle giriş (K-30 ek notu)

Tarih: 2026-12-15 · **Durum: tamamlandı.**

**Ne yapıldı**
- Misafir ana haritada yalnızca kaydırma, yakınlaştırma ve "Konumuma dön" yapabilir. Menü, arama, kategori çipleri,
  Seçenekler, kayıtlı planlar, asistan, şimşek, araç kartı, araç ekle ve pin dokunuşu küçük modalı açar
  (`RootView.performHomeAction`, `mapSelectionChanged`). Modal `GuestPromptView`: içerik yüksekliğinde sistem `.sheet`;
  başlık, açıklama, "Giriş yap", "Kaydol", X.
- Seçim yapılınca modal kapanır, ardından telefon sayfası ana haritanın `NavigationStack`'ine sayfa geçişiyle itilir
  (`AppRouter.homePath`, `HomeDestination.signIn`, `presentPendingSignIn`). AuthFeature'a yığınsız giriş
  `SignInHostedFlow` eklendi (CLAUDE.md 5.3 notu): geri oku ve kenardan kaydırma haritaya döner; X ve misafir düğmesi
  yok. "Giriş yap" ve "Kaydol" aynı OTP akışıdır, yalnızca başlık farklı (`SignInIntent`: "Giriş yap" / "Hesap
  oluştur"). Telefon ve kod görünümleri `SignInSteps`'te ortak.
- Ad gerekirse `signInNeedsName` ad adımını açılıştaki gibi açar (geri dönülemez); bitince haritaya dönülür, erişim
  yenilenir.
- Ayarlar'daki misafir satırı ("Giriş yap / Kayıt ol") ve büyük kayıt modalı kaldırıldı; büyük modal yalnızca
  Hedefler'de ("Plan", adsız oturum ve `403`) kaldı. `403 registration_required` hiçbir sayfa açık değilken misafire
  küçük modalı açar (`AppRouter.registrationPrompt`).
- `AuthGate` ilk durumunu Keychain'deki oturumdan alır (`AccountAccess(restored:now:)`,
  `BackendDependencies.launchAccess`): kayıtlı kullanıcı açılışta bir an misafir sayılmaz.

**Ana sayfa arama satırının yerleşim döngüsü (bu görevde çıkan hata)**
- Belirti: yeni hesapla giriş yapıp ad adımından haritaya dönünce ana sayfa 637 pt genişlikte çiziliyordu, menü ekran
  dışındaydı. Aynı bozulma eski açılış akışından ("Misafir olarak devam et") haritaya geçişte de vardı; yani `homePath`
  ile değil, klavye açıkken akış değişip haritanın yeniden kurulmasıyla tetikleniyordu. Ad adımı olmayan girişte
  (`existingUser`, akış değişmez) sorun yoktu.
- Kök neden: `MapSearchBar` arama alanının yüksekliğini `@State`'e yazıp asistan dairesinin çapı yapıyordu. Çap alanın
  genişliğini, genişlik de (metin kırılınca) yüksekliği belirlediği için döngünün büyük bir çözümü var: geçişteki bir
  anlık dar yerleşimde yer tutucu satır satır kırıldı, daire 528 pt'ye çıktı, alan 60 pt'ye daraldı ve durum bu değerde
  takılı kaldı. Satır ekrandan taştı, tüm ana sayfa genişledi.
- Düzeltme: yeni `MapSearchBarLayout` (SwiftUI `Layout`) durum tutmadan her yerleşimde en küçük çaptan başlayıp
  "çap = alan yüksekliği" eşitliğinin en küçük çözümünü bulur (en çok 4 ölçüm). `MapSearchBar`'daki `fieldHeight`
  durumu ve ölçüm kaldırıldı; daire önerilen kareyi doldurur. Normal görünüm öncekiyle aynı.
- Kendi `Layout`umuzun gerekçesi (2.4): sistem `HStack`'i "daire çapı = komşunun yüksekliği" kısıtını ifade edemiyor;
  ölçüp duruma yazmak yukarıdaki takılmayı üretiyor.
- `homePath` sıfırlamasını `completeLaunchFlow`'a taşıma denemesi yapılmadı: hata `homePath` kullanılmayan açılış →
  harita geçişinde de çıktığı için etkisizdi.
- Testler: `GuestPromptPresentationTests.testExistingUserSignsInFromSearchAndGetsAccess` (arama → Giriş yap → numara →
  kod → harita → arama açılır), menü testinde "4-harita" görüntüsü; `SignInPresentationTests.
  testWelcomeContinueAsGuestAndRelaunch`'ta menünün dokunulabilir olduğu denetimi (düzeltmeden önce kırmızıydı).

**Dosyalar**
- Eklendi: AuthFeature `GuestPromptView.swift`, `SignInHostedFlow.swift`, `SignInIntent.swift`, `SignInSteps.swift`;
  HomeMapFeature `Components/MapSearchBarLayout.swift`; `OnsarjUITests/GuestPromptPresentationTests.swift`.
- Değişti: AuthFeature `AuthGate` (`.settings` amacı ve `showsReason` kalktı, `initialAccess`), `AccountAccess`,
  `LaunchDestination`, `SignInFlow`, `SignInFlowModel` (`HostNavigation`, `onNeedsName`), `PhoneEntryView` (başlık);
  ProfileFeature `SettingsView`, `SettingsListPage` (`onSignIn` kalktı); HomeMapFeature `Components/MapSearchBar`;
  App `RootView`, `Navigation/AppRouter` (`SignInHost`/`signInHost`/`registrationRequiredHost` yerine
  `RegistrationPrompt`/`registrationPrompt`, `homePath`, misafir modal durumu), `Navigation/SignInSheet`
  (`signInModal(dependencies:)`), `Navigation/SettingsSheet`, `Navigation/RouteSheet`, `Composition/AppDependencies`,
  `Composition/BackendDependencies`; `Localizable.xcstrings` (5 yeni metin TR/EN: `guestPrompt.title`, `.body`,
  `.signIn`, `.signUp`, `signin.phone.navTitle`; `settings.signIn` silindi).
- Testler: `AuthGateTests`, `SignInFlowModelTests` (yığınsız giriş), `OnsarjTests/AppRouterTests`,
  `SignInPresentationTests` (misafir Plan testi kaldırıldı: misafir artık Hedefler'e ulaşamıyor); misafir olarak açılan
  9 UI testi `-onsarjAuthScenario registered` ile açılıyor (Garage, HomeMapButtons, MapStyle, PlanOptions, Search,
  StationDetail, StationLayer, StationList, VehicleSettings).

**Kararlar**
- Proje sahibi onayladı: harita kaydırma/yakınlaştırma/"Konumuma dön" serbest; pinler görünür ama dokununca modal; iki
  buton aynı akış, yalnızca başlık farklı; girişten sonra dokunulan aksiyon kendiliğinden açılmaz; açılıştaki "Misafir
  olarak devam et" kalır. AppRouter değişikliği planda onaylandı.
- K-30 ile çelişki: harita dışında istasyon ve arama artık misafire kapalı. K-30 ek notunu proje sahibi yazacak
  (CLAUDE.md 9 ajanlara kapalı).
- Küçük modal sistem `.sheet` (iOS 26'da kenarlardan içeride yüzer, K-22 bulgusu); diğer modallarla aynı, kabul edildi.

**Doğrulama**
- Önceki koşu: `verify.sh quick` ✓ — `lint 0:03 · build 0:06 · tests(Core) 0:05 · tests(Features) 0:24 · toplam 0:38`.
  UI ✓: Search, Garage, HomeMapButtons, MapStyle (18:23, alışılmadık uzun), PlanOptions, StationDetail, StationLayer,
  StationList, VehicleSettings.
- Arama satırı düzeltmesinden sonra: `verify.sh quick` ✓ — `lint 0:02 · build 0:05 · tests(Features) 0:18 · toplam
  0:25` (Features: 26 test). `verify.sh ui GuestPromptPresentationTests` 3/3 ✓ — `build 0:04 · ui 1:04 · toplam 1:08`.
  `verify.sh ui SignInPresentationTests` ✓ — `build 0:04 · ui 0:40 · toplam 0:44`. `verify.sh ui
  HomeMapButtonsPresentationTests` ✓ — `build 0:04 · ui 0:21 · toplam 0:25`.
- iOS 18 denetimi yapılmadı (simülatör cihazı yok, kural gereği oluşturulmadı). SE/Pro Max × xxxLarge matrisi
  önizlemelerle gözle kontrol edilmedi.

**Bilinen eksikler**
- "Oturumun sona erdi" şeridi küçük modala bağlanmadı (şerit kalır; sonraki aksiyon modalı açar).
- K-30 ek notu proje sahibinde.
- Önizleme matrisi (SE/Pro Max × xxxLarge) gözle kontrol bekliyor; yer tutucu iki satıra kırıldığında daire yine alan
  yüksekliğine eşit (önceki davranışla aynı).
- MapStyle UI testinin 18 dk sürmesi ayrıca incelenmeli.

**Sıradaki adım:** Proje sahibinin cihazda misafir akışını denemesi ve K-30 ek notu; sonra API-6 (plan backend'e).

---

## Adım 67 — API-6 öncesi backend eksik listesi

Tarih: 2026-12-14 · **Durum: tamamlandı.** Bu görevde uygulama kodu yazılmadı; çıktı yalnızca belge.

**Ne yapıldı**
- Test ortamında (`testapi.onsarj.co`) yeni bir misafir oturumu ve katalog aracıyla plan uçları sınandı. Yaklaşık 110
  istek gönderildi: `POST /plans`, SSE (olay sırası, `: ping`, `Last-Event-ID`), `GET /plans/{id}`, iptal, doğrulama
  hataları, ulaşılamaz ve uç durumlu hedefler, `Idempotency-Key`, 3 eşzamanlı istek, durak alternatifleri. Açılan
  bütün planlar iptal edildi; hesap, araç ya da tercih kaydı yazılmadı, SMS gönderilmedi.
- `api-inceleme.md` 11.6'daki açık maddeler yeniden denendi: `retrieve` `500`, `suggest` `limit`, `app-config`
  anahtarları, boş veri alanları.
- Yeni P0 bulgular:
  - `expired` iş durumu sözleşmede yok; başarısız planda sebep dönmüyor.
  - Yol ağı olmayan hedef ~35 sn sonra `failed` oluyor.
  - Alternatif planın kimliği yok, bu yüzden "Sürüş" ve "Durağı düzenle" yalnızca önerilen planda çalışıyor.
  - SSE'de `cancelled` olayından sonra olay geliyor.
  - `POST /plans` için belgelenmemiş bir istek sınırı var (~1 dakikada 13. istek `429`).
  - Misafir plan yapabiliyor (`guest_planning: true`), bu K-30 açısından soru.
  - SMS çalışmadığı için plan, kayıtlı kullanıcıyla sınanamıyor.
- Ek bulgular:
  - Plan yanıtı 396 KB (çizgi 8.493 nokta).
  - Plan noktalarında ad `""` dönüyor.
  - Denizdeki hedefte yanlış uyarı dönüyor; başlangıç ile hedef aynıysa plan kabul ediliyor.
  - Konum verilmeyince yer önerilerinde ülke önceliği yok.
  - Ağ logolarının hiçbiri dolu değil (177/177).
- Bulgular, backend ekibine iletilecek tek belgede öncelik sırasıyla toplandı. Belgede yönetici özeti, her madde
  için beklenen davranış (örnek JSON), kanıt (`X-Request-ID`), doğrulananlar, doğrulanamayanlar ve ayrı bir
  "iOS tarafı notları" bölümü var.

**Dosyalar**
- Eklenen: `Docs/Backend/backend-eksikler-2026-12.md`
- Değişen: `Docs/Backend/README.md` (belge listesine bir satır)

**Kararlar ve açık noktalar**
- Backend'e sorular (belgede B-03, B-05, B-06):
  - Alternatif planlara kimlik verilecek mi?
  - `429` iki durum için ayrı kodla dönecek mi?
  - Misafire plan izni sürecek mi? (K-30; ürün kararı proje sahibinde, iOS kuralı değişmiyor)
- API-6'da iOS'un kendi işleri:
  - `avoided_station_ids` gönderimi;
  - `Waypoint.name`;
  - `Idempotency-Key`;
  - SSE'de yeniden bağlanma;
  - `Retry-After`.

  Bunlar belgenin 6. bölümünde, backend listesinden ayrı.

**Doğrulama**
- `verify.sh quick`: `lint 0:03 · build 0:12 · toplam 0:15` (değişen paket yok, birim testi koşulmadı).
- UI testi ve iOS 18 denetimi yapılmadı: görevde ekran değişmedi.

**Bilinen eksikler**
- Belgenin 5. bölümündeki konular sınanamadı ya da bilerek sınanmadı:
  - `410 plan_expired`;
  - "ulaşılamayan dönmez" kuralı;
  - akışın 2 dakikada kapanması;
  - 4. eşzamanlı hesap;
  - `503`;
  - `/journeys/*` uçları;
  - OTP.
- `422` alan adı tutarsızlığı bu turda yeniden denenmedi (tercih yazılmadı); kanıt önceki turdan.

**Sıradaki adım:** API-6 (plan bağlantısı). B-03 (alternatif plan kimliği) cevaplanana kadar "Sürüş" ve
"Durağı düzenle" yalnızca önerilen planda bağlanır.

---

## Adım 66 — Backend güncellemesinin doğrulanması (sözleşme v2)

Tarih: 2026-12-14 · **Durum: tamamlandı.** İş iki oturumda yapıldı; ilk oturum gerçek ortam turundan önce durduruldu.

**Ne yapıldı**
- **API-5'ten kalanlar (0. madde, bitti):**
  - `Packages/Services/Package.swift`'teki kullanılmayan `.package(path: "../MapboxKit")` satırı silindi.
    Services'ta MapboxKit kullanan hedef yok; derleme uyarısız.
  - Ağ günlüğü yolu **şablon** olarak yazıyor (`/places/retrieve/{id}`, `/stations/{id}`, `/me/vehicles/{id}`…).
    `APIRequest`'e `pathParameters` ve `pathTemplate` eklendi; Vehicle, Station ve Place istekleri şablona çevrildi;
    üç ayrı kodlama yardımcısı kalktı.
  - CLAUDE.md 6.1'e kural cümlesi eklendi.
  - `Package.swift` satır silme ve CLAUDE.md 6.1 değişikliğini proje sahibi onayladı (2026-12-14).
  - Testin ortaya çıkardığı eski hata düzeltildi: `APIClient` kodlanmış yolu `appending(path:)` ile ikinci kez
    kodluyordu (`%2F` → `%252F`). Adres artık `percentEncodedPath` ile kuruluyor.
- **Sözleşme (1. madde, bitti):**
  - Backend sözleşmesi `onsarj-api-v2.json` adıyla geldi. Tek esas belge `Docs/Backend/onsarj-api.json` kalır
    (K-10 ek notu): v2 içeriği oraya yazıldı, `onsarj-api-v2.json` kaldırıldı, belgelerdeki atıflar güncellendi.
  - Yerel betikle (Python standart kütüphanesi) yapı denetimi: v1'de bilinen 6 bozuk satır bulundu, v2'de sorun yok.
  - v1 → v2 farkı çıkarıldı: kalkan ya da türü değişen alan yok, **kırıcı değişiklik yok**.
- **Madde madde durum (2. madde, bitti):** test ortamında misafir oturumuyla ham doğrulama yapıldı:
  - istasyonlar, tercihler, yerler;
  - Antalya → Karaman → Gaziantep planı (SSE, `GET /plans/{id}`);
  - durak alternatifleri ve altı kısıt.

  Plan eklerinin hepsi çözülmüş.
- **Bağlı özellikler (3. madde, bitti):**
  - Birim testleri geçti.
  - İlgili 9 UI sınıfı (iOS 27, fixture) geçti.
  - Gerçek ortam turu geçti (`api-inceleme.md` 11.7): açılış, yakındakiler, istasyon detayı, arama ("İzmir"),
    plan seçenekleri, şarj ağları; 12 isteğin hepsi `200`. Geçici `RealEnvTourProbe.swift` silindi.
- **Belgeler (4. madde, bitti):**
  - `api-inceleme.md`: çözülen maddelere "Çözüldü (2026-12-14)" notları ve yeni bölüm 11 (11.1–11.7).
  - `plan-gereksinimleri.md`: "Durum (2026-12-14)" tablosu.

**Dosyalar**
- Değişen:
  - `Packages/Services/Package.swift`
  - `Packages/Core/Sources/Networking/APIRequest.swift`, `Packages/Core/Sources/Networking/APIClient.swift`
  - `Packages/Core/Tests/CoreTests/APIClientTests.swift` (iki test)
  - `Packages/Services/Sources/VehicleService/VehicleRequests.swift`
  - `Packages/Services/Sources/StationService/StationRequests.swift`
  - `Packages/Services/Sources/PlaceService/PlaceRequests.swift`
  - `CLAUDE.md` (6.1)
  - `Docs/Backend/api-inceleme.md`, `Docs/Backend/plan-gereksinimleri.md`
  - `Docs/Backend/onsarj-api.json` (v2 içeriği)
- Silinen:
  - `Docs/Backend/onsarj-api-v2.json` (içeriği `onsarj-api.json`'da)
  - `OnsarjUITests/RealEnvTourProbe.swift` (geçici tur testi; önceki commit'e girmişti)

**Kararlar ve açık noktalar**
- **Esas sözleşme dosyası:** tek kaynak `onsarj-api.json` (K-10 ek notu ve DTO başlıklarıyla uyumlu; CLAUDE.md'de
  değişiklik gerekmedi).
- **Backend'e iletilecekler** (`api-inceleme.md` 11.4, 11.6):
  - `info.version` artırılmamış.
  - `422` alan adları tutarsız.
  - UUID olmayan ağ kimliği hâlâ `400`.
  - Bilinmeyen yer kimliği hâlâ `500`.
  - Öneride ad tekrarı sürüyor.
  - `suggest` `limit` yok sayılıyor.
- **İstasyonların silinmesi:** `PUT /me/route-preferences` `avoided_station_ids` göndermezse kayıtlı istasyonları
  siliyor. iOS şu an göndermiyor; API-6'da istasyonlar backend'e taşınınca kalkar.

**Doğrulama**
- `verify.sh quick` (0. madde sonrası): `lint 0:02 · build 0:11 · tests(Core) 0:02 · tests(Services) 0:03 · toplam
  0:20`.
- `verify.sh ui RealEnvTourProbe` (iOS 27, gerçek backend): ilk koşu testin arama kapatma adımında durdu (metin
  varken "Kapat" yerine "Ara" görünür; uygulama hatası değil). Test düzeltildi, ikinci koşu geçti:
  `build 0:13 · ui 1:35 · toplam 1:49`.
- `verify.sh quick` (kapanış): `lint 0:03 · build 0:08 · toplam 0:11` (değişen paket yok, birim testi koşulmadı).
- iOS 18 denetimi yapılmadı: görev yeni ekran eklemedi.
- `verify.sh tests`:
  - Core 62 test, `0:03`;
  - Domain 64 test, `0:01`;
  - Services 153 test, `0:03`;
  - Features 194 test, `0:15`.

  Hepsi geçti.
- `verify.sh ui` (iOS 27) şu sınıflarla koştu: `SignInPresentationTests`, `AccountSettingsPresentationTests`,
  `GaragePresentationTests`, `VehicleSettingsPresentationTests`, `StationLayerPresentationTests`,
  `StationDetailPresentationTests`, `StationListPresentationTests`, `PlanOptionsPresentationTests`,
  `SearchPresentationTests`. 20/20 geçti (`build 0:08 · ui 9:55 · toplam 10:04`).
- Test ortamı istekleri ve `X-Request-ID`'ler: `api-inceleme.md` 11.6 ve `plan-gereksinimleri.md`.

**Bilinen eksikler**
- Backend'e iletilecekler (yukarıda) backend'de çözülmedi; iOS'ta telafi edilmedi.
- `api-inceleme.md` 11.5'teki hemen bağlanabilecek alanlar bu görevde bağlanmadı (ayrı görev; ikisi Domain
  değişikliği ister).

**Sıradaki adım:** API-6 (plan bağlantısı). Backend tarafı hazır: plan eklerinin hepsi sözleşmede ve test ortamında
doğrulandı.

---

## Adım 65 — API-5: rota tercihleri ve yer araması backend'e

Tarih: 2026-12-13

**Ne yapıldı**
- **Rota tercihleri** `GET`/`PUT /me/route-preferences`'a bağlandı (`RemoteRoutePreferencesStore`,
  `UserRoutePreferencesDTO`). `GET` açılışta (oturum hazır olunca) ve plan seçenekleri/şarj ağları her açıldığında
  gider. Her değişiklik ekranda hemen görünür. Kayıtlar 500 ms bekleyip birleşir; yeni değişiklik bekleyen ya da
  süren isteği iptal eder. `PUT` nesnenin tamamını gönderir, düzeltilmiş yanıt ekrana yansır. Kayıt başarısızsa ekran
  son saklanan hale döner ve "Değişiklik kaydedilemedi" şeridi çıkar. Okuma başarısızsa bellekteki son bilinen değer
  kullanılır; o da yoksa sayfa "Tercihler yüklenemedi" + "Tekrar dene" gösterir ve düzenleme kapalı kalır. Plan sonucu
  da aynı durumda "Tekrar dene" ile hata gösterir.
- **Tek seferlik geçiş:** cihazdaki eski kaydın backend alanları varsayılan değilse ve backend varsayılan döndürürse
  `PUT` ile taşınır; backend'de farklı bir kayıt varsa backend kazanır. İki durumda da cihazda yalnızca kalıcı kaçınılan
  istasyonlar kalır. Taşıma başarısızsa sonraki okumada yeniden denenir.
- **Yer araması** `GET /places/suggest` ve `GET /places/retrieve/{id}`'ye bağlandı (`RemotePlaceSearch`,
  `PlaceDTO`, `PlaceMapper`). Oturum belirteci istemcide UUID olarak üretilir: sayfa açılınca yenisi, başarılı
  çözmeden sonra yine yenisi. 2 karakterden kısa sorguda istek atılmaz ve sayfa başlangıç halinde kalır.
  429/503'te listede "Arama şu an kullanılamıyor" + "Tekrar dene" görünür ve `Retry-After` süresince istek atılmaz.
  422 ve bağlantı yokken liste sessizce boş kalır.
- **Mapbox Search Box kodu silindi:** `MapboxPlaceSearch`, `SearchBoxResponseMapper`, `MapboxPlaceSearchTests`,
  `FixturePlaceSearch` ve `-onsarjPlaceSearch` argümanı. `SearchEngine` hedefi boş (yer tutucu). Yer araması fixture'ı
  artık `-onsarjBackend fixture` ile `FixturePlaceBackend` (`FixtureTransport`). Rota tercihlerinin fixture'ı
  `FixtureRoutePreferencesBackend`; kayıt bir suite'te tutulduğu için yeniden açılışta korunur.
- Ortak "hata + Tekrar dene" bileşeni `DesignSystem/RetryMessage` eklendi; ağ seçici de onu kullanıyor.
  `stationList.moreFilters.active` silindi. CLAUDE.md 9.1'e K-29 ek notu eklendi (proje sahibinin izniyle).

**Dosyalar**
- Eklenen:
  - Domain: `Packages/Domain/Sources/OnsarjDomain/Models/RoutePreferencesError.swift`.
  - `Packages/Services/Sources/RoutePlanningService/`: `RemoteRoutePreferencesStore.swift`,
    `RoutePreferencesRequests.swift`, `DTO/UserRoutePreferencesDTO.swift`,
    `Fixtures/FixtureRoutePreferencesBackend.swift`.
  - `Packages/Services/Sources/PlaceService/`: `RemotePlaceSearch.swift`, `PlaceRequests.swift`, `PlaceMapper.swift`,
    `DTO/PlaceDTO.swift`, `Fixtures/FixturePlaceBackend.swift`.
  - `Packages/Features/Sources/RoutePlanningFeature/Components/`: `PreferencesLoadContent.swift`,
    `PreferencesSaveFailureBanner.swift`.
  - `Packages/Core/Sources/DesignSystem/Components/RetryMessage.swift`.
  - `Packages/MapboxKit/Sources/SearchEngine/SearchEngine.swift` (yer tutucu).
  - Testler: `Packages/Services/Tests/ServicesTests/` altında `APIRecorder.swift`,
    `RemoteRoutePreferencesStoreTests.swift`, `RemotePlaceSearchTests.swift`, `RouteServicesFixtureTests.swift`.
  - Belge: `Docs/Backend/places.md`.
- Değişen:
  - Domain: `Protocols/RoutePreferencesStoring.swift` (`load`/`save` hata fırlatır, `save` saklanan hali döner) ve
    `Protocols/PlaceSearching.swift` (yalnızca belge yorumu).
  - Core: `OnsarjCore/Log.swift` (`routePreferences`, `places` kategorileri), `Localization/Localizable.xcstrings`.
  - `Packages/Services/Package.swift`: `PlaceService` + `Networking`, − `SearchEngine` (proje sahibinin izniyle).
  - Servis: `UserDefaultsRoutePreferencesStore.swift` (artık protokolü uygulamıyor; yalnızca cihazdaki kısım).
  - `RoutePlanningFeature`: `RoutePreferencesModel`, `PlanResultModel` (`inputsUnavailable`), `DestinationsView`
    (`PlanTrigger`), `PlanOptionsPage`, `ChargingNetworksView`, `NetworkPickerView`, `NetworkPickerModel`,
    `Components/PreviewRoutePlanningSources.swift`.
  - `SearchFeature`: `SearchModel`, `SearchView`, `SearchSources`, `Components/PreviewSearchSources.swift`.
  - App: `App/Composition/BackendDependencies.swift`, `App/Composition/AppDependencies.swift`.
  - UI testleri: `SearchPresentationTests`, `RouteDestinationsPresentationTests`, `RoutePlanPresentationTests`,
    `StopEditPresentationTests`, `SignInPresentationTests`, `MapStylePresentationTests` (`-onsarjPlaceSearch`
    kaldırıldı).
  - Birim testleri: `RoutePreferencesModelTests`, `SearchModelTests`, `PlanResultModelTests`, `SearchSourcesTests`.
  - Belgeler: `CLAUDE.md` (9.1, K-29 ek notu), `Docs/Backend/route-preferences.md`, `Docs/Backend/README.md`,
    `Docs/Backend/api-inceleme.md` (bölüm 10).
- Silinen:
  - `Packages/MapboxKit/Sources/SearchEngine/MapboxPlaceSearch.swift`,
    `Packages/MapboxKit/Sources/SearchEngine/SearchBoxResponseMapper.swift`.
  - `Packages/MapboxKit/Tests/MapboxKitTests/MapboxPlaceSearchTests.swift`.
  - `Packages/Services/Sources/PlaceService/Fixtures/FixturePlaceSearch.swift`.

**Kararlar**
- Proje sahibi onayladı (2026-12-13):
  - `Package.swift` değişikliği;
  - `SearchEngine` boş yer tutucu olarak kalır;
  - `RoutePreferencesStoring` Domain değişikliği;
  - okuma hatasında "son bilinen değer, yoksa hata + Tekrar dene".
- Geçişte "kayıt yok" ile "varsayılanlar" ayırt edilemiyor; varsayılan yanıt "kayıt yok" sayılıyor
  (`api-inceleme.md` 10.3).
- Hedefler'deki tercih modeli de okuma hatasında planı başlatmaz; plan sayfası "Tekrar dene" gösterir ve tercihleri
  yeniden okur.

**Doğrulama**
- `verify.sh quick`:
  - Tam koşu: `lint 0:02 · build 0:06 · tests(Core) 0:05 · tests(Domain) 0:05 · tests(Features) 0:24 ·
    tests(Services) 0:05 · toplam 0:47`.
  - Services 153 test, Domain 64, Core 60, Features'ta değişen 9 suite (64 test).
  - Son koşu (yalnızca belge değişikliği): `lint 0:02 · build 0:05 · toplam 0:07`.
- `verify.sh tests MapboxKit`: 21 test geçti (`toplam 0:15`).
- `verify.sh ui SearchPresentationTests RouteDestinationsPresentationTests PlanOptionsPresentationTests
  RoutePlanPresentationTests` (iOS 27): 12/12 geçti (`build 0:07 · ui 6:26 · toplam 6:33`).
- iOS 18: `SearchPresentationTests/testResultOpensDestinations` geçti; ekran görüntüsü öneri listesini doğru gösteriyor.
- Release derlemesi: ikilide fixture izi yok (`FixturePlaceBackend`, `FixtureRoutePreferencesBackend`,
  `fixture-place`, `onsarj.fixture.routePreferences`, `onsarjResetRoutePreferences`, `MapboxPlaceSearch` → 0).
- Gerçek ortam (testapi, iOS 27, Debug, misafir), geçici bir UI probe'uyla; probe silindi:
  - şehir, işletme ve adres araması Hedefler'i ve tahmini rotayı açtı;
  - strateji, kaçınma ve ağ değişikliği yeniden açılışta korundu;
  - tüm istekler 200 döndü. X-Request-ID'ler `api-inceleme.md` 10.6'da.

**Bilinen eksikler / açık noktalar**
- **API-6:** kalıcı kaçınılan istasyonlar sözleşmede yok; cihazda kalıyor (`api-inceleme.md` 10.2).
- **Backend:**
  - bilinmeyen yer kimliği `404` yerine `500`, geçersiz ağ kimliği `422` yerine `400` dönüyor;
  - adres önerilerinde `address` adı tekrar ediyor;
  - `Place.id` belge hatası.
  - İstemci bunları telafi etmiyor (`api-inceleme.md` 10.1, 10.5).
- **Gizlilik:** ağ günlüğü yolu yazdığı için `GET /places/retrieve/{id}` satırında seçilen yerin sağlayıcı kimliği
  görünüyor. Koordinat değil, ama hedefi belli ediyor. `APIClient` günlüğünde bu yolun maskelenmesi ayrıca
  karara bağlanmalı.
- `Packages/Services/Package.swift`'te `.package(path: "../MapboxKit")` satırı artık kullanılmıyor (SwiftPM uyarısı:
  "dependency 'mapboxkit' is not used by any target"). Silinmesi istendi ama izin kapsamı dışında kaldığı için
  dokunulmadı.
- Kategoriler ve ters geocoding kapsam dışı.

**Sıradaki adım:** API-6 (plan: `POST /routes/plan`, durak alternatifleri, kalıcı kaçınılan istasyonların yeri).

---

## Adım 64 — Ana sayfa: araç yokken simgeli "Araç ekle" düğmesi; alt sayfa içeriğe oturur

Tarih: 2026-12-13

**Ne yapıldı**
- Araç yokken bulanık araç resmi ve büyük düğme vardı. Yerine kartsız, tam genişlikte, "+" simgeli "Araç ekle"
  düğmesi geldi; alttaki "Seçenekler" ve "Kayıtlı planlar" ile aynı bileşen (`ActionTileButton`), aynı yükseklik.
  Arada denenen "davet kartı" (başlık, açıklama, yeşil simge zemini) proje sahibi beğenmediği için kaldırıldı.
- Ana sayfa alt sayfasının orta kademesi artık içeriğe oturuyor: "en az kullanılabilir yüksekliğin yarısı" alt sınırı
  kaldırıldı, üst sınır (%80) duruyor. Araç yokken sayfa kısalıp harita büyüyor; araç varken içerik zaten yarım ekran
  civarında olduğundan görünüm değişmedi. Araç eklenince sayfa bir kez uzar.
- `VehicleCard` hal seçimi tek `switch`'te; yükleme, hata ve dolu hal aynı yükseklikteki kartı korur.
- Yalnızca eski boş kartta kullanılan `Effects.Muted` (bulanıklık) silindi. `Illustration.vehicleEmptyState`
  fixture araç görseli için kaldı.

**Dosyalar**
- Değişen: `Packages/Features/Sources/HomeMapFeature/Components/VehicleCard.swift`,
  `Packages/Core/Sources/DesignSystem/Components/DetentSheet.swift` (orta kademe alt sınırı kaldırıldı),
  `Packages/Core/Sources/DesignSystem/Illustration.swift` (belge yorumu),
  `OnsarjUITests/GaragePresentationTests.swift` (boş hal ekran görüntüsü).
- Silinen: `Packages/Core/Sources/DesignSystem/Effects.swift`.

**Kararlar** (proje sahibi, 2026-12-13): araç yokken yalnızca simgeli düğme; alt sayfa içeriğe oturur (K-22'deki
`DetentSheet` orta kademe yüksekliği değişti, kademe sayısı ve diğer davranışlar aynı).

**Doğrulama**
- `verify.sh quick`: `lint 0:03 · build 0:07 · tests(Core) 0:05 · tests(Features) 0:18 · toplam 0:33`.
- `verify.sh ui GaragePresentationTests/testEmptyGarageOpensBrandsDirectly HomeMapButtonsPresentationTests
  PlanOptionsPresentationTests` (iOS 27): 4/4 geçti (`build 0:09 · ui 1:50 · toplam 1:59`). Araçlı halin orta kademe
  görüntüsü öncekiyle aynı.
- iOS 18.5: boş garaj testi `test-without-building` ile geçti; görünüm iOS 27 ile aynı.

**Bilinen eksikler:** SE ve Pro Max × `xxxLarge` matrisi yalnızca SwiftUI önizlemelerinde ("Araç yok" önizlemesi);
simülatörde denenmedi.

**Sıradaki adım:** API-5.

---

## Adım 63 — API-4: istasyonlar ve şarj ağları backend'e

Tarih: 2026-12-13

**Ne yapıldı**
- Harita `GET /stations/map`'e bağlandı (`bbox` + `zoom`). 300 ms bekleme, iptal ve bölge belleği korundu.
  - Yakınlaşma 5'in altında istek atılmıyor.
  - `clustered: false`: istasyonlar gelir, istemci kümeler.
  - `clustered: true`: backend kümeleri ayrı bir katmanda çizilir; dokununca harita sabit iki düzey yakınlaşır
    (`StationLayer.serverClusterZoomStep`).
  - Pin rengi: `available` yeşil; `occupied`, `reserved`, `out_of_service` kırmızı; diğerleri gri. Logo
    `network_logo_url`'den, yoksa şimşek; pin önbelleği ağ kimliği + logo adresine bağlı.
- Yakındakiler `GET /stations/nearby`'ye bağlandı. Kart: güç, durum rengi, "N ünite", uzaklık; olanaklar ve fotoğraf
  gizli. Süzgeç çipi "Ünite" / "Chargers".
- Detay `GET /stations/{id}`'ye bağlandı.
  - Başlıkta ağ yoksa yalnızca istasyon adı.
  - Erişim rozeti (`unknown` gizli), "Adres, Şehir", "Yenilenebilir enerji" satırı.
  - Soketler tür + güce göre gruplanıp ünitelerden sayılıyor; durum hiç bilinmiyorsa gri ve yalnızca toplam.
  - Puan ya da "Değerlendirme yok"; altta atıf, işletmeci, son doğrulama.
  - Çalışma saatleri, son şarj, tarifeler ve olanaklar çizilmiyor (Domain'de isteğe bağlı). `is_favorite` ve
    `my_rating` eşleniyor, arayüzü yok.
- Şarj ağları `GET /charging-networks`'e bağlandı (arama `query`, ad çözme `ids`). Kayıtlı rota tercihlerindeki UUID
  olmayan ağ kimlikleri bir kez siliniyor.
- Arama: istasyon adıyla arama kaldırıldı (uç nokta yok). Geçmişteki istasyon `GET /stations/{id}` ile çözülüyor;
  `404` alan kayıt sessizce siliniyor, sayfa açık kalıyor.
- API-3 artıkları: takma ad 40 karakterle sınırlı. Değer modalında backend'in reddettiği alan (`422 fields`) modalın
  hata satırında gösteriliyor ve modal açık kalıyor: tüketim/hız/bozulmada alanın aralık metni, diğerlerinde genel
  metin; `message` yalnızca günlükte.
- Fixture bir sahte backend: `FixtureStationBackend` üç istasyon ucunu ve ağ ucunu `FixtureTransport` üzerinde sözleşme
  biçiminde yanıtlıyor. Eski Domain biçimli fixture'lar, `NoStationsRepository` ve `NoChargingNetworksCatalog` silindi.
- Önceden kalan test hatası düzeltildi: `StopEditPresentationTests` bataryayı eski araç kimliğiyle (`veh_fixture_01`)
  sabitliyordu; Adım 62'de fixture aracının kimliği UUID oldu, batarya %30'da kaldı, ilk durak atlanınca menzil
  yetmedi ve "Her zaman" kaçınma planı alınamadı. Test artık `FixtureVehicleBackend`'in araç kimliğini kullanıyor.

**Dosyalar**
- Eklenen:
  - Domain: `Models/StationCluster`, `Models/StationUnit`; test `GeoDistanceTests`.
  - Services/StationService: `RemoteStationRepository`, `RemoteChargingNetworkCatalog`, `StationRequests`,
    `DTO/StationSummaryDTO`, `DTO/StationSummaryMapper`, `Fixtures/FixtureStationBackend` (+`Queries`),
    `Fixtures/FixtureChargingNetworks`, `Fixtures/FixtureStationRecords`, `Fixtures/FixtureStationPart1…5JSON`.
  - Features: `StationDetailFeature/Components/StationSourceFooter`.
  - Testler: `ServicesTests/StationHarness`, `FixtureStationBackendTests`.
- Silinen:
  - StationService: `DTO/NearbyStationDTO`, `NearbyStationMapper`, `NearbyStationsRequest`;
    `Fixtures/FixtureStationRepository` (+`Nearby`, `Search`), `FixtureStationJSON`, `FixtureStationDetailJSON`,
    `FixtureCoastalStationDetailJSON`, `FixtureRoadsideStationDetailJSON`, `FixtureRoadsideStationJSON`,
    `StationDetailGenerator`, `FixtureChargingNetworkCatalog`.
  - Testler: `DomainTests/StationQueryTests`, `ServicesTests/NearbyStationsTests`.
  - App: `NoStationsRepository`, `NoChargingNetworksCatalog` (`AppDependencies` içinde).
- Değişen:
  - Domain: `Station`, `StationDetail`, `StationListItem`, `StationQuery`, `StationSort`, `StationAvailability`,
    `ConnectorGroup`, `ChargingSpeed`, `RoutePoint`, `Vehicle` (`nicknameMaxLength`), `Protocols/StationRepository`.
  - Core: `DesignSystem/AppIcon` (`greenEnergy`), `OnsarjCore/Log` (`.stations`), `Localizable.xcstrings`:
    - Yeni: `stationDetail.status.*`, `stationDetail.units` (çoğul), `stationDetail.greenEnergy`,
      `stationDetail.operator`, `stationDetail.lastVerified`, `stationDetail.availability.total`,
      `stationList.units*`, `stationList.card.units.accessibility`, `stationList.card.separator`,
      `vehicleSettings.error.invalidValue`.
    - Değişen: `stationDetail.access.restricted` ("Kısıtlı erişim"), `stationDetail.availability.*accessibility`.
    - Silinen: `stationDetail.availability.unknownRatio`, `stationList.card.accessibility`(+`NoDistance`),
      `stationList.stalls*`, `search.accessibility.kind.charger`.
  - Services: `StationDTO/` (`ChargingNetworkDTO`, `ChargingNetworkMapper`, `StationDTO`, `StationMapper`),
    StationService (`DTO/StationDetailDTO`, `StationDetailMapper`, `Fixtures/DenseStationGenerator`,
    `FixtureStationScenario`), RoutePlanningService (`UserDefaultsRoutePreferencesStore`, plan fixture'larındaki ağ
    kimlikleri).
  - MapboxKit/MapEngine: `MapStations`, `MapView+Stations`, `Stations/StationLayer`, `StationImageFactory`,
    `StationImageKey`.
  - Features:
    - HomeMapFeature: `StationFeed`, `HomeMapModel`, `HomeMapView`.
    - StationDetailFeature: `StationDetailView`, `StationDetailModel`, `StationDetail+Presentation`,
      `StationList+Presentation`, `StationListFilters`, `StationShareText`, `Components/` (`StationInfoCard`,
      `ConnectorsSection`, `StationSummaryRow+Station`, `StationListCard`, `StationFilterBar`, yer tutucular ve
      önizleme verileri).
    - SearchFeature: `SearchModel`, `SearchResults`, `SearchRow`, `SearchSources`, `Components/SearchRowView`,
      `Components/PreviewSearchSources`.
    - GarageFeature: `ValueEditor`, `ValueEditTarget`, `ValueEditorSheet`, `VehicleSettingsModel`,
      `VehicleSettingsFlow`, `DrivingProfileForm`, `DrivingProfileFormView`, `Vehicle+Presentation`.
    - RoutePlanningFeature: `StopEdit+Presentation`, `Components/` (`NetworkRow`, `ChargeStopCard`, `PlanStopRow`,
      `StopAlternativeCard`, `PreviewRoutePlanningSources`).
  - App: `Composition/AppDependencies`, `Composition/BackendDependencies`.
  - Testler: Domain `StationDetailTests`; Services `StationRepositoryTests`, `StationDetailTests`,
    `ChargingNetworkCatalogTests`, `RoutePreferencesStoreTests`, `RoutePlanTests`, `RoutePlanFixtureTests`,
    `SearchSourcesTests`; Features `StationFeedTests`, `HomeMapModelTests`, `StationDetailModelTests`,
    `StationListModelTests`, `SearchModelTests`, `VehicleSettingsModelTests`, `PlanTestSources`; UI
    `StopEditPresentationTests`.
  - Belgeler: `Docs/Backend/stations.md`, `charging-networks.md` (sözleşmeye göre yeniden), `README.md`, `routes.md`,
    `route-preferences.md`, `api-inceleme.md` (bölüm 9, 2.2 notu, 3. bölüm 3. soru notu).

**Kararlar** (proje sahibinin onayıyla)
- Harita yakınlaşma 5'in altında istek atmaz. Sunucu kümesine dokununca sabit iki düzey yakınlaşma.
- Ağı olmayan istasyonda başlıkta yalnızca istasyon adı; `network_id` var ama ad yoksa da ağ yok sayılır.
- Kartta ve süzgeçte "Ünite" (İngilizce "Chargers").
- Geçmişteki istasyon `404` alırsa kayıt sessizce silinir, sayfa açık kalır.
- Fixture ağ kimlikleri sabit UUID (`4e0c7a10-0000-4000-8000-0000000000NN`).
- Takma ad `422`'si: Domain'de `.nickname` alanı yok, bu yüzden ayrı tanınmıyor; istemci sınırı (40) sayesinde
  ulaşılamaz, ulaşılırsa genel bildirim çıkar.

**Doğrulama**
- `verify.sh quick` (lint, uygulama derlemesi, değişen paketlerin testleri): tüm paketlerin testleri ilk koşuda geçti, yalnızca Features'ta iki
  eski beklenti düştü (MapboxKit 20, Services 137 test; Core ve Domain geçti; o koşu toplam 11:16). Beklentiler yeni
  davranışa göre düzeltildi. Son koşu: swiftlint ve swift-format temiz, Features 187 test geçti; `lint 0:03 · build
  0:04 · tests(Features) 0:13 · toplam 0:20` (diğer paketler değişmediği için önbellekten).
- `verify.sh ui StationDetailPresentationTests StationListPresentationTests StopEditPresentationTests` (iOS 27):
  5 test geçti. İlk koşuda `testReplaceUndoAndAvoid` yukarıdaki eski batarya anahtarı yüzünden düştü; düzeltmeden
  sonra `verify.sh ui StopEditPresentationTests`: 3/3 geçti (build 0:03 · ui 3:15 · toplam 3:19).
- iOS 18.5 (iPhone 16): `StationDetailPresentationTests` mevcut derlemeyle (`test-without-building`) geçti; detayın
  büyük kademe ekran görüntüsü düzgün.
- Release derlemesi: ikilide `fixture` geçen dizge 0.
- Gerçek ortam (`testapi.onsarj.co`), geçici bir UI testiyle (görev sonunda silindi):
  - Antalya ve İstanbul'da uzaklaşma (iOS 18): 16 harita isteği, hepsi 200. İstanbul'da sunucu kümeleri görünüyor.
  - Liste ve süzgeçler: sıralama ve süzgeç istekleri 200, kartlar doğru (güç, "N ünite", uzaklık, gri durum).
  - Listeden detay (iOS 27): 200; ağ adı, erişim, adres, soket rozeti, "Değerlendirme yok", atıf, işletmeci ve son
    doğrulama görünüyor.
  - Ağ araması: "zes" → ZES, "şarj" → 39 ağ.
  - İstek kimlikleri: `api-inceleme.md` 9.8.

**Bilinen eksikler ve açık noktalar**
- `StationAvailability.partial` yalnızca plan fixture'ı için kaldı; API-6'da (plan backend'e) kaldırılacak.
- Eski `StationDTO` (`Packages/Services/Sources/StationDTO/StationDTO.swift`) yalnızca plan fixture'ı için kaldı;
  API-6'da silinecek.
- Plan hâlâ fixture'da: gerçek ortamda plandan açılan istasyon detayı `404` alır ve sayfa mevcut hata durumunu
  gösterir.
- Gerçek ortamda canlı durum yok (hepsi `unknown`), `available_only` boş liste döndürüyor; logo yok (api-inceleme
  9.3).
- Sunucu kümesinde dağılma yakınlaşması yok; iOS sabit +2 kullanıyor (api-inceleme 9.4).
- Kartta "2/4" için özette `available_evse_count` gerekiyor (api-inceleme 9.2).
- `stationList.moreFilters.active` dizgesi önceden beri kullanılmıyor; bu görevde dokunulmadı.

**Sıradaki adım:** API-5 ya da API-6 (plan backend'e); API-6'da `partial` ve eski `StationDTO` silinir.

---

## Adım 62 — API-3: araç kataloğu, garaj ve sürüş profilleri backend'e

Tarih: 2026-12-12

**Ne yapıldı**
- Katalog sözleşmeye bağlandı (`GET /vehicle-catalog/brands`, `…/{brand}/models`, `…/{brand}/models/{model}/variants`;
  token'sız).
  - `RemoteVehicleCatalog` bir actor; yanıtları bellekte tutuyor, başarısız yanıtı tutmuyor.
  - Tüketim `consumption_wh_per_km ÷ 10`, bir ondalık.
  - Adı olmayan varyant satırı yalnızca özeti gösteriyor ("2024 · 60,5 kWh · Type 2, CCS2").
  - Kaynak atfı varyant listesinin altında "Veri: …" olarak çıkıyor; farklı her atıf bir kez. Logo yok, genel simge
    kaldı.
- Garaj ve profiller sözleşmeye bağlandı: `RemoteVehicleRepository` (`GET`/`POST /me/vehicles`,
  `PATCH`/`DELETE /me/vehicles/{id}`, `POST`/`PUT`/`DELETE …/driving-profiles`). `VehicleErrorMapper` hata koduna göre
  eşliyor:
  - `409 garage_full` / `profiles_full`: sayı `app-config.limits`'ten (`GarageLimits`); yoksa sayısız metin.
  - `duplicate_profile_name` ve `422 fields` (ad, tüketim, hız): profil formunda alanın altında.
  - `cannot_delete_standard_profile`: kendi metniyle bildiriliyor.
  - Tanınmayan kod: ekranda "Değişiklik kaydedilemedi"; kod, `message` ve `X-Request-ID` yalnızca günlüğe yazılıyor.
- Her eklemede `{variant_id, color_hex: "#F2F2F2", is_default: true}` gidiyor; varsayılan araç `PATCH is_default`.
  Silmede backend kuralı geçerli: kalanların en eskisi varsayılan olur.
  - `Vehicle.batteryCapacityKwh` artık sağlık uygulanmış kapasite (Domain belge yorumu). Menzil sağlığı ikinci kez
    uygulamıyor; fixture planlayıcı da öyle.
  - "Konnektör türleri" salt okunur: ok yok, düzenleme sayfası ve ölü kodu silindi.
- Fixture artık bir sahte backend: `FixtureVehicleBackend` aynı uç noktaları `FixtureTransport` üzerinde bellekte
  uyguluyor (doğrulama, 409/422, silme kuralı, türetilen kapasite). `FixtureTransport` yol parametresi (`{x}`)
  destekliyor. Fixture yalnızca `-onsarjBackend fixture` ile seçiliyor; Debug ve Release gerçek backend.
- Açılış yarışı düzeltildi: `SessionManager.accessToken()` açılışı (gerekirse başlatarak) ve süren misafir açılışını
  bekliyor. Önceden araç kartının açılıştaki ilk isteği misafir oturumu açılmadan token'sız gidiyor, 401 alıyor ve
  "Araç yüklenemedi" gösteriyordu. Açılıştan önce benimsenmiş oturum ezilmiyor.
- API-2 artıkları:
  - Kod ekranında 429 `Retry-After` kadar sayaç başlatıyor; "Kodu tekrar gönder" o sürede pasif.
  - Hesap silme metni e-postayı anmıyor.
  - CLAUDE.md'den kod üretimi satırları kaldırıldı (betik ve yapılandırma dosyası yoktu).
  - CLAUDE.md 6.7'ye tek iOS 18 cihazı kuralı yazıldı; "iPhone 16 (iOS 18.5)" simülatörü oluşturuldu.

**Dosyalar**
- Eklenen:
  - VehicleService:
    - `RemoteVehicleRepository`, `RemoteVehicleCatalog`, `VehicleRequests`, `VehicleErrorMapper`.
    - `DTO/UserVehicleDTO`.
    - `Fixtures/`: `FixtureVehicleBackend+Catalog`, `+Profiles`, `+Support`, `FixtureVehicleCatalogMoreVariantsJSON`.
  - Testler: `ServicesTests/VehicleHarness`, `VehicleRepositoryTests`, `FixtureVehicleBackendTests`.
- Değişen:
  - Domain: `Vehicle` (kapasite yorumu, menzil formülü), `VehicleCatalogModels` (`name` opsiyonel, `attribution`),
    `VehicleCatalog` (`variants(of: VehicleModel)`), `VehicleUpdate` (`connectors` kaldırıldı),
    `VehicleRepositoryError` (`garageFull`, `profilesFull`; `atLeastOneConnectorRequired` kaldırıldı),
    `VehicleRepository` (belge).
  - Core: `Networking/Fixtures/FixtureTransport` (yol parametresi), `OnsarjCore/Log` (`.vehicles`),
    `Localizable.xcstrings`:
    - Yeni: `garage.garageFull`(+`.noLimit`), `drivingProfile.error.profilesFull`(+`.noLimit`),
      `drivingProfile.error.cannotDeleteStandard`, `garage.attribution`.
    - Silinen: `vehicleSettings.connectorRequired`.
    - Değişen: `account.delete.item.account`.
  - Services:
    - VehicleService (sözleşmeye göre yeniden yazılanlar): `DTO/VehicleCatalogDTOs`, `DTO/VehicleCatalogMapper`,
      `DTO/VehicleRequestDTOs`, `DTO/VehicleMapper`, `Fixtures/FixtureVehicleBackend`,
      `Fixtures/FixtureVehicleCatalogJSON`, `Fixtures/FixtureScenario`.
    - Diğer: `AuthService/SessionManager`, `EntitlementService/Fixtures/FixtureAppConfigBackend` (`limits`),
      `RoutePlanningService/Fixtures/FixtureRoutePlanBackend`.
  - Features:
    - GarageFeature: `AddVehicleModel`, `VariantListPage`, `Components/CatalogList`, `Components/GarageNotice`
      (`GarageLimits`), `Components/PreviewGarageSources`, `VehicleSettingsModel`, `VehicleSettingsPage`,
      `VehicleSettingsFlow`, `VehicleSettingsView`, `GarageView`, `GarageHostedFlow`, `DrivingProfileFormView`,
      `Vehicle+Presentation`.
    - AuthFeature: `VerificationCodeModel`.
  - App: `Composition/AppDependencies`, `Composition/BackendDependencies`, `Composition/FixtureImageExporter`,
    `RootView`, `Navigation/SettingsSheet`.
  - Testler:
    - Domain: `VehicleTests`, `DrivingProfileTests`.
    - Services: `VehicleCatalogTests` (yeniden), `VehicleMapperTests`, `RoutePlanFixtureTests`, `RoutePlanConstraintsFixtureTests`,
      `SessionManagerTests`.
    - Features: `GarageModelTests`, `VehicleSettingsModelTests`, `VehicleCardModelTests`, `TestVehicles`,
      `VerificationCodeModelTests`.
    - UI: `GaragePresentationTests` (atıf adımı), `VehicleSettingsPresentationTests` (salt okunur konnektör).
  - Belgeler: `CLAUDE.md` (4, 5.6, 6.7), `Docs/Backend/vehicles.md` ve `vehicle-catalog.md` (sözleşmeye göre yeniden),
    `Docs/Backend/README.md`, `Docs/Backend/api-inceleme.md` (bölüm 8).
- Silinen:
  - VehicleService: `DTO/VehicleDTO`, `Fixtures/FixtureVehicleRepository`, `Fixtures/FixtureVehicleCatalog`.
  - GarageFeature: `ConnectorTypesView`.
  - Testler: `ServicesTests/FixtureScenarioTests`, `FixtureVehicleWriteTests`, `VehicleRequestDTOTests`.
  - App: `NoVehiclesRepository`, `EmptyVehicleCatalog` (Release yer tutucuları).

**Kararlar**
- Proje sahibi onayladı:
  - Domain değişiklikleri a–d.
  - Sağlık uygulanmış kapasite.
  - Her eklemede `is_default: true`.
  - Sınır yoksa sayısız metin.
  - Tanınmayan kodda "Değişiklik kaydedilemedi", ayrıntı yalnızca günlükte.
  - `#F2F2F2` gönderimi.
  - Fixture'ın sahte backend olarak kurulması.
- `consumption_multiplier` DTO'da çözülüyor, Domain'e taşınmıyor, gösterilmiyor.
- Profil kaydının `422` alan hatası profil formunda alanın altında gösteriliyor. Değer modalında (tüketim/hız)
  aynı hata genel uyarı olarak çıkıyor: o modalda alan hatası yeri yok.
- `GET /me/vehicles/{id}` kullanılmıyor: ayarlar aracı listeden alıyor, yazmalar aracın tamamını döndürüyor.
- Açık sorular api-inceleme 8'de: nominal kapasite (8.1), konnektör düzenleme (8.4), `consumption_multiplier` (8.5),
  standart profil kimliği (8.6).

**Doğrulama**
- `verify.sh quick` ✓ (Core 10 + 50, Domain 69, Features 184, Services 145):
  `lint 0:02 · build 0:03 · tests(Core) 0:05 · tests(Domain) 0:02 · tests(Features) 0:11 · tests(Services) 0:06 ·
  toplam 0:30`.
  - Oturum düzeltmesinden ve geçici testin silinmesinden sonraki son koşu (Services 146):
    `lint 0:03 · build 0:05 · tests(Services) 0:04 · toplam 0:12`.
- UI testleri (iOS 27, fixture) ✓:
  - `verify.sh ui GaragePresentationTests VehicleSettingsPresentationTests`, 4 test: `build 0:06 · ui 1:29 · toplam 1:35`.
  - `verify.sh ui SettingsPresentationTests` (Ayarlar'daki garaj girişi değişti): `build 0:04 · ui 0:35 · toplam 0:39`.
- Gerçek test ortamı (Debug, iOS 27, uygulama silinip simülatör anahtar zinciri sıfırlandıktan sonra yeni misafir
  oturumu):
  - Akışın tamamı geçti: marka → model → varyant → ekle → kart; ayarlar (ad, boya, bozulma, yeni profil, standart
    profilin hızı, profil silme); ikinci araç → varsayılan değiştir → birini sil.
  - Akışı geçici bir XCUITest (`RealBackendGarageRun`) sürdü; koşudan sonra silindi.
  - Yeni misafir oturumuyla 26 isteğin hepsi 2xx. Durumlar ve `X-Request-ID`'ler api-inceleme 8.9'da; gövde
    kaydedilmedi.
  - Sağlık 80 → kapasite 48,4 curl ile doğrulandı.
- Release fixture denetimi (`xcodebuild build -configuration Release`, genel iOS simülatörü, 104 sn ✓):
  - İkilide `FixtureVehicleBackend`, `fixtureVehicleCatalog`, `variant_byd_dolphin_standard`, `FixtureTransport`,
    `FixtureScenario` ve `onsarjFixtureScenario` 0 kez geçiyor.
  - `RemoteVehicleCatalog` / `vehicle-catalog` mevcut.
- iOS 18.5 (iPhone 16): `VehicleSettingsPresentationTests/testProfileChangeUpdatesCard` mevcut derlemeyle
  (`test-without-building`) geçti. Araç ayarları ve araç kartı ekran görüntüleri düzgün; konnektör satırında ok yok.

**Bilinen eksikler**
- Çevrimdışı önbellek yok (K-26 açık noktası): bağlantı yokken garaj yükleme hatası ve "Tekrar dene" gösteriyor.
- Ad alanında 40 karakter sınırı istemcide denetlenmiyor; uzun ad `422` alıp "Değişiklik kaydedilemedi" gösterir.
- `403 registration_required` modalı garaj sayfalarının üstünde açılmıyor (Adım 61 kuralı).
- Görsel disk önbelleği (K-24) yok; test ortamında `image_url` da yok.

**Sıradaki adım:** api-inceleme 8.1, 8.4, 8.5 ve 8.6'ya backend yanıtı. Ardından bir sonraki bağlantı (istasyonlar
ya da plan).

---

## Adım 61 — API-2: telefonla kayıt/giriş, hesap ve "Plan için üyelik" (K-30)

Tarih: 2026-12-12

**Ne yapıldı**
- Telefonla giriş: Domain'e `PhoneSignIn`, `OtpChallenge`, `PhoneSignInResult`, `PhoneSignInError` eklendi.
  `RemotePhoneSignIn` `POST /auth/otp/start` (token'sız) ve `POST /auth/otp/verify` (misafir token'ıyla) çağırıyor.
  Doğrulamadan sonra yeni çift `SessionManager.adopt` ile Keychain'e yazılıyor, eski çift bırakılıyor. Hata eşlemesi:
  422 → alan hatası, 429 → "x sn sonra" (`Retry-After`), 503 `sms_unavailable` → genel, 400 `invalid_code` → kod alanı
  temizlenir.
- Ad: yalnızca `is_new_user` ya da adı boş hesapta gösteriliyor; `PATCH /me` `full_name`. İki alan birleşiyor; her alan
  en az bir harf içermeli, toplam en fazla 80 karakter. `UserAccount.nameLengthRange` 1…80 oldu. Ad adımında geri ve
  X yok, modal aşağı çekilerek kapanmıyor. Adsız kalan kayıtlı oturum (`StoredSession.needsName`, Keychain'de) açılışta
  ve "Plan"da önce ad istiyor.
- K-30:
  - `AuthGate` (AuthFeature) plan başlatan tek kapı. `DestinationsActions.authorizePlan` üzerinden çalışıyor; misafirde
    plan isteği gitmiyor, modal açılıyor, başarılıysa plan kaldığı yerden başlıyor.
  - Açılış hedefi: `LaunchDestination` (karşılama, ad ya da harita); karşılama seçimi `OnboardingChoiceStore`'da.
  - Kayıt/giriş akışı `SignInFlow` olarak AuthFeature'ın kendi yığınına taşındı (`Route` silindi). Açılışta misafir
    düğmesi var; modalda X ve gerekçe metni var, misafir düğmesi yok.
- Hesap: `RemoteAccountRepository` sözleşmeye bağlı (`GET`/`PATCH`/`DELETE /me`, `POST /auth/logout`). Çıkış ve silme
  oturumu kapatıyor, yeni misafir açıyor, seçimi sıfırlıyor ve karşılamaya dönüyor. Ayarlar'da:
  - Misafirde "Hesap" satırı "Giriş yap / Kayıt ol" olur.
  - E-posta satırı gizli (`supportsEmail` `false`).
  - Destek kimliği alt bilgisi gizli (`supportID` `nil`).
- Sinyaller: `APIClient.registrationRequired` (`403 registration_required` → aynı modal). `SessionManager.endings`
  artık biten oturumun türünü veriyor; kayıtlı oturum bitince ana haritada "Oturumun sona erdi, yeniden giriş yap"
  şeridi çıkıyor.
- API-1 artıkları:
  - `endings` App'te dinleniyor.
  - `-onsarjResetRoutePreferences` eklendi ve `testChangesPersistAcrossRelaunch` geçiyor.
  - CLAUDE.md 5.6'daki sözleşme satırı düzeltildi.
  - Yanıtta olmayan özellik anahtarı kapalı sayılıyor (`AppConfig.isEnabled` artık `Bool`).
- Fixture: eski camelCase hesap fixture'ı silindi. Yerine sözleşme biçimli, durumlu `FixtureAuthBackend` geldi: kod
  `123456`, `-onsarjAuthScenario newUser|existingUser|registered`, `-onsarjSkipOnboarding`, `-onsarjResetOnboarding`.
  Mevcut UI testleri karşılamayı atlıyor; Plan ve Hesap kullananlar kayıtlı oturumla açılıyor.

**Dosyalar**
- Eklenen:
  - Domain: `Models/OtpChallenge.swift` (`OtpChallenge`, `PhoneSignInResult`, `PhoneSignInError`),
    `Protocols/PhoneSignIn.swift`.
  - AuthService: `RemotePhoneSignIn`, `RemoteAccountRepository`, `OnboardingChoiceStore`, `DTO/PhoneSignInDTOs`,
    `Fixtures/FixtureAuthBackend` (`InMemorySessionStore` burada).
  - AuthFeature: `AuthGate`, `AccountAccess`, `LaunchDestination`, `SignInFlow`, `SignInFlowModel`,
    `PhoneSignInError+Message`, `Components/SignInHeader`.
  - App: `Navigation/SignInSheet.swift` (modal, `signInModal`, `sessionEndedNotice`).
  - Testler: `ServicesTests/AuthHarness`, `PhoneSignInTests`, `AccountRepositoryTests`;
    `FeaturesTests/AuthGateTests` (açılış hedefi dahil), `SignInFlowModelTests`;
    `OnsarjUITests/SignInPresentationTests`.
- Değişen:
  - Domain: `UserAccount` (`supportID`, `fullName` opsiyonel; 1…80), `AccountRepository` (`supportsEmail`),
    `AccountRepositoryError` (`emailUnsupported`, `registrationRequired`), `StoredSession` (`needsName`), `AppConfig`.
  - Core: `Networking/APIClient` (`registrationRequired`), `APIError` (yeni kodlar), `DesignSystem/ScreenHeader`
    (geri oksuz başlık).
  - Services: `SessionManager` (`restoredSession`, `adopt`, `signOut`, `markNameCompleted`, `needsName`; yenileme
    sırasında oturum değişirse sonuç yeni oturumu ezmiyor), `KeychainSessionStore` (`needsName`, eski kayıtla uyumlu),
    `AuthRequests`, `DTO/SessionDTO`, `DTO/SessionMapper`, `UserDefaultsRoutePreferencesStore` (`reset()`).
  - AuthFeature: `PhoneEntryView`/`Model`, `VerificationCodeView`/`Model`, `NameEntryView`/`Model`. Görünüm aynı; yeni
    eklenenler: hata satırları, misafir düğmesi, gerekçe metni, modal başlığı.
  - ProfileFeature: `SettingsView`, `SettingsListPage`, `AccountPage`, `AccountModel`, `AccountField`,
    `SettingsPreviews`.
  - RoutePlanningFeature: `DestinationsSources` (`authorizePlan`), `DestinationsView`, `DestinationsPreviews`.
  - App: `RootView`, `AppRouter`, `RouteSheet`, `SettingsSheet`, `Composition/AppDependencies`,
    `Composition/BackendDependencies`.
  - Testler ve belgeler: `Localizable.xcstrings` (13 metin, TR/EN), `OnsarjTests/AppRouterTests`, tüm
    `OnsarjUITests/*` (açılış argümanları), `AccountSettingsPresentationTests`, `PlanOptionsPresentationTests`, mevcut
    Services/Features testleri, `CLAUDE.md` (K-30, 5.6), `Docs/Backend/account.md` (sözleşmeye göre yeniden), `Docs/Backend/README.md`,
    `Docs/Backend/api-inceleme.md` (2.1, soru 9, bölüm 7).
- Silinen:
  - `App/Navigation/Route.swift`.
  - AuthService: `DTO/AccountDTO`, `DTO/AccountMapper`, `DTO/AccountRequestDTOs`, `Fixtures/FixtureAccountBackend`,
    `Fixtures/FixtureAccountJSON`, `Fixtures/FixtureAccountRepository`, `Fixtures/FixtureSessionBackend`.
  - AuthFeature: `VerificationCodeError.swift`.
  - Testler: `ServicesTests/AccountTests`.

**Kararlar**
- K-30 (proje sahibi) 9.1'e işlendi.
- Domain değişiklikleri a–e onaylı: `supportID`/`fullName` opsiyonel, `supportsEmail`, 1…80, `PhoneSignIn` ve
  `OtpChallenge`.
- Ad adımı zorunlu: geri ve X yok. Uygulama bu adımda kapanırsa kayıtlı ama adsız kalınır; açılışta ve Plan'da ad
  istenir (proje sahibi).
- Başarılı kayıt karşılama seçimini tamamlar. Kayıtlı oturumu biten kullanıcı sonraki açılışta misafir olarak
  haritaya gelir ve şeridi görür (proje sahibi).
- Kayıt/giriş akışı AuthFeature'ın kendi `NavigationStack`'inde: tek akış hem açılışta hem modalda kullanılıyor.
  `AppRouter`'ın `path`/`push`/`pop`/`replaceTop` ve `Route` kalktı.
- `403 registration_required` modalı yalnızca ana harita, Hedefler ya da Ayarlar öndeyken açılır. Başka sayfa
  açıksa açılmaz; istek hatası o sayfada gösterilir.
- `POST /auth/logout` `401` dönerse çıkış yerelde tamamlanır (oturum sunucuda zaten geçersiz).
- `URLProtocolStub` üçüncü kez kopyalanmadı: Services testleri ortak `AuthHarness`'ı kullanıyor.

**Doğrulama**
- `verify.sh quick` ✓:
  - `lint 0:03 · build 0:05 · tests(Core) 0:04 · tests(Domain) 0:03 · tests(Features) 0:17 · tests(Services) 0:05 ·
    toplam 0:37` (Core 10 + 50, Domain 69, Features 101, Services 151).
  - Son koşu: `lint 0:02 · build 0:08 · tests(Domain) 0:02 · tests(Services) 0:03 · toplam 0:15` (Services 152).
- `verify.sh ui SignInPresentationTests` (iOS 27) ✓, 3 test: `build 0:05 · ui 1:14 · toplam 1:20`.
- Değişen mevcut UI testleri:
  - `verify.sh ui PlanOptionsPresentationTests` ✓ (`testChangesPersistAcrossRelaunch` dahil):
    `build 0:05 · ui 1:19 · toplam 1:24`.
  - `verify.sh ui AccountSettingsPresentationTests` ✓: `build 0:04 · ui 0:53 · toplam 0:57`.
- `OnsarjTests` (`xcodebuild test -only-testing:OnsarjTests`, iOS 27): AppRouterTests ✓.
- Gerçek test ortamı (SMS gönderen istek yok):
  - `POST /auth/otp/start` geçersiz numarayla → 422 `validation_failed` (`5ad3836d-…`).
  - `POST /auth/otp/verify` bilinmeyen `challenge_id` ile → 400 `invalid_code` (`9383f5d0-…`).
  - Ayrıntı: api-inceleme 7.3.
- iOS 18 denetimi yapılamadı: iOS 18.3/18.5 çalışma ortamı kurulu ama simülatör cihazı yok. Kural gereği
  oluşturulmadı.

**Bilinen eksikler**
- SMS'li gerçek akış (kod gelmesi, var olan numara, adın kaydı, 429) yalnızca proje sahibinin cihaz denemesiyle
  doğrulanabilir.
- `expires_in_s` ekranda kullanılmıyor (süresi dolan kod `invalid_code` olarak gösteriliyor).
- Aşağıdaki işler kapsam dışı bırakıldı:
  - Kod ekranında 429 sonrasında `Retry-After` kadar sayaç başlatılmıyor; yalnızca mesaj gösteriliyor.
  - `403` modalı arama, istasyon ve garaj sayfalarının üstünde açılmıyor.
- Hesap silme sayfasındaki "ad, telefon, e-posta" metni e-postayı anmaya devam ediyor; e-posta kararıyla birlikte
  ele alınmalı.
- CLAUDE.md 4. bölümdeki "swift-openapi-generator" satırı, 5.6'daki `openapi-generator-config.yaml` satırı ve
  `generate-api-client.sh` K-10 ek notuyla ("kod üretimi kullanılmaz") çelişiyor. Bu görevde yalnızca sözleşme
  satırına izin vardı.

**Sıradaki adım:** Proje sahibinin cihazda kendi numarasıyla SMS denemesi; ardından API-3 (araçlar ve katalog
backend'e).

---

## Adım 60 — API-1: ağ katmanı, oturum ve misafir girişi, app-config

Tarih: 2026-12-12

**Ne yapıldı**
- `Networking`: `APIClient` (`Sendable`; URLSession + Codable, üçüncü parti yok), `APIError` (`configurationMissing`,
  `offline`, `timedOut`, `server(APIServerError)`, `undecodable`, `transport`), `APIRequest`, `APIJSON` (RFC 3339,
  kesirli/kesirsiz; ad dönüşümü yok, DTO'lar `CodingKeys` ile), `IdempotencyKey`, `HTTPTransport`, `APIConfiguration`
  (Info.plist `ONSARJ_API_BASE_URL`; geçersizse Debug'da `assertionFailure`, Release'de `configurationMissing`).
  Başlıklar: `Accept-Language` (arayüz dili, `en`/`tr`), `User-Agent` (sürüm), `Authorization: Bearer`. Zaman aşımı
  `APIClient.requestTimeout` (30 sn). `X-Request-ID` her hataya ve günlüğe yazılır.
- `401 invalid_token`: tek yenileme. Eşzamanlı istekler aynı yenilemeyi bekler, her istek bir kez tekrarlanır.
  `401 invalid_refresh_token` ya da istemci saatine göre geçmiş `refresh_expires_at` (istek atılmadan) oturumu
  bitirir: Keychain temizlenir, `SessionManager.endings` sinyal verir, yeni misafir oturumu açılır.
- Oturum: Domain'de `SessionState`, `StoredSession`, `SessionTokens`, `SessionStoring`. Token çifti yalnızca
  Keychain'de (`Storage/KeychainStore`, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`;
  `AuthService/KeychainSessionStore`). Açılışta saklı oturum kullanılır, yoksa misafir açılır. Açılış başına bir
  deneme; başarısızsa uygulama yine açılır.
- App-config (K-14): Domain `AppConfig` (yalnızca `features`, `limits`, `planning`, `connector_types`,
  `place_categories`) ve `AppConfigProviding`. `RemoteAppConfigProvider` oturumdan bağımsız alır, bellekte tutar.
  Son bilinen değer `UserDefaults`'ta (gizli bilgi yok); alınamazsa o kullanılır. Tanınmayan soket ve kategori atlanır.
- `OnsarjCore/Log`: `os.Logger` sarmalayıcısı (CLAUDE.md 6.1). İstekte yalnızca yöntem, sorgusuz yol, durum, süre ve
  `X-Request-ID`; gövde ve token yazılmaz. K-19 `Telemetry`'den ayrı, yerel günlük.
- Debug fixture (K-23): `-onsarjBackend fixture` → `FixtureTransport` (ağsız, `Networking/Fixtures`),
  `FixtureSessionBackend` + `InMemorySessionStore`, `FixtureAppConfigBackend` (ayrı `UserDefaults` suite'i). Bu kipte
  adres denetlenmez, Keychain'e yazılmaz. Tüm UI testlerine (`OnsarjUITests.testExample` dahil) eklendi.

**Dosyalar**
- Eklenen:
  - `Core/Sources/OnsarjCore/Log.swift`
  - `Core/Sources/Networking/`: `APIClient`, `APIConfiguration`, `APIError`, `APIJSON`, `APIRequest`,
    `AccessTokenProviding`, `HTTPTransport`, `IdempotencyKey`, `Fixtures/FixtureTransport`
  - `Core/Sources/Storage/KeychainStore.swift`
  - `Domain/.../Models/`: `SessionState`, `StoredSession`, `AppConfig`; `Domain/.../Protocols/`: `SessionStoring`,
    `AppConfigProviding`
  - `Services/Sources/AuthService/`: `SessionManager`, `KeychainSessionStore`, `AuthRequests`, `DTO/SessionDTO`,
    `DTO/SessionMapper`, `Fixtures/FixtureSessionBackend`
  - `Services/Sources/EntitlementService/`: `RemoteAppConfigProvider`, `DTO/AppConfigDTO`, `DTO/AppConfigMapper`,
    `Fixtures/FixtureAppConfigBackend`
  - `App/Composition/BackendDependencies.swift`
  - Testler: `CoreTests/APIClientTests`, `CoreTests/KeychainStoreTests`, `CoreTests/URLProtocolStub`,
    `ServicesTests/SessionManagerTests`, `ServicesTests/KeychainSessionStoreTests`,
    `ServicesTests/AppConfigProviderTests`, `ServicesTests/URLProtocolStub`
  - `Docs/Backend/api-inceleme.md` (`api-inceleme-v1.md`'den taşındı)
- Değişen: `App/Composition/AppDependencies` (`backend`, `startBackend()`), `App/OnsarjApp` (açılışta `.task`),
  `App/Support/Info.plist` (`ONSARJ_API_BASE_URL`), `Services/Package.swift` (yalnızca `EntitlementService` →
  `Networking`, proje sahibinin izniyle), tüm `OnsarjUITests/*.swift` (`-onsarjBackend fixture`), `CLAUDE.md` (6.1 `Log`;
  9.1'e K-10 ek notu ve K-14; 9.2'den K-10 ve K-14 çıktı), `Docs/Backend/README.md` (sözleşme esas belge),
  `Docs/Backend/api-inceleme.md` (soru 7–9, bölüm 6).
- Silinen: `Networking/Networking.swift`, `Storage/Storage.swift`, `EntitlementService/EntitlementService.swift`
  (yer tutucular).
- Proje sahibi: `Config/Debug.xcconfig` ve `Release.xcconfig`'e `ONSARJ_API_BASE_URL`; Onsarj hedefine
  `EntitlementService` ürünü (Xcode).

**Kararlar**
- K-10 kapandı (ek not: DTO'lar elle, dosya başında şema adı). K-14 kapandı (`GET /app-config`, EntitlementService).
- `refresh_expires_at` istemcide geçmişse istek atılmaz, oturum biter (proje sahibi); api-inceleme soru 7.
- Misafir oturumu açılış başına bir kez denenir (proje sahibi); api-inceleme soru 8.
- `Accept-Language` sistemin bölgesinden değil arayüz dilinden (`Bundle.main.preferredLocalizations`): sunucu mesajı
  ekrandaki dille aynı olsun diye.
- `http` adres yalnızca `localhost`/`127.0.0.1` için kabul (sözleşmedeki yerel sunucu); diğer her yer `https`.
- Ağ oturumu `URLSessionConfiguration.ephemeral`: disk önbelleği ve çerez yok.

**Doğrulama**
- `verify.sh quick` ✓ — `lint 0:02 · build 0:07 · tests(Core) 0:03 · toplam 0:12` (Core 10 + 48, Services 143 test;
  Services aynı içerikle bir önceki koşuda geçti: `lint 0:02 · build 0:04 · tests(Services) 0:02 · toplam 0:08`).
- Yeni birim testleri (`URLProtocol` taklidi, gerçek ağa çıkmaz): hata şeması, tanınmayan kod, çözülemeyen gövde,
  `X-Request-ID` (başlık ve gövde), 4 tarih biçimi, başlıklar, sorgu, bağlantı yok/zaman aşımı, adres doğrulaması, tek
  yenileme ve döngüsüzlük; misafir açma ve yeniden kullanma, tek deneme, 8 eşzamanlı 401 → 1 refresh, refresh reddi,
  istemcide dolmuş refresh, ağ hatasında oturumun korunması; Keychain yaz/oku/güncelle/sil; app-config eşleme ve son
  bilinen değer.
- Gerçek test ortamı (iOS 27 simülatörü): 1. açılış `POST /auth/guest` 201 (`d58428d6-…`), `GET /app-config` 200
  (`6cb34371-…`); 2. açılış `/auth/guest` yok, saklı oturum, `GET /app-config` 200 (`8a701eb4-…`). Ayrıntı:
  api-inceleme 6.2.
- Keychain özniteliği simülatörde doğrulandı: uygulamanın kaydı `RDDBR6PU99.com.onsarj.Onsarj` grubunda, koruma
  sınıfı `cku` (= `AfterFirstUnlockThisDeviceOnly`). Tercihler dosyasında token izi yok.
- `verify.sh ui PlanOptionsPresentationTests` (fixture kipi): `testCloseButtonAndSwipeDown` ✓,
  `testChangesPersistAcrossRelaunch` ✗ — `build 0:08 · ui ✗ 0:50 · toplam 0:58`. Sebep bu görev değil: simülatörde
  kayıtlı tercihler zaten "En az durak" ve "Otoyollardan kaçın"; test dokununca seçimi kaldırıyor (bataryadaki
  Adım 59 sorununun benzeri). Simülatör verisine dokunulmadı.

**Bilinen eksikler**
- `SessionManager.endings` sinyali uygulama katmanında henüz dinlenmiyor; arayüzü API-2'de.
- Yenileme yalnızca `401` ile tetiklenir; `access_expires_at`'e göre önceden yenileme yok.
- Yenilenen çift Keychain'e yazılamazsa oturum o açılışta bellekte sürer; sonraki açılışta eski refresh token
  reddedilir ve oturum biter (günlüğe yazılır).
- `URLProtocolStub` iki test hedefinde aynı (Core ve Services); ortak test desteği hedefi `Package.swift` değişikliği
  ister.
- iOS'taki paket test paketi Keychain yetkisi taşımıyor (`-34018`); Keychain testleri Mac'te koşar, öznitelik
  simülatörde uygulamanın kaydından doğrulandı.
- `AppConfig` değerleri henüz hiçbir ekranda kullanılmıyor (özellik gizleme, planlama varsayılanları).
- `PlanOptionsPresentationTests.testChangesPersistAcrossRelaunch` kayıtlı tercihlere bağımlı.
- CLAUDE.md 5.6 ağacında `Networking/openapi.yaml` satırı K-10 notuyla artık uyuşmuyor (bölüm 9 dışı; dokunulmadı).

**Sıradaki adım:** API-2 — telefonla giriş (OTP), `/me`, çıkış, hesap silme ve "oturum bitti" arayüzü.

---

## Adım 59 — Haritada plan: düğmeler kartın köşesinde; kaçınma testi bataryadan bağımsız

Tarih: 2026-12-12

**Ne yapıldı**
- Haritada plan'daki alt alta iki geniş düğme kaldırıldı (proje sahibinin kararı: UX açısından ağır). Şarj kartının
  sağ üst köşesinde iki simge düğme: ↻ "Alternatif istasyon bul", kırmızı ⊘ "Bu istasyondan kaçın" (dairesel zemin,
  dokunma alanı 44 pt; sağ üst, zaman çizelgesindeki ⋮ ile aynı yer). Kartın etiketi ve adları simgelere yer bırakır.
- Sayfa kısaldı: düğme alanı ve başlangıç/hedef kartlarındaki boş yer yok; `PlanMapModel.hasChargeStops` kaldırıldı.
- VoiceOver: kart tek öğe, iki simge kartın yanında ayrı düğmeler (etiketleri metinden).
- `StopEditPresentationTests`: fixture aracının bataryası açılış argümanıyla (`UserDefaults` argüman alanı, diske
  yazılmaz) %80'e sabitlendi. Önceki başarısızlık backend'le ilgili değildi: UI testleri her zaman fixture'la koşar ve
  sonuç simülatörde kayıtlı bataryaya bağlıydı.

**Dosyalar**
- Eklenen: `RoutePlanningFeature/Components/CardIconButton.swift`.
- Değişen: `PlanMapPage`, `PlanMapModel`, `Components/ChargeStopCard` (`headerTrailingInset`),
  `FeaturesTests/PlanMapModelTests`, `OnsarjUITests/StopEditPresentationTests`.

**Kararlar**
- Simgeler sol üst yerine sağ üstte: solda etiket ve marka adı var; sağ üst kart eylemlerinin uygulamadaki yeri (⋮).

**Doğrulama**
- `verify.sh quick` ✓ — `lint 0:02 · build 0:08 · tests(Features) 0:18 · toplam 0:28` (Features 158 test).
- `verify.sh ui StopEditPresentationTests/testPlanMapFromMenuAndButton StopEditPresentationTests/testReplaceUndoAndAvoid`
  (iOS 27) ✓ — `build 0:06 · ui 2:28 · toplam 2:34`. Simülatördeki kaçınma listesi test sonunda boş.
- iOS 18 denetimi yapılamadı (çalışma zamanı kurulu değil).

**Bilinen eksikler**
- Simgelerin metni yok; anlamları yalnızca simgeden ve VoiceOver etiketinden anlaşılıyor.
- "Hareketi azalt" açıkken şeridin açılış konumu denenmedi (Adım 58).

**Sıradaki adım:** Durağı düzenle 2. adım (sabitle, en az mola, şarj hedefi, yol yönü).

---

## Adım 58 — Haritada plan sayfası ve ⋮ menüsü (RoutePlanningFeature)

Tarih: 2026-12-12

**Ne yapıldı**
- Şarj kartındaki ⋮ artık doğrudan sayfa açmıyor; sistem menüsü iki seçenek sunuyor: "Haritada yakından incele" ve
  "Alternatif istasyon bul" (proje sahibinin kararı: ⋮'e basınca doğrudan haritaya geçmek yanıltıcıydı). Üçüncü
  seçenek ("Şarj hedefini ayarla") Durağı düzenle 2. adıma bırakıldı.
- Yeni "Haritada plan" sayfası (`PlanMapPage`, `PlanMapModel`): planın durakları yana kaydırılan kartlarda (şarj kartı
  `ChargeStopCard`, diğerleri `PlanPointCard`: ad, çıkış/varış saati, toplam süre-mesafe, batarya), sayfa göstergesi;
  şarj kartında "Alternatif istasyon bul" (birincil) ve "Bu istasyondan kaçın". Başlangıç/ara durak/hedef kartında
  düğmeler gizli ama yeri korunuyor (sayfa yüksekliği zıplamaz); planda şarj durağı yoksa yer ayrılmıyor.
- Plan sonucunun alt barı: solda içeriği kadar "Haritada gör" (ilk duraktan açar), kalan genişlikte vurgulu "Sürüş".
- Yığın: "Haritada plan" plan sonucunun üstüne itiliyor; "Alternatif istasyon bul" onun üstüne itiliyor (geri oku
  Haritada plan'a döner), menüden açılınca plan sonucunun üstüne. Değiştirme/kaçınmadan sonra plana dönülüyor. Haritada
  şarj durağına uzun basmak artık Haritada plan'ı o durakta açıyor; sayfa açıkken şarj durağına dokunmak kartı seçiyor.
- Harita (MapEngine): `MapRoutePlan.StopFocus` — Haritada plan açıkken diğer plan alternatifleri ve karşılaştırma
  balonları gizli, duraklar tam opak ve dokunmaya açık; seçili şarj durağı "Durağı düzenle"deki mevcut durak
  işaretiyle büyük çiziliyor (`StopEditLayer`). Durak sayfalarının ikisi de kapanınca kamera rotayı yeniden sığdırıyor;
  biri diğerine geçerken sığdırmıyor.
- "Durağı düzenle" sayfasının başlığı "Alternatif istasyonlar" oldu; kaçın düğmesi ve onay penceresi iki sayfada ortak
  (`AvoidStationButton`, `avoidStationConfirmation`). DesignSystem'e `SecondaryButton` (kart zemini, birincil butonla
  aynı yükseklik) ve `AppIcon.image` eklendi.

**Dosyalar**
- Eklenen: `RoutePlanningFeature/PlanMapPage.swift`, `PlanMapModel.swift`, `PlanMapModel+Map.swift`,
  `DestinationsView+StopPages.swift`, `Components/PlanPointCard.swift`, `Components/AvoidStationButton.swift`;
  `MapEngine/MapRoutePlan+StopFocus.swift`; `DesignSystem/Components/SecondaryButton.swift`;
  `FeaturesTests/PlanMapModelTests.swift`.
- Yeniden adlandırılan: `Components/StopCurrentCard.swift` → `Components/ChargeStopCard.swift` (etiket parametresi;
  erişilebilirlik eylemleri artık kullanan sayfada).
- Değişen: `DestinationsView` (yeni `.planMap` hedefi, durak sayfaları uzantıya taşındı), `PlanResultPage`,
  `PlanResultPreviews`, `Components/PlanStopRow` (⋮ → `Menu`, `StopMenu`), `Components/PlanTimelineView`,
  `StopEditPage`, `MapRoutePlan+Plans`; `MapEngine/MapRoutePlan`, `MapView+Route`, `Route/RoutePlanLayer`,
  `Route/StopEditLayer`; `DesignSystem/AppIcon` (`planMap` = `map`, `inspectStop` = `plus.magnifyingglass`, ikisi de
  iOS 13; `image`), `Components/PrimaryButton` (`ButtonMetrics`); `Localizable.xcstrings` (eklenen:
  `routePlanning.planMap.show|title|departure|arrival|position`, `routePlanning.stopMenu.inspect|alternatives`;
  değişen değer: `routePlanning.editStop.title` → "Alternatif istasyonlar", `routePlanning.editStop.options` →
  "Durak seçenekleri"); `OnsarjUITests/StopEditPresentationTests.swift`.

**Kararlar**
- ⋮ için sistem `Menu` kullanıldı (CLAUDE.md 2.9): tasarım özel görünüm istemiyor, iOS 27'de denendi. Menü öğesinin
  simgesi `Image` olmalı: `AppIcon` görünümü verilince SwiftUI öğeyi barındırılmış görünüm olarak çiziyor ve öğenin
  VoiceOver etiketi kayboluyordu (iOS 27'de ölçüldü) → `AppIcon.image`.
- Haritada plan'ın kart şeridi açılışta seçili karta, sayfa itme geçişi bitince (şeridin sol kenarı ekranın kenarına
  oturunca) kaydırılıyor: `scrollPosition`'ın ilk değeri, `onAppear` ve `task` geçiş sürerken kayboluyordu (iOS 27).
- `DestinationsView`'ın bazı durumları `private` değil: durak sayfaları 400 satır sınırı için ayrı dosyadaki uzantıda.

**Doğrulama**
- `verify.sh quick` ✓ — `lint 0:02 · build 0:05 · tests(Core) 0:06 · tests(Features) 0:23 · toplam 0:37`
  (Features'ta 5 yeni `PlanMapModelTests`; MapboxKit bir önceki koşuda ✓ 20 test).
- `verify.sh ui StopEditPresentationTests/testPlanMapFromMenuAndButton` (iOS 27) ✓ — `build 0:06 · ui 1:06 ·
  toplam 1:13`: menü, şarj kartında açılış, alternatiflere gidip geri dönüş, "Haritada gör" ile başlangıç kartı.
- `verify.sh ui StopEditPresentationTests/testReplaceUndoAndAvoid` ✗ — menüden Alternatif istasyonlar, değiştir ve geri
  al geçti; "Her zaman" kaçınmasından sonra fixture planı "Bu değişiklikle rota planlanamadı" döndü (simülatörde
  batarya %35 ve kaçınılan ağlar `net_esarj`, `net_charging_together`; ZES atlanınca menzil yetmiyor), "Geri al"
  beklenen yerde çıkmadı. Değişiklik planlamaya dokunmuyor; simülatör ayarlarına dokunulmadı.
- iOS 18 denetimi yapılamadı (çalışma zamanı kurulu değil). Fixture eklenmedi; Release denetimi gerekmedi.

**Bilinen eksikler**
- `testReplaceUndoAndAvoid` simülatör durumuna bağlı (batarya ve kaçınılan ağlar); test bu durumu kendisi kurmuyor.
- "Hareketi azalt" açıkken itme geçişi yatay kaymıyorsa şerit açılışta ilk kartta kalabilir (denenmedi).
- Başlangıç/hedef kartı seçiliyken düğmelerin ayrılmış yeri boş görünüyor.
- Haritada işarete dokunma ve uzun basma UI testiyle sınanmadı.

**Sıradaki adım:** Durağı düzenle 2. adım (sabitle, en az mola, şarj hedefi/çıkış yüzdesi — ⋮ menüsüne üçüncü
seçenek olarak, yol yönü).

---

## Adım 57 — Durağı düzenle: harita + kaydırmalı kartlar (yeniden tasarım)

Tarih: 2026-12-11

**Ne yapıldı**
- Sayfa içerik yüksekliğinde açılıyor (harita arkada dokunmaya açık): başlık, yatay kayan süzgeç çipleri, yana
  kaydırılan kart şeridi (kart şeritten `Spacing.lg` dar; sonraki kartın kenarı görünür, kartlar eşit yükseklikte),
  `PageIndicator` ve seçili karta göre düğme ("Bu istasyonu seç" / "Bu istasyondan kaçın"; açıklama kartında yok).
  Kaydırmak yalnızca seçer; plan yalnızca düğmeyle değişir.
- Kartlar: mevcut durak ("Mevcut durak", istasyon özeti, "Varış %27 · 25 dk. şarj"); alternatifler ("Alternatif N",
  süre farkı, özet, sapma/yön/konum); alternatif yoksa tek açıklama kartı (iskelet, hata + Tekrar dene, yakında yok,
  süzgeçle boş + Süzgeçleri temizle). VoiceOver: her kart tek öğe, düğme ayrı eylem.
- Model: `StopEditModel` kartları ve seçili kartı tutuyor; seçili alternatif süzgeçten çıkarsa ilk kart seçiliyor.
  Harita işaretleri ve odak aynı modelden (`StopEditModel+Map`); durum `DestinationsView`'da, sayfa açılırken kuruluyor.
- Harita (MapEngine): `MapRoutePlan.StopEdit` ve `StopEditLayer` (stil katmanı). Mevcut durak beyaz daire içinde yeşil
  halka ve şimşek, alternatifler kart numaralı daire; ikisinde de istasyon pini renkleriyle müsaitlik noktası; seçili
  işaret 1,35 kat büyür, çerçevesi yeşil. Düzenleme açıkken diğer plan alternatifleri ve karşılaştırma balonları
  gizli, durak noktaları ve balonlar %35 opak ve dokunmaya kapalı. İşarete dokunmak kartı seçer (şerit kayar).
- Kamera: `MapRoutePreview.Focus` isteğe bağlı `zoom` aldı; seçili istasyon `Focus.streetZoom` (16) ile alt sayfanın
  üstündeki alanın ortasına gelir. "Hareketi azalt" açıkken kamera ve programla kart kaydırması animasyonsuz. Sayfadan
  çıkınca katman boşalır ve kamera rotayı yeniden sığdırır.

**Dosyalar**
- Eklenen: `MapEngine/MapRoutePlan+StopEdit.swift`, `MapEngine/Route/StopEditLayer.swift`,
  `MapEngine/Route/StopEditMarkerView.swift`; `RoutePlanningFeature/StopEditModel+Map.swift`,
  `Components/StopCurrentCard.swift`, `Components/StopEditMessageCard.swift`.
- Yeniden yazılan: `StopEditPage.swift` (eski dikey liste silindi), `Components/StopAlternativeCard.swift` (artık düğme
  değil, şerit kartı), `OnsarjUITests/StopEditPresentationTests.swift`.
- Değişen: `MapRoutePlan`, `MapRoutePreview` (`Focus.zoom`, `streetZoom`), `MapView` (+Route), `RoutePlanLayer`
  (sönükleştirme); `StopEditModel`, `StopEdit+Presentation` (kart parçaları, VoiceOver süre etkisi), `DestinationsView`
  (durum, kademe, harita), `MapRoutePlan+Plans`; `Localizable.xcstrings` (eklenen: `routePlanning.editStop.currentStop`,
  `currentSummary`, `select`, `alternativeNumber`, `alternativePosition`, `delta.adds|saves|none`; silinen:
  `instead`, `tripDelta`, `arrival`); `StopEditTests`.

**Kararlar**
- Kamera yakınlığı `MapRoutePreview.Focus.streetZoom = 16`: 37° enlemde ~2,4 m/pt; 30 m'lik çift yönlü yol ~12 pt,
  yolun iki yönü ve kenardaki tesis ayrı görülür; konum izleme yakınlığından (15) bir düzey yakın.
- Düğme alanı iki düğmenin gizli kopyasıyla yer tutuyor; kart değişince sayfa yüksekliği zıplamaz.
- Yeni ortak bileşen eklenmedi; kartlar ve işaretler özellik/MapEngine içinde.

**Doğrulama**
- `verify.sh quick` ✓ — `lint 0:02 · build 0:09 · tests(Core) 0:04 · tests(Features) 0:13 · tests(MapboxKit) 0:10 ·
  toplam 0:40` (Features 154 test).
- `verify.sh ui StopEditPresentationTests/testReplaceUndoAndAvoid` (iOS 27) ✓ — `build 0:05 · ui 1:41 · toplam 1:46`.
  Koyu tema görüntüleri `testEditPageAppearance` ile ✓ `toplam 1:28`.
- iOS 18 denetimi yapılamadı (çalışma zamanı kurulu değil). Fixture eklenmedi; Release denetimi gerekmedi.

**Bilinen eksikler**
- Süzgeç değişince kartların yüksekliği (en uzun kart) ve dolayısıyla sayfa yüksekliği değişebilir.
- Fixture istasyonları rotaya 30 km'ye kadar uzak; sokak düzeyinde seçili alternatifin yanında rota çizgisi
  görünmeyebilir (gerçek veride istasyonlar yol kenarında olacak).
- Haritada işarete dokunma ve uzun basma UI testiyle sınanmadı; cihazda denenecek.

**Sıradaki adım:** Durağı düzenle 2. adım (sabitle, en az mola, çıkış yüzdesi, yol yönü).

---

## Adım 56 — Durağı düzenle, 1. adım: Değiştir, Kaçın, Geri al (RoutePlanningFeature)

Tarih: 2026-12-10

**Ne yapıldı**
- Domain: plan isteğine durak kısıtları (`RoutePlanRequest.constraints`: değiştirilen duraklar, kaçınılan, sabitlenen
  istasyonlar, en az mola, çıkış yüzdesi, yalnızca yol yönü), kalıcı kaçınma (`RoutePreferences.avoidedStationIDs`),
  `StopAlternative` ve `RoutePlanning.alternatives(for:in:request:)`. Değiştirme zinciri tek kayda iner.
- Services: kısıt ve alternatif DTO'ları ve eşlemeleri; eski tercih kayıtları (alan yok) boş listeyle okunur. Fixture
  plan tüm kısıtlara uyar; alternatifler önceki ve sonraki şarj durağı arasındaki yakın istasyonlardan, her aday
  yeniden planlanarak (ulaşılamayan dönmez) hesaplanır, en çok 8. Yol kenarına 27 fixture istasyonu (`st_063`–`st_089`)
  eklendi; yalnızca alternatif olur, mevcut planlar değişmedi.
- Arayüz: şarj kartlarında varış saatinin yanında ⋮ (44 pt dokunma alanı, kart dokunuşu korunur); haritada şarj
  durağına uzun basma (`LongPressInteraction`) aynı sayfayı açar. "Durağı düzenle": mevcut durak, "Bunun yerine" çoklu
  süzgeç çipleri (Yemek, Kafe, WC, Hızlı ≥150 kW, Yol yönünde), alternatif kartları (ortak istasyon özet satırı, +/−
  dk., azalma yeşil, sapma/yön/konum satırı), iskelet, hata + "Tekrar dene", süzgeçle boş + "Süzgeçleri temizle",
  kırmızı simgeli "Bu istasyondan kaçın" ve onay seçenekleri (Yalnızca bu yolculukta / Her zaman / Vazgeç).
- Şerit: Garaj'ın `NoticeBanner`'ı `DesignSystem`'e taşındı ve genelleşti (isteğe bağlı eylem, VoiceOver açıkken
  kendiliğinden kapanmaz ve X gösterir); Garaj aynı görünümle `GarageNotice` üzerinden kullanır. Plan sonucunda
  Sürüş'ün üstünde "ZES yerine Trugo · +4 dk. · varış %19 → %22" + "Geri al" (6 sn). Geri al önceki kısıtları ve
  bellekteki planı istek atmadan getirir; "Her zaman" kaçınmasını tercihlerden de çıkarır.
- Şarj ağları sayfasında "Kaçınılan istasyonlar" bölümü (ad, ağ, X); boşken gizli. Adlar istasyon detayından çözülür
  (`StationRepository`), çözülemezse "Bilinmeyen istasyon".

**Dosyalar**
- Eklenen: `Domain/.../Models/RoutePlanConstraints.swift`, `StopAlternative.swift`;
  `Domain/Tests/DomainTests/RoutePlanConstraintsTests.swift`;
  `Services/.../RoutePlanningService/DTO/RoutePlanConstraintsDTO.swift`, `StopAlternativesDTOs.swift`;
  `.../Fixtures/FixtureRoutePlanBackend+Constraints.swift`, `FixtureRoutePlanBackend+Alternatives.swift`,
  `FixtureRoadsideChargersJSON.swift`; `StationService/Fixtures/FixtureRoadsideStationJSON.swift`,
  `FixtureRoadsideStationDetailJSON.swift`, `FixtureCoastalStationDetailJSON.swift`;
  `Services/Tests/ServicesTests/RoutePlanConstraintsFixtureTests.swift`;
  `Core/Sources/DesignSystem/Components/NoticeBanner.swift`; `GarageFeature/Components/GarageNotice.swift`;
  `RoutePlanningFeature/StopEditModel.swift`, `StopEditPage.swift`, `StopEdit+Presentation.swift`,
  `Components/StopAlternativeCard.swift`; `Features/Tests/FeaturesTests/StopEditTests.swift`, `PlanTestSources.swift`;
  `OnsarjUITests/StopEditPresentationTests.swift`.
- Silinen: `GarageFeature/Components/NoticeBanner.swift`.
- Değişen: `RoutePlanRequest`, `RoutePreferences`, `RoutePlanning`; `RoutePlanRequestDTO`, `RoutePreferencesDTO`,
  `RoutePlanMapper`; `FixtureRoutePlanBackend(+Routes)`, `FixtureRoutePlanCalculator`, `FixtureRoutePlanReplay`,
  `FixtureRoutePlanner`, `FixtureRoutePlanChargersJSON`; `FixtureStationJSON`, `FixtureStationDetailJSON`,
  `FixtureStationRepository`; `AppIcon` (`.stopOptions`, `.replaceStop`, `.avoidStation`, `.undo`, `.detour`,
  `.roadSide`); `Localizable.xcstrings` (`routePlanning.editStop.*`, `networks.avoidedStations*`,
  `networks.unknownStation`); `MapEngine` (`MapRoutePlan`, `MapView+Route`, `RoutePlanLayer`: uzun basma);
  `PlanResultModel`, `PlanResultPage`, `PlanStopRow`, `PlanTimelineView`, `DestinationsView`, `DestinationsSources`,
  `RoutePreferencesModel`, `RoutePreferencesHostedFlow`, `PlanOptionsView`, `ChargingNetworksView`, `NetworkRow`,
  `MapRoutePlan+Plans`, önizleme kaynakları; `App/Composition/AppDependencies.swift` (`UnavailableRoutePlanner`),
  `App/RootView.swift`, `App/Navigation/RouteSheet.swift`, `SettingsSheet.swift`; testler (`PlanResultModelTests`,
  `RoutePreferencesModelTests`, `RoutePreferencesStoreTests`, `RoutePlanFixtureTests`, istasyon sayıları);
  `Docs/Backend/routes.md`, `stations.md`, `route-preferences.md`.

**Kararlar**
- Şerit ortak bileşen oldu (proje sahibinin kararı): `DesignSystem/Components/NoticeBanner`.
- Alternatif uç noktası `GET /routes/plans/{planId}/stops/{stopIndex}/alternatives`; planın backend'de kimliğiyle kısa
  süre saklanmasını ve küresel tekil `planId`'yi gerektirir (yedek biçim `routes.md`'de). `roadSide` ve
  `tripDeltaMinutes` backend hesabıdır.
- Varsayım: düzenlemeyle plan alınamazsa önceki plan ve kısıtlar kalır, şerit "Bu değişiklikle rota planlanamadı"
  der (geri al yok). Geri al tek düzeylidir ve yalnızca şerit görünürken vardır.
- Şeritteki süre farkı, değiştirmede seçilen kartın farkıdır (kartla tutarlı, sapma dahil); kaçınmada iki planın farkı.
- Taslak (noktalar) değişince kısıtlar sıfırlanır; kalıcı kaçınma tercihlerde kalır.

**Doğrulama**
- `verify.sh quick` ✓ — `lint 0:02 · build 0:07 · tests(Core) 0:05 · tests(Domain) 0:01 · tests(Features) 0:14 ·
  tests(MapboxKit) 0:13 · tests(Services) 0:02 · toplam 0:44` (Domain 69, Services 132, Features 150 test).
- `verify.sh ui StopEditPresentationTests/testReplaceUndoAndAvoid` (iOS 27, iPhone 17) ✓ — `build 0:04 · ui 1:04 ·
  toplam 1:09`. Bir önceki koşu simülatör yeniden başlatıldıktan hemen sonra arama alanında "klavye odağı yok" ile
  düştü; kod değişmeden tekrar koşuda geçti. Koyu tema görüntüsü `testEditPageAppearance` ile (simülatör koyu temada
  yeniden başlatılarak) alındı, ✓ `toplam 1:29`.
- Release fixture denetimi (`xcodebuild build -configuration Release`, genel iOS simülatörü, 138 sn ✓): ikilide
  `FixtureRoadside*`, `FixtureCoastalStationDetailJSON`, `roadsideChargersJSON`, `PreviewStopAlternatives`,
  `PreviewStationRepository` ve yeni istasyon adları 0; `UnavailableRoutePlanner` ve `StopEditPage` mevcut.
- iOS 18 denetimi yapılamadı: makinede iOS 18 çalışma zamanı yok (yalnızca iOS 27).

**Bilinen eksikler**
- Haritada uzun basma UI testiyle sınanmadı (Mapbox katmanındaki noktaya test dokunuşu güvenilir değil); cihazda
  denenecek.
- İlk durak kalkışa yakın ve batarya düşükse fixture'da alternatif sayısı 3–4 (ör. %20 ile Antalya → Aksu);
  iç duraklarda 3–8. Kıyı yolundaki istasyonlar da 30 km içinde kaldığı için büyük farkla listelenebilir.
- Sabitleme, en az mola, çıkış yüzdesi ve yalnızca yol yönü modelde, istekte ve fixture'da var; ekranları 2. adımda.
- SE / Pro Max × xxxLarge matrisi önizlemelerle sağlanır (`StopEditPagePreviews`); simülatörde ayrıca bakılmadı.

**Sıradaki adım:** Durağı düzenle 2. adım (sabitle, en az mola, çıkış yüzdesi, yol yönü).

---

## Adım 55 — Gerçek arama: Mapbox Search Box ve istasyon araması (K-29)

**Tarih:** 2026-12-10

**Ne yapıldı**
- Search Box belgesi, fiyat sayfası ve Mapbox Product Terms (2026-10-20) doğrulandı: oturum (suggest dizisi + bir
  retrieve; 180 sn sessizlik veya 50 öneride kendiliğinden biter; nasıl biterse bitsin tek oturum), ücretsiz kota
  ayda 500 oturum, saniyede 10 istek, sonuçlar geçici (1.9(v), 2.7.2: önbellek ve saklama yok). Proje sahibi K-29'u
  buna göre yazdı; CLAUDE.md 9.1'e işlendi.
- `SearchEngine/MapboxPlaceSearch`: `/suggest` ve `/retrieve` `URLSession` ile; oturum belirteci sayfa açılınca,
  retrieve'den sonra, 180 sn ve 50 öneride yenilenir; dil yerel ayardan, konum varsa `proximity`, ülke sınırı yok;
  kategori/marka önerileri dışarıda; önbellek yok; hatalar `PlaceSearchError`.
- Domain: `PlaceSuggestion`, `PlaceSearchError`, `SearchHistoryEntry`, `PlaceSearching`, `SearchHistoryStoring`;
  `StationRepository.searchStations(matching:limit:)`. Fixture istasyon araması ve `GET /stations/search` önerisi.
- Arama sayfası: istasyonlar (en çok 3) ve yerler birlikte, biri hata verirse diğeri; 300 ms bekleme (önceden yoktu);
  yer çözülürken satırda ilerleme göstergesi, olmazsa "Yer alınamadı" uyarısı; geçmişte yalnızca istasyonlar
  (`UserDefaultsSearchHistoryStore`), dokununca `stationDetail` ile yeniden çözülür, sola kaydırıp silme depoya yazar.
- `SearchDesignFixtures` silindi. Debug'da `-onsarjPlaceSearch fixture` → `FixturePlaceSearch`; arama kullanan UI
  testleri buna geçti; satır başlığı artık "Ad, alt başlık" ("Gaziantep, Türkiye").

**Dosyalar**
- Eklenen: `Domain/.../Models/{PlaceSuggestion,PlaceSearchError,SearchHistoryEntry}.swift`,
  `Domain/.../Protocols/{PlaceSearching,SearchHistoryStoring}.swift`;
  `MapboxKit/Sources/SearchEngine/{MapboxPlaceSearch,SearchBoxResponseMapper}.swift`;
  `Services/Sources/PlaceService/{UserDefaultsSearchHistoryStore,Fixtures/FixturePlaceSearch}.swift`,
  `Services/Sources/StationService/Fixtures/FixtureStationRepository+Search.swift`;
  `Features/Sources/SearchFeature/{SearchSources,SearchResults}.swift`, `Components/PreviewSearchSources.swift`;
  testler `MapboxKitTests/MapboxPlaceSearchTests.swift`, `ServicesTests/SearchSourcesTests.swift`.
- Silinen: `App/Composition/SearchDesignFixtures.swift`, `SearchEngine/SearchEngine.swift` ve
  `PlaceService/PlaceService.swift` (yer tutucular).
- Değişen: `Domain/.../Protocols/StationRepository.swift`; `SearchFeature/{SearchModel,SearchRow,SearchView}.swift`,
  `Components/SearchRowView.swift`; `StationRepository` uygulamaları (testler, önizlemeler, `NoStationsRepository`);
  `App/Composition/AppDependencies.swift`, `App/RootView.swift`, `App/Navigation/RouteSheet.swift`;
  `MapboxKitTests/MapboxRouteEstimatorTests.swift` (sahte ağ yola göre yanıt); `FeaturesTests/SearchModelTests.swift`;
  UI testleri `Search`, `RouteDestinations`, `RoutePlan`, `MapStyle`; `Localizable.xcstrings`
  (`search.resolveFailed.*`); `Docs/Backend/stations.md`; `CLAUDE.md` (K-29).
- Proje sahibi Xcode'da Onsarj hedefine `PlaceService` ve `SearchEngine` ürünlerini ekledi.

**Kararlar**
- K-29 (proje sahibi): Search Box sonuçları önbelleğe alınmaz, saklanmaz; geçmişte yalnızca istasyonlar.
- İstasyon başlığı "Ağ • Ad"; ad ağı zaten içeriyorsa yalnızca ad.
- `limit=8`; `types` kategori ve marka dışında hepsi (onlar `/category` ister).

**Doğrulama**
- `verify.sh quick`: `lint 0:02 · build 0:10 · tests(Core) 0:03 · tests(Domain) 0:01 · tests(Features) 0:09 ·
  tests(MapboxKit) 0:07 · tests(Services) 0:01 · toplam 0:33`.
- `verify.sh ui SearchPresentationTests` (iOS 27, yeni `testResultOpensDestinations` dahil): `build 0:07 · ui 0:54 ·
  toplam 1:02`. `RouteDestinationsPresentationTests/testSearchStopReorderReverseRemoveAndBack`: `toplam 1:01`.
- Elle, gerçek ağ (geçici UI testiyle, sonra silindi): "İzmir", "Migros Konyaaltı", "Lara Caddesi 112",
  "Trugo Muratpaşa Lara" → Hedefler, tahmini rota çizildi.

**Bilinen eksikler**
- "Ara" hâlâ bir şey yapmıyor (sonuç listesi ekranı ayrı görev).
- Adres önerilerinde Search Box `place_formatted` sokak adını yineleyebiliyor ("Lara Caddesi, Şirinyalı, Lara
  Caddesi 112, …").
- K-29 açıkları: Mapbox'tan yer geçmişi için yazılı doğrulama; 500 oturum/ay kotası ve mimari yayından önce.
- `RoutePlan`, `MapStyle` UI testleri ve iOS 18 denetimi bu görevde koşulmadı (yalnızca argüman ve başlık değişti).

**Sıradaki adım**
- Sonuç listesi ekranı ("Ara"); kayıtlı yerler.

---

## Adım 54 — Durak listesi sadeleşti: zaman çizgisi ve beyaz kartlar

**Tarih:** 2026-12-10

**Ne yapıldı**
- Proje sahibi durak listesini karmaşık buldu. Kartlar kalktı: solda duraklar dikey çizgiyle bağlı noktalar
  (`PlanTimelineRail`), bacak süresi ve mesafesi çizginin yanında; sağda her durak beyaz bir kartta (`PlanStopRow`,
  `backgroundCard`, `Radius.card`).
- Şarj durağı: ağın adı (marka), sağda varış saati; hız şimşekleri ve güç; şarj simgesiyle renksiz "%17 – %95 · 21 dk"
  (`rota-duraklar-referans-1.jpg` gibi); sol altta olanak simgeleri (en çok 3). İstasyon adı, müsaitlik ve puan
  listeden kalktı (istasyon detayında duruyor; VoiceOver metninde istasyon adı var).
- Ara durak ve hedef: ad, varış saati, "X (Y km) başlangıçtan" satırı (proje sahibi kalsın dedi), varış yüzdesi.
  Başlangıç: ad, çıkış saati, çıkış yüzdesi.
- Gün yazıları kalktı: "Gün N" ayracı ve bacaktaki "· Gün N" eki (`PlanTimeline` artık takvim almıyor).
- Kullanılmayan metinler ve yardımcılar silindi (oran, soket, puan, müsaitlik rengi, gün metinleri);
  `routePlanning.timeline.chargeSummary` "%1$@ – %2$@ · %3$@" oldu;
  VoiceOver için `routePlanning.timeline.departure` eklendi.

**Dosyalar**
- Eklenen: `RoutePlanningFeature/Components/{PlanStopRow,PlanTimelineRail}.swift`.
- Silinen: `RoutePlanningFeature/Components/PlanStopCard.swift`.
- Değişen: `RoutePlanningFeature/{PlanTimeline,PlanTimeline+Presentation}.swift`,
  `Components/PlanTimelineView.swift`; `Localization/Resources/Localizable.xcstrings`;
  `Features/Tests/FeaturesTests/PlanTimelineTests.swift`; `OnsarjUITests/RoutePlanPresentationTests.swift`;
  `Domain/Sources/OnsarjDomain/Models/RoutePlan.swift`, `Domain/Tests/DomainTests/RoutePlanTests.swift`,
  `Services/Tests/ServicesTests/RoutePlanFixtureTests.swift`.

**Kararlar**
- Proje sahibi (2026-12-10): şarjda marka, hız, şarj süresi, varış – çıkış yüzdesi (renksiz, şarj simgeli); gün
  yazısı yok; ara durakta başlangıçtan toplam satırı kalır; her durak beyaz kartta; olanak simgeleri kartın sol altında.
- Varsayım: "kaç dakikada olacağı" = oraya varış süresi; çizginin yanındaki bacak süresi ve sağdaki varış saati
  karşılar. Başlangıçtan geçen süre istenirse eklenir.
- Çizgi rengi haritadaki planlı rotanın rengi (`routePlanned`); şarj işareti haritadaki gibi yeşil daire içinde
  şimşek. Yeni token yok.

- Domain: `RoutePlan.dayIndex(of:calendar:)` yalnızca gün sırasını hesaplıyordu ve artık kullanılmıyordu; proje
  sahibinin onayıyla silindi (Domain testleri de). Fixture testleri gece yarısı geçişini takvimle doğrudan denetliyor.

**Doğrulama**
- `verify.sh quick` (Domain değişikliği sonrası): `lint 0:02 · build 0:08 · tests(Domain) 0:04 · tests(Services) 0:05 ·
  toplam 0:20` (Domain 66, Services 116 test geçti).
- `verify.sh quick`: `lint 0:01 · build 0:05 · tests(Core) 0:03 · tests(Features) 0:15 · toplam 0:26` (Core 41,
  Features 30 test geçti).
- `verify.sh ui RoutePlanPresentationTests/testStopTimeline` (iOS 27): `build 0:10 · ui 1:19 · toplam 1:30`.

**Bilinen eksikler**
- Koyu tema bu adımda simülatörde denetlenmedi (önizlemede "Duraklar" senaryosu).

**Sıradaki adım**
- Seçilen tahmini rotanın plana aktarılması; durak seçenekleri; navigasyon.

---

## Adım 53 — Hedefler'de alternatif tahmini rotalar; iki basamaklı saat; yakındaki istasyonlarda sayfa gizleme

**Tarih:** 2026-12-10

**Ne yapıldı**
- **Directions kuralları doğrulandı (2.9):** `alternatives=true` en çok iki alternatif verir, her zaman gelmez;
  `routes` öneri sırasıyla, ilki birincil. Belgede nokta sayısı kısıtı yok; ölçümde ara noktalı istekte de
  alternatif geldi. Ücret istek başına, alternatif ek istek sayılmıyor. Kaynaklar `Docs/Backend/routes.md`'de.
- **Domain:** `RouteEstimateSet` (birincil + en çok 2 alternatif); `RouteEstimating.estimate` artık bunu döner.
  Mapbox eşlemesi tüm rotaları alır (geçersiz alternatif atlanır); fixture yanıtına `alternatives` alanı ve iki
  deterministik alternatif eklendi. Plan fixture'ı bacaklarda yalnızca birincili kullanır.
- **Harita:** `MapRouteEstimates` ve `RouteAlternativesLayer`: seçili olmayan rotalar `routeEstimate` renginde,
  çerçevesiz, ince ve %60 opak; fark balonu rotanın diğer rotalardan en uzak noktasında. Çizgiye/balona dokununca
  seçilir; kamera tüm rotaları sığdırır, seçim kamerayı oynatmaz. VoiceOver için her alternatif balon noktasında bir
  düğme. Üç rota katmanının ortak parçaları `RouteLayerSupport`'a alındı.
- **Hedefler:** seçili rotanın özeti nokta listesinin üstünde tek satır (`DestinationsModel.estimateSummary`).
  Seçim plana aktarılmaz.
- **Düzeltmeler:** plan ekranlarındaki saat iki basamaklı (`PlanTimelineText.time`, "00:30", İngilizcede "08:05 AM");
  yakındaki istasyonlar listesi açıkken de ana sayfanın alt sayfası ve yüzen düğmeleri gizli.

**Dosyalar**
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/RouteEstimateSet.swift`,
  `Packages/MapboxKit/Sources/MapEngine/MapRouteEstimates.swift`,
  `Packages/MapboxKit/Sources/MapEngine/Route/{RouteAlternativesLayer,RouteLayerSupport}.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/EstimateFormat.swift`.
- Değişen: `Domain/.../Protocols/RouteEstimating.swift`; `MapEngine/Directions/{MapboxRouteEstimator,
  DirectionsResponseMapper,RouteEstimateCache}.swift`, `MapEngine/{MapRoutePreview,MapView,MapView+Route}.swift`,
  `MapEngine/Route/{RouteLayer,RoutePlanLayer}.swift`; `RoutePlanningService/DTO/{RouteEstimateDTOs,
  RouteEstimateMapper}.swift`, `Fixtures/{FixtureRouteBackend,FixtureRouteEstimator,FixtureRoutePlanner}.swift`;
  `RoutePlanningFeature/{DestinationsModel,DestinationsPage,DestinationsView,PlanFormat,PlanTimeline+Presentation}.swift`,
  `Components/PreviewRoutePlanningSources.swift`; `Localization/Resources/Localizable.xcstrings`;
  `App/Navigation/AppRouter.swift`; testler `MapboxRouteEstimatorTests`, `RouteEstimateTests`,
  `RoutePlanFixtureTests`, `DestinationsModelTests`, `PlanTimelineTests`, `OnsarjTests/AppRouterTests`,
  `OnsarjUITests/RouteDestinationsPresentationTests`; `Docs/Backend/routes.md`.

**Kararlar**
- Model: `RouteEstimateSet` (birincil ayrı, alternatifler dizi); dizi yerine seçildi, "ilki birincil" kuralı tipte.
- Seçili olmayan alternatifin açık rengi yeni token değil: `routeEstimate` + katman opaklığı 0,6 ve ince çizgi.
- Fark metni süre ve mesafeyi ayrı işaretler ("−4 dk. · +3 km"); değerler tam dakika/km'ye yuvarlanıp çıkarılır.
- Balon orta nokta yerine rotanın diğer rotalardan en uzak noktasında: ortadaki noktalar çakışıp balonu gizliyordu.
- **Açık:** seçilen tahmini rotanın plana aktarılması (backend sözleşmesi).

**Doğrulama**
- `verify.sh quick`: `lint 0:01 · build 3:27 · tests(Core) 0:07 · tests(Domain) 0:07 · tests(Features) 3:57 ·
  tests(MapboxKit) 0:20 · tests(Services) 0:06 · toplam 8:06` (Core 41, Domain 69, Features 32, MapboxKit 20, Services 116).
- `verify.sh ui RouteDestinationsPresentationTests/testEstimateAlternatives` (iOS 27, fixture): `build 0:06 · ui 0:34 ·
  toplam 0:40`. Plan katmanı yeniden düzenlendiği için `RoutePlanPresentationTests/testPlanAlternativesAndBack`
  de koşuldu: `build 0:04 · ui 0:45 · toplam 0:50`.
- Elle, gerçek ağ (aynı test, fixture argümanı olmadan): Antalya → Gaziantep birincil 831 km / 11 sa. 16 dk. (Konya
  üzerinden), alternatif 758 km / 12 sa. 53 dk. (kıyı yolu); seçim değişti.
- `AppRouterTests`: 8/8 geçti (yeni `nearbyStationsHideHomeSheet` dahil).
- iOS 18: makinede iOS 18 çalışma zamanı yok; denetlenmedi.

**Bilinen eksikler**
- Hedefler'de istasyon pinleri haritada kalıyor; pin bir balonun kenarını örtebiliyor (gerçek ağ görüntüsünde).
- Çakışan iki balondan biri Mapbox yerleşim kuralıyla gizlenebilir; çizgi dokunulabilir kalır.
- Seçilen rota plana aktarılmıyor.

**Sıradaki adım**
- Seçilen rotanın plana aktarılması için backend sözleşmesi; durak seçenekleri (⋮), navigasyon.

---

## Adım 52 — Durak zaman çizelgesi (R3) ve ortak istasyon eşlemesi

**Tarih:** 2026-12-10

**Ne yapıldı**
- **`StationDTO` hedefi** (proje sahibinin onayıyla, `Packages/Services/Package.swift`): `StationDTO`, `CoordinateDTO`,
  `ChargingNetworkDTO` ve eşlemeleri (`StationMapper`, `ChargingNetworkMapper`) `package` erişimiyle buraya taşındı.
  Bağımlılıkları `OnsarjDomain` ve `OnsarjCore` (`MediaURL` için; onaylı değişikliğe proje sahibi ekledi). Ürün
  tanımlanmadı. `PlanStationDTO` ve plan eşlemesindeki ikinci istasyon eşlemesi silindi; plan yanıtındaki istasyon
  `StationMapper`'dan geçer.
- **İstasyon detayı açıkken** ana sayfanın alt sayfası ve yüzen düğmeleri gizlenir (`AppRouter.hidesHomeSheet`).
  Plan içinden açılan istasyon detayındaki ikinci (sistem) geri oku kaldırıldı (`RouteSheet`, `.hidesNavigationBar()`;
  R2'den kalma hata).
- **Durak listesi:** plan sonucu sayfasına büyük kademe eklendi (`PlanResultPage.isExpanded`). Hesap `PlanTimeline`'da
  (bacak satırı, "· Gün N" eki, gün ayracı, ara durakta başlangıçtan ve hedefte önceki ara duraktan toplam süre ve
  km); görünüm `PlanTimelineView` + `PlanStopCard`. Kart başına tek VoiceOver öğesi, bacak satırı ayrı öğe. İstasyon
  detayından dönünce sayfa aynı kademede kalır.
- **Ortak bileşen:** istasyon özet satırı DesignSystem'e taşındı (`StationSummaryRow`, `ChargingPowerLabel`,
  `AvailabilityLabel`, `AmenityIcons`; Domain bilmez, metin/renk/simge çağırandan). İstasyon detayı, yakındaki
  istasyonlar ve plan kartı aynı parçaları kullanır. Domain → görünüm eşlemeleri (müsaitlik rengi, olanak simgesi, hız
  adı) proje sahibinin seçimiyle iki özellikte ayrı.
- **Harita odağı:** `MapRoutePreview.Focus`; kamera yakınlaşmayı değiştirmeden noktayı kapanmayan alanın ortasına getirir
  (Merkatör hesabı; Mapbox'ın tek noktalı `camera(for:)` hesabı dolguyu yok sayıyordu).
- Plan fixture'ına `evening` senaryosu (kalkış 18:00): UI testinde "Gün 2" saatten bağımsız görünür. `AppIcon.planBattery`
  (`battery.50`, iOS 13). Metinler `routePlanning.timeline.*` (tr/en).

**Dosyalar**
- Eklenen: `Packages/Services/Sources/StationDTO/{StationDTO,ChargingNetworkDTO,StationMapper,ChargingNetworkMapper}.swift`
  (StationService/DTO'dan taşındı), `Packages/Core/Sources/DesignSystem/Components/StationSummaryRow.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/{PlanTimeline,PlanTimeline+Presentation}.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/Components/{PlanStopCard,PlanTimelineView}.swift`,
  `Packages/Features/Sources/StationDetailFeature/Components/StationSummaryRow+Station.swift` (eski
  `StationSummaryRow.swift`'in yerine), `Packages/Features/Tests/FeaturesTests/PlanTimelineTests.swift`.
- Değişen: `Packages/Services/Package.swift`; StationService DTO/fixture dosyalarında `import StationDTO`;
  `RoutePlanningService/DTO/{RoutePlanDTOs,RoutePlanMapper}.swift`,
  `Fixtures/{FixtureRoutePlanBackend+Routes,FixtureRoutePlanBackend+Response,FixtureRoutePlanScenario,FixtureRoutePlanner}.swift`;
  `DesignSystem/AppIcon.swift`; `Localization/Resources/Localizable.xcstrings`;
  `StationDetailFeature/{StationDetailView,Components/StationListCard,Components/StationDetailMetrics}.swift`;
  `RoutePlanningFeature/{DestinationsView,PlanResultPage,PlanResultPreviews,Components/PreviewPlanSources}.swift`;
  `MapEngine/{MapRoutePreview,MapView+Route,MapView+Stations}.swift`; `App/Navigation/{AppRouter,RouteSheet}.swift`,
  `App/RootView.swift`; testler `OnsarjTests/AppRouterTests.swift`, `OnsarjUITests/RoutePlanPresentationTests.swift`,
  `ServicesTests/{RoutePlanFixtureTests,StationRepositoryTests,NearbyStationsTests,ChargingNetworkCatalogTests}.swift`;
  `Docs/Backend/{routes,stations}.md`.

**Kararlar**
- `StationDTO` hedefi `OnsarjCore`'a da bağlı (proje sahibi, 2026-12-10).
- Ortak özet satırı Domain'siz DesignSystem bileşeni; küçük Domain → görünüm eşlemeleri özelliklerde ayrı (proje sahibi).
- Başlangıç kartının simgesi Hedefler listesindeki gibi: konumsa konum simgesi, yer/istasyonsa iğne.
- Hedef kartındaki ikincil satır önceki ara duraktan "… Karaman konumundan" biçiminde (Türkçe ek uyumu gerekmesin diye).
- İstasyon detayı açıkken gizleme yalnızca detayda; yakındaki istasyonlar listesi açıkken ana sayfa sayfası görünür kalır.

**Doğrulama**
- `verify.sh quick`: `lint 0:02 · build 0:05 · tests(Features) 0:15 · tests(MapboxKit) 0:09 · tests(Services) 0:02 ·
  toplam 0:33` (önceki koşuda Core 41, Features 33, MapboxKit 18, Services 113 test; son koşuda yeni testler Features 7,
  Services 114).
- `verify.sh ui RoutePlanPresentationTests/testStopTimeline` (iOS 27, fixture tahminci): `build 0:07 · ui 1:12 · toplam
  1:19`; koyu temada `build 0:10 · ui 1:46 · toplam 1:59`. Sınıfın tamamı: `build 0:17 · ui 2:55 · toplam 3:18`.
- `AppRouterTests` (uygulama birim testi, `xcodebuild test-without-building`): 6/6 geçti.
- iOS 18: makinede iOS 18 çalışma zamanı kurulu değil; kural gereği indirilmedi, denetim yapılmadı.

**Bilinen eksikler**
- ⋮ durak menüsü, "Rota üzerindeki şarj cihazları" ve "Alternatifler" çipleri bilerek yok.
- Saat sistemin kısa biçimiyle ("0:30"); Türkçede baştaki sıfır sistem ayarına bağlı.
- SE / Pro Max × yazı boyutu matrisi önizlemede ("Duraklar" senaryosu); simülatörde yalnızca iPhone 17.

**Sıradaki adım**
- Durak seçenekleri (⋮), "Sürüş" ile navigasyon, oylar.

---

## Adım 51 — Gerçek yollar: Mapbox Directions (K-28) ve R2 düzeltmeleri

**Tarih:** 2026-12-09

**Ne yapıldı**
- `MapboxRouteEstimator` (MapEngine): Directions REST API'yi `URLSession` ile çağırıyor. Profil `mapbox/driving`,
  `geometries=geojson`, `overview=full`, `alternatives=false`, `steps=false`. Sınır 2–25 nokta (fazlası istek atılmadan
  `tooManyPoints`), zaman aşımı `requestTimeout = 10` sn, son 20 sonuç bellek önbelleğinde (`RouteEstimateCache`, LRU;
  hata saklanmaz). Mesafe m → km, süre sn → dk (`DirectionsResponseMapper`). Kaynak:
  https://docs.mapbox.com/api/navigation/directions/ ve https://www.mapbox.com/pricing.
- `RouteEstimateError`'a `tooManyPoints`, `offline`, `timedOut`, `unauthorized` (401/403), `rateLimited` (429) eklendi
  (Domain; görev metni izin verdi). Hiçbiri ekranda hata göstermez: çizgi çizilmez, Plan düğmesi çalışır.
- Kompozisyon: ön rota Debug ve Release'de Directions'tan; belirteç `MBXAccessToken`'dan okunuyor (koda yazılmadı,
  `sk.` belirteci kullanılmıyor). Debug'da `-onsarjRouteEstimator fixture` fixture'ı seçer; iki rota UI testi bununla
  koşar. `UnavailableRouteEstimator` silindi.
- Plan fixture'ı (`#if DEBUG`): `FixtureRoutePlanner` `RouteEstimating` alıyor. Duraklar seçilince her bacak bir kez
  (eşzamanlı) isteniyor; `FixtureRoutePlanReplay` aynı durak ve şarj hedefleriyle mesafe, süre, yüzde ve şarj sürelerini
  gerçek bacaklardan yeniden hesaplıyor, çizgi bacakların çizgisi. Bacak alınamazsa o plan hazır çizgiyle kalıyor.
- R2 düzeltmeleri: rota sığdırmada plan balonları için ek pay (`balloonClearance`: üst ve yanlarda `Spacing.xxxl`);
  plan sonucunda istasyon pinleri ve kümeleri gizli (`StationLayer.setHidden`), çıkınca geri geliyor.
- Proje sahibinin bildirdiği hata: Hedefler / plan sonucu açıkken ana sayfanın alt sayfası arkadan görünüyordu.
  `HomeMapView` `hidesSheet` alıyor (App: `router.isRouteOpen`); alt sayfa yüzen butonlarıyla aşağı kayıp gizleniyor,
  rota kapanınca geri geliyor. Kapanan alt şerit o sırada yalnızca rota sayfası.

**Dosyalar**
- Eklenen: `Packages/MapboxKit/Sources/MapEngine/Directions/MapboxRouteEstimator.swift`, `DirectionsResponseMapper.swift`,
  `RouteEstimateCache.swift`; `Packages/MapboxKit/Tests/MapboxKitTests/MapboxRouteEstimatorTests.swift`;
  `Packages/Services/Sources/RoutePlanningService/Fixtures/FixtureRoutePlanReplay.swift`.
- Değişen: `Packages/Domain/Sources/OnsarjDomain/Models/RouteEstimateError.swift`;
  `Packages/Services/Sources/RoutePlanningService/Fixtures/FixtureRoutePlanner.swift`, `FixtureRoutePlanBackend.swift`,
  `FixtureRoutePlanBackend+Response.swift`, `FixtureRoutePlanCalculator.swift`;
  `Packages/Services/Tests/ServicesTests/RoutePlanFixtureTests.swift`;
  `Packages/MapboxKit/Sources/MapEngine/MapView+Route.swift`, `Stations/StationLayer.swift`;
  `Packages/Features/Sources/HomeMapFeature/HomeMapView.swift`; `App/Composition/AppDependencies.swift`, `App/RootView.swift`;
  `OnsarjUITests/RouteDestinationsPresentationTests.swift`, `OnsarjUITests/RoutePlanPresentationTests.swift`;
  `Docs/Backend/routes.md`.

**Kararlar ve açık noktalar**
- Profil `driving` (önizleme kararlı olsun diye; `driving-traffic` aynı fiyatta). 429 belgede açıkça bulunamadı;
  yine de `rateLimited` olarak ele alınıyor.
- Çift istasyon eşlemesi (`RoutePlanMapper.station(from:)` ↔ `StationMapper`): ortaklaştırmak `Package.swift`
  değişikliği gerektiriyor; uygulanmadı, öneri raporda. Proje sahibinin kararı bekleniyor.
- Gerçek bacaklarla A→K→G planı 854 km / 15 sa sürüş veriyor (fixture: 633 km). Fixture şarj durakları gerçek yoldan
  sapınca bacaklar dolanıyor. Yalnızca Debug görselliği; gerçek backend çizgi ve süreleri kendisi verir.

**Doğrulama**
- `verify.sh quick`: `lint 0:02 · build 0:03 · tests(MapboxKit) 0:08 · toplam 0:13` (önceki koşuda Domain 69,
  Features 25, Services 113 test geçti; son koşuda MapboxKit 18 test).
- `verify.sh ui RouteDestinationsPresentationTests`: geçti, `build 0:06 · ui 1:30 · toplam 1:36`.
- `verify.sh ui RoutePlanPresentationTests`: geçti, `build 0:03 · ui 1:29 · toplam 1:33`.
- Elle (gerçek ağ, iOS 27): plan UI testi argüman geçici olarak `mapbox` yapılarak koşuldu (geçti), dosya geri
  alındı. A→G ve A→K→G tahmini rotası ile A→K→G plan çizgisi yollardan geçiyor.

**Bilinen eksikler**
- Directions istek sayısı simülatörde ölçülmedi (uygulama istekleri saymıyor; sayım için kod eklenmedi). Önbellek ve
  tekrar istememe birim testiyle, 300 ms gecikme mevcut `DestinationsModel` testleriyle korunuyor.
- A→G planının gerçek ağ ekran görüntüsü alınmadı (yalnızca yükleniyor hali ve tahmini rota).
- iOS 18 denetimi yapılmadı.

**Sıradaki adım:** Proje sahibinin eşleme kararı; R3 — durak listesi.

---

## Adım 50 — Plan sonucu: alternatifler ve harita balonları (R2, RoutePlanningFeature)

**Tarih:** 2026-12-09

**Ne yapıldı**
- Domain: `RoutePlanRequest`, `RoutePlan` (+ `RoutePlanLabel`, `PlanAdvantage`, `chargeStopCount`, `dayIndex(of:calendar:)`),
  `RoutePlanStop` (+ `RoutePlanCharging`, `RouteLeg`; R3 alanları: saatler, yüzdeler, güç, soket, olanak, puan, bacak),
  `RoutePlanError` (`unreachable`, `noRoute`, `unavailable`), `RoutePlanning` protokolü.
- Servis: istek/yanıt DTO'ları ve `RoutePlanMapper` (ISO 8601 saat dilimli zamanlar, tamsayı yüzdeler, tanınmayan
  etiket/avantaj `nil`, geçersiz yanıt `unavailable`); Debug fixture'ı `FixtureRoutePlanBackend` (açgözlü hesap,
  başlangıç yüzdesi ve profil tüketimi etkiler, `fewer`/`fewest` alternatiflerin sırasını ve sayısını değiştirir,
  `unreachable` ve `slow` senaryoları). İstasyon fixture'ına yol istasyonları `st_050`–`st_062` (detayları elle).
  Plan seçenekleri kaydı `RoutePreferencesDTO`'ya taşındı (istekte de aynı biçim).
- Harita (`MapEngine`): `MapRoutePlan` ve `RoutePlanLayer` (alternatif çizgileri, seçili rota ve çerçevesi, görünmez
  dokunma şeridi, şarj durağı noktaları, balonlar, hedef balonu); `MapRoutePreview.plan`; kamera tüm alternatifleri
  sayfanın üstüne sığdırır; plan gelince tahmini rota çizgisi kalkar; stil değişiminde yeniden kurulur.
- Özellik: `PlanResultModel` (istek, seçenek değişikliği başına bir yeniden istek, hata halleri, seçim),
  `PlanResultPage`, `PlanSummaryCard`, `PlanFormat`, `MapRoutePlan+Plans`; `DestinationsView` plan sonucunu ve istasyon
  detayını yığına iter, `DestinationsSources` / `DestinationsActions` ile kurulur (genel parametre: istasyon detayı).
- DesignSystem: `PageIndicator` AuthFeature'dan taşındı (public); `Theme.routePlanned`, `routePlannedCasing`,
  `infoSubtle`, `onInfoSubtle`; `AppIcon.planDriving`, `planCharging`, `planDistance`, `planChargeStops`, `planEnergy`,
  `planEnergySaving`, `planFaster`. İstasyon detayına başka yığında itilen hal için genel başlatıcı ("Yol tarifi al" yok).
- App: `routePlanner` (Debug fixture / Release `UnavailableRoutePlanner`), Hedefler sayfası `App/Navigation/RouteSheet.swift`'e
  taşındı (RootView 300 satır sınırı); araç yoksa "Araç ekle" Hedefler'i kapatıp garajı açar (`addVehicleFromRoute`).

**Dosyalar**
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/{RoutePlan,RoutePlanStop,RoutePlanRequest,RoutePlanError}.swift`,
  `Protocols/RoutePlanning.swift`, `Tests/DomainTests/RoutePlanTests.swift`;
  `Packages/Services/Sources/RoutePlanningService/DTO/{RoutePlanDTOs,RoutePlanMapper,RoutePlanRequestDTO,RoutePreferencesDTO}.swift`,
  `Fixtures/{FixtureRoutePlanner,FixtureRoutePlanScenario,FixtureRoutePlanCalculator,FixtureRoutePlanBackend,FixtureRoutePlanBackend+Response,FixtureRoutePlanBackend+Routes,FixtureRoutePlanChargersJSON}.swift`,
  `Tests/ServicesTests/{RoutePlanTests,RoutePlanFixtureTests}.swift`;
  `Packages/MapboxKit/Sources/MapEngine/MapRoutePlan.swift`, `Route/{RoutePlanLayer,RouteBalloonView}.swift`;
  `Packages/Features/Sources/RoutePlanningFeature/{PlanResultModel,PlanResultPage,PlanResultPreviews,PlanFormat,MapRoutePlan+Plans,DestinationsSources}.swift`,
  `Components/{PlanSummaryCard,PreviewPlanSources}.swift`, `Tests/FeaturesTests/PlanResultModelTests.swift`;
  `Packages/Core/Sources/DesignSystem/Components/PageIndicator.swift` (taşındı); `App/Navigation/RouteSheet.swift`;
  `OnsarjUITests/RoutePlanPresentationTests.swift`.
- Değişen: `SemanticColors.swift`, `AppIcon.swift`, `Localizable.xcstrings` (22 `routePlanning.*` anahtarı, TR/EN);
  `FixtureStationJSON.swift`, `FixtureStationDetailJSON.swift`, `StationRepositoryTests.swift` (49 → 62 istasyon);
  `FixtureRouteBackend.swift`, `UserDefaultsRoutePreferencesStore.swift`; `MapRoutePreview.swift`, `MapView.swift`,
  `MapView+Route.swift`, `Route/RouteLayer.swift`; `DestinationsView.swift`, `DestinationsPreviews.swift`;
  `StationDetailView.swift`; `App/RootView.swift`, `App/Navigation/AppRouter.swift`, `App/Composition/AppDependencies.swift`;
  `Docs/Backend/{routes,stations,README}.md`.
- Silinen: `Packages/Features/Sources/AuthFeature/Components/PageIndicator.swift` (DesignSystem'e taşındı).

**Kararlar**
- Proje sahibinin yanıtları (2026-12-09): `PageIndicator` DesignSystem'e taşınır; plan fixture'ı gerçek istasyon
  kayıtlarını kullanır (`st_050`–`st_062`); araç yoksa hata + "Araç ekle" (Hedefler kapanır, garaj açılır); plandan
  açılan istasyon detayında "Yol tarifi al" gizlenir.
- Diğer alternatiflerin rengi için yeni token açılmadı: `routeEstimate` (açık mavi) birebir uyuyor.
- Balon çakışmaları Mapbox yerleşimine bırakıldı (`icon-allow-overlap: false`); hedef balonu ayrı katmanda, her zaman
  görünür. Balon ve noktalar istasyon pinleri gibi `ImageRenderer` ile görsel olarak eklenir (CLAUDE.md 5.4).
- Fixture'a yükleniyor halini görmek için `slow` senaryosu eklendi (yalnızca Debug).

**Doğrulama**
- `verify.sh quick`: geçti — `lint 0:02 · build 0:21 · tests(Features) 0:21 · toplam 0:44` (son koşu; önceki tam
  koşuda Core, Domain, MapboxKit, Services testleri de geçti).
- `verify.sh ui RoutePlanPresentationTests` (iOS 27, iPhone 17): 3 test geçti — açık temada `ui 1:26 · toplam 1:31`,
  koyu temada `ui 1:54 · toplam 2:05`. Ekran görüntüleri: plan sonucu, ikinci alternatif, yükleniyor, ulaşılamıyor,
  plan seçenekleri, Hedefler'e dönüş (açık ve koyu).
- iOS 18 denetimi yapılmadı (görev metni: iOS 18 simülatörü kurulu değil).

**Bilinen eksikler**
- "Sürüş" `App/`'te boş (navigasyon yazılmadı). Durak listesi R3'te.
- Kamera çizgiyi sığdırır, balonları değil: hedef balonu ekran kenarında kısmen kesilebiliyor.
- Antalya → Karaman → Gaziantep'te alternatifler aynı çizgiyi paylaşır (yalnızca duraklar değişir); açık mavi
  çizgi ve karşılaştırma balonu yalnızca farklı çizgili alternatifte (Antalya → Gaziantep) görünür.
- Uzak zoomda şarj balonlarının çoğu çakışma kuralıyla gizlenir; yaklaştıkça açılır.
- Ana haritanın istasyon pinleri plan sırasında da görünür (gizlenmedi).
- `RoutePlanMapper.station(from:)` istasyon eşlemesinin küçük bir benzerini içerir (`StationMapper` başka modülde).

**Sıradaki adım:** R3 — plan duraklarının listesi.

---

## Adım 49 — Ayarlar, 3. bölüm: harita türü ve sade gece haritası

**Tarih:** 2026-12-08

**Ne yapıldı**
- **İstasyon detayı UI testi** (0. madde): `StationDetailPresentationTests` istasyonu artık yakındaki istasyonlar
  listesinden açıyor (şimşek → adıyla bulunan kart → detay; geri → diğer istasyon → detay yenilenir; büyük kademe;
  kapat). Haritaya koordinatla dokunma kalmadı; büyük kademeye sürükleme ekran boyutuna göre oranla veriliyor.
  İki koşuda da geçti.
- **Ekran ve görünüm → Harita** (Tema'nın altında): "Harita türü" Standart (varsayılan) / Uydu, Tema ile aynı
  `SegmentedControl`; "Sade gece haritası" anahtarı, altında "Koyu temada renksiz ve binasız harita". Uydu seçiliyken
  anahtar pasif ve kapalı görünür, açıklama "Uydu haritasında kullanılamaz" olur; saklanan seçim korunur, Standart'a
  dönülünce geri gelir. Anahtar satırı için `SettingsToggleRow` (ProfileFeature içinde).
- **Tercih tipi** `MapPreference` + `MapStyleKind` (ProfileFeature): iki `UserDefaults` anahtarı (`mapStyleKind`,
  `simplifiedNightMap`), `AppearancePreference` ile aynı yaklaşım; bozuk tür → Standart. Mapbox türü içermez.
- **MapEngine `MapStyle`**: `standard`, `standard(simplifiedNight:)`, `satellite`. Mapbox'a çeviri yalnızca burada.
  `HomeMapView` stili `mapStyle` parametresiyle alıyor; `App/RootView` tercihi `@AppStorage` ile okuyup
  `MapStyle`'a çeviriyor. Seçim ve görünüm (açık/koyu) değişimi anında haritaya geçiyor.
- **Stil değişince katmanlar korunuyor:** istasyon ve rota katmanları stil her yüklendiğinde yeniden kuruluyordu
  (`StationLayer.install`, `RouteLayer.install`, eksik görseller `onStyleImageMissing`); Standart ↔ Uydu geçişi bunu
  kullanıyor, kodda değişiklik gerekmedi. Ekran görüntüleriyle doğrulandı (aşağıda).

**Dosyalar**
- Eklenen: `Packages/Features/Sources/ProfileFeature/MapPreference.swift`,
  `Packages/Features/Sources/ProfileFeature/Components/SettingsToggleRow.swift`,
  `OnsarjUITests/MapStylePresentationTests.swift`
- Değişen: `Packages/MapboxKit/Sources/MapEngine/MapStyle.swift`,
  `Packages/MapboxKit/Tests/MapboxKitTests/MapStyleTests.swift`,
  `Packages/Features/Sources/HomeMapFeature/HomeMapView.swift`,
  `Packages/Features/Sources/ProfileFeature/DisplaySettingsPage.swift`,
  `Packages/Features/Tests/FeaturesTests/SettingsTests.swift`, `App/RootView.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings` (`settings.map*`, 7 anahtar, TR+EN),
  `OnsarjUITests/StationDetailPresentationTests.swift`
- Silinen: yok

**Kararlar**
- **Mapbox özellikleri** (Maps SDK 11.33.1 kaynağı: `Style/Generated/MapStyle+Standard.swift`,
  `MapStyle+StandardSatellite.swift`, `Style/MapStyle.swift`):
  - Uydu: `StyleURI.standardSatellite` (`mapbox://styles/mapbox/standard-satellite`), yalnızca `lightPreset`.
  - Sade gece (koyu temada): Standard yapılandırması `theme: monochrome`, `show3dObjects: false` (3B binalar, simge
    yapılar, ağaçlar), `lightPreset: night`.
  - Standard'ın anahtarları (`theme`, `show3dObjects`, `lightPreset`) her görünümde açıkça yazılıyor: SDK belgesine
    göre verilmeyen anahtar önceki değerini korur; sade geceden çıkınca renk ve binalar ancak böyle geri gelir.
  - Standart içinde tema ve sade gece değişimi stili yeniden yüklemez (yalnızca yapılandırma); Standart ↔ Uydu yükler.
- **Tercih tipinin yeri: ProfileFeature.** Yazan Ayarlar sayfası; okuyan `App/`. `HomeMapFeature` tercihi görmez,
  yalnızca `MapEngine.MapStyle` alır. Domain'e (iki platformu etkileyen model) ve Core'a koymak gereksiz geniş olurdu;
  `MapEngine`'e koymak ProfileFeature'a yeni bağımlılık (`Package.swift`) gerektirirdi. `AppearancePreference` ile
  aynı yer ve aynı depo yaklaşımı.
- **Varsayım:** Uydu da temayı izler (koyu temada `lightPreset: night`, görüntü kararır). Yanlışsa uydu her zaman
  gündüz yapılabilir.
- **Ayarlar yalnızca ana sayfadan açıldığı** için stil, istasyon sayfası veya Hedefler açıkken değişmez; seçili pin ve
  rotanın yeni stilde çizildiği, stil değiştikten sonra açılarak gösterildi.

**Doğrulama**
- `verify.sh quick` ✓ — `lint 0:02 · build 0:03 · toplam 0:05` (son koşu; testler önceki koşuda aynı içerikle geçti:
  `lint 0:01 · build 0:04 · tests(Core) 0:04 · tests(Features) 0:18 · tests(MapboxKit) 0:12 · toplam 0:40`).
  Yeni birim testleri: `MapStyleTests` (6), `MapPreferenceTests` (4).
- `verify.sh ui MapStylePresentationTests` ✓ (iOS 27, 2 test) — `build 0:05 · ui 2:23 · toplam 2:29`. Harita stili
  ekran görüntüsünün harita şeridinden ölçülerek doğrulanıyor: Standart açık parlaklık 0,88; Uydu 0,41; Standart koyu
  doygunluk 0,30; Sade gece doygunluk 0,005; geri dönüşte 0,88.
- `verify.sh ui StationDetailPresentationTests` ✓ (iOS 27) — `build 0:04 · ui 0:42 · toplam 0:46`.
- iOS 18 denetimi atlandı (çalışma zamanı kurulu değil).

**Bilinen eksikler**
- İstasyon seçiminin harita davranışları (pin seçili kalır, sayfa kapanınca seçim kalkar; `AppRouter.mapSelectionChanged`,
  `closeStationSheet`) için birim testi yok; `AppRouterTests` yalnızca kayıt akışını kapsıyor.
- Kümeler uydu üzerinde yalnızca ülke düzeyinde gösterildi: çok parmaklı hareket iOS 26 ve sonrasında haritaya
  ulaşmadığı için test haritayı uzaklaştıramıyor (`StationLayerPresentationTests` ile aynı kısıt).
- Sade gece haritasında harita düğmelerinin yuvarlak zemini haritayla neredeyse aynı tonda; simgeler görünür ama
  düğmelerin sınırı belirsiz.

**Sıradaki adım:** R2 — plan sonucu (alternatifler, harita balonları); oylar.

---

## Adım 48 — Ayarlar sayfası, 2. bölüm: Hesap, Gizlilik ve veri, Destek (ProfileFeature)

**Tarih:** 2026-12-08

**Ne yapıldı**
- **Araç ekleme/silme Ayarlar'da listeye döner** (0. madde): `GarageHostedFlow`'a `onVehiclesChanged` eklendi. Araç
  silinince veya eklenince Ayarlar kapanmıyor; yığın listeye dönüyor ve "Araç" satırının hedefi yeniden okunuyor
  (`SettingsModel.vehiclesDidChange`). Ana sayfadan açılan araç ayarları ve garaj eskisi gibi kapanıyor
  (`VehicleSettingsFlow.onDeleted`).
- **Liste** üç grup: Hesap, Araç, Şarj, Rotalama / Ekran ve görünüm, Gizlilik ve veri / Destek Merkezi (dış bağlantı
  simgesi; adres tanımlı değilse satır yok), Hakkında. Altta "Destek için hesap kimliğiniz: 3052735" ve kopyala
  düğmesi (istasyon detayındaki adresle aynı "Kopyalandı" ve titreşim).
- **Hesap (K-26):**
  - Domain: `UserAccount` (tip güvenli `ID`, `supportID`, `fullName`, E.164 `phoneNumber`, `email?`, `createdAt`),
    doğrulama sabitleri `nameLengthRange` (2…60) ve `isValidEmail`; `AccountRepository` ve `AccountRepositoryError`.
  - AuthService: `AccountDTO`, `AccountMapper`, `UpdateAccountRequestDTO` (`email: null` kaldırma), `#if DEBUG`
    `FixtureAccountRepository` + `FixtureAccountBackend` (bellekte, backend gibi doğrular). Release:
    `SignedOutAccountRepository` (her istek `notSignedIn`). `Docs/Backend/account.md` yazıldı.
  - Sayfa: baş harf rozeti, ad, biçimli telefon; ad soyad (değer modalı, metin), telefon (salt okunur, not), e-posta
    (değer modalı; yokken "Ekle", boş kayıt kaldırır); "Çıkış yap" (onay → `signOut` → `onSignedOut`); en altta
    "Hesabı sil" → açıklama sayfası (silinecekler, geri alınamaz) → "Hesabı kalıcı olarak sil" → sistem onayı →
    `deleteAccount` → `onSignedOut`. Hata olursa sayfada kalınır, uyarı gösterilir.
- **Gizlilik ve veri:** "Gizlilik ayarları" iOS Ayarlar'daki uygulama sayfasını açıyor; altında konum izninin durumu
  (`LocationAccess`; `App/` LocationKit'ten çevirip canlı veriyor). "Gizlilik politikası" ve "Kullanım koşulları" web
  bağlantısı; Kullanım koşulları Hakkında'ya da eklendi. Adresler Info.plist'ten tek tipte okunuyor (`SettingsLinks`);
  boş/geçersiz adresin satırı gizli.
- **Web bağlantıları uygulama içinde `SFSafariViewController` ile** açılıyor (`opensWebLinksInApp`, Ayarlar kökünde
  `openURL` ortamı): Destek, politika, koşullar ve Hakkında'daki Mapbox koşulları. iOS Ayarlar bağlantıları sistemde.
- **İki bileşen DesignSystem'e taşındı** (aşağıda kararlar): `ValueEditSheet` + `ValueField` (değer modalı kabuğu) ve
  `CopyButton` (kopyala düğmesi). Garaj ve istasyon detayı bunlara geçti; görünümleri değişmedi.

**Dosyalar**
- Eklenen:
  - `Packages/Core/Sources/DesignSystem/Components/ValueEditSheet.swift`, `ValueField.swift`, `CopyButton.swift`.
  - `Packages/Core/Tests/CoreTests/CopyFeedbackTests.swift`.
  - `Packages/Domain/Sources/OnsarjDomain/Models/UserAccount.swift`, `Models/AccountRepositoryError.swift`,
    `Protocols/AccountRepository.swift`; `Packages/Domain/Tests/DomainTests/UserAccountTests.swift`.
  - `Packages/Services/Sources/AuthService/DTO/AccountDTO.swift`, `AccountMapper.swift`, `AccountRequestDTOs.swift`;
    `Fixtures/FixtureAccountJSON.swift`, `FixtureAccountBackend.swift`, `FixtureAccountRepository.swift`;
    `Packages/Services/Tests/ServicesTests/AccountTests.swift`.
  - `Packages/Features/Sources/ProfileFeature/`: `AccountModel.swift`, `AccountField.swift`, `AccountInitials.swift`,
    `AccountValueSheet.swift`, `AccountPage.swift`, `AccountDeletionPage.swift`, `PrivacyPage.swift`,
    `SettingsLinks.swift`, `LocationAccess.swift`, `Components/SafariView.swift`, `Components/SettingsActionButton.swift`,
    `Components/OpenURLAction+AppSettings.swift`.
  - `Packages/Features/Tests/FeaturesTests/AccountSettingsTests.swift`;
    `OnsarjUITests/AccountSettingsPresentationTests.swift`; `Docs/Backend/account.md`.
- Değişen:
  - `Packages/Core/Sources/DesignSystem/AppIcon.swift` (`settingsAccount` `person.crop.circle`, `settingsPrivacy`
    `checkmark.shield`, `settingsSupport` `questionmark.circle`; hepsi iOS 13).
  - `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings` (36 yeni anahtar `settings.*`, `account.*`,
    `privacy.*`, `common.ok`; `settings.language.hint` → `settings.appSettings.hint`; `settings.externalLink.hint` metni
    "Web sayfası uygulamanın içinde açılır").
  - GarageFeature: `GarageHostedFlow.swift`, `VehicleSettingsFlow.swift`, `VehicleSettingsPage.swift`,
    `VehicleSettingsView.swift`, `ValueEditorSheet.swift`, `ValueEditor.swift` (`Kind.fieldContent`),
    `DrivingProfileFormView.swift`.
  - StationDetailFeature: `StationDetailModel.swift` (kopyalama durumu kaldırıldı), `StationDetailView.swift`,
    `StationListView.swift`, `StationDetailPreviews.swift`, `Components/StationInfoCard.swift`;
    `Packages/Features/Tests/FeaturesTests/StationDetailModelTests.swift` (kopyalama testi Core'a taşındı).
  - ProfileFeature: `SettingsView.swift`, `SettingsModel.swift`, `SettingsListPage.swift`, `AboutPage.swift`,
    `DisplaySettingsPage.swift`, `SettingsPreviews.swift`, `Components/SettingsRow.swift` (alt metin,
    `SettingsInfoRow`), `Components/SettingsPageChrome.swift` (`SettingsSection`);
    `Packages/Features/Tests/FeaturesTests/SettingsTests.swift`.
  - `App/Composition/AppDependencies.swift` (`accountRepository`), `App/Navigation/SettingsSheet.swift`,
    `App/Navigation/AppRouter.swift` (`didSignOut`), `App/RootView.swift`, `App/Support/Info.plist`
    (`ONSARJ_SUPPORT_URL`, `ONSARJ_PRIVACY_URL`, `ONSARJ_TERMS_URL` = `$(…)`), `Docs/Backend/README.md`.
- Silinen: `Packages/Features/Sources/GarageFeature/Components/ValueInputField.swift`,
  `Packages/Services/Sources/AuthService/AuthService.swift` (yer tutucu).

**Kararlar**
- **Değer modalının kabuğu DesignSystem'de** (proje sahibinin kararı, 2026-12-08): `ValueEditSheet` başlık, giriş
  alanı (`ValueField`, birimli/birimsiz), hata satırı, "Kaydet" ve içerik yüksekliğini taşır; yalnızca metni,
  "kaydedilebilir mi" bilgisini ve hata metnini dışarıdan alır. Doğrulama kuralları ve hedefler (`ValueEditTarget`,
  `AccountField`) özelliklerde kalır.
- **Kopyala düğmesi DesignSystem'de** (proje sahibinin kararı, 2026-12-08): `CopyButton` geri bildirimin süresini
  (2 sn) ve titreşimi içinde tutar (`CopyFeedback`); panoya yazma kapanışla dışarıdan verilir. İstasyon detayından bu
  sorumluluk kaldırıldı, `StationDetailModel` yalnızca yükleme ve paylaşım metnini taşıyor.
- **Safari görünümü:** web sayfaları `SFSafariViewController` ile açılıyor; kullanıcı Ayarlar'dan çıkmıyor, "Bitti" ile
  dönüyor, uygulama sayfanın içeriğini görmüyor. Tutarlılık için Hakkında'daki Mapbox koşulları da buna geçti.
- Konum izni ve telefon biçimi `App/`'te çevriliyor (ProfileFeature LocationKit ve PhoneNumbers'ı tanımıyor; onaylı).
- **Proje sahibinin eklemesi gereken satırlar** (`Config/App.xcconfig`; `//` xcconfig'te yorum başlattığı için
  `/$()/` ile yazılır):
  ```
  ONSARJ_SUPPORT_URL = https:/$()/…
  ONSARJ_PRIVACY_URL = https:/$()/…
  ONSARJ_TERMS_URL = https:/$()/…
  ```

**Doğrulama**
- `verify.sh quick` ✓ (lint, derleme; Core, Domain, Services ve Features birim testleri görev içinde koşuldu ve geçti:
  Core `CopyFeedbackTests`, Domain `UserAccountTests`, Services `AccountMapperTests` + `FixtureAccountWriteTests`,
  Features `AccountSettingsTests` + `SettingsModelTests`). Son koşu: `lint 0:02 · build 0:05 · tests(Features) 0:11 ·
  toplam 0:18`.
- `verify.sh ui AccountSettingsPresentationTests` (iOS 27, 2 test) ✓: liste (gruplar, destek kimliği, "Kopyalandı")
  → Hesap → ad soyad modalı → yeni ad kaydedildi → geri → Gizlilik ve veri (konum durumu) → X; Ayarlar'da araç
  silinince listeye dönüş → Araç → markalar → Togg ekle → listeye dönüş → Araç yeni aracı açar.
  `build 0:05 · ui 0:57 · toplam 1:03`.
- Taşımaların etkisi: `VehicleSettingsPresentationTests` (2) ✓ ve `GaragePresentationTests` (2) ✓; değer modalının
  ekran görüntüsü öncekiyle aynı (başlık, birim, kırmızı kenarlık, hata satırı, pasif Kaydet).
  `StationDetailPresentationTests` ✗ (iki koşuda da): haritada sabit koordinattaki dokunuş ZES 0745 yerine ZES 0313'ü
  açıyor; detay açılıyor ve adres satırındaki kopyala düğmesi eskisiyle aynı yerde ve görünümde. Hata pin konumuyla
  ilgili, bu görevin değişikliğiyle ilgisiz; ayrıca bakılmalı.
- Release fixture denetimi (`xcodebuild build -configuration Release`, genel iOS simülatörü, 96 sn ✓): ikilide
  `FixtureAccountRepository`, `FixtureAccountBackend`, `fixtureAccountJSON`, `PreviewSettingsAccount` sembolleri ve
  fixture hesap dizgeleri 0; `SignedOutAccountRepository` ve `SettingsLinks` mevcut.
- iOS 18 denetimi atlandı (çalışma zamanı kurulu değil, görev metni gereği).

**Bilinen eksikler ve açık noktalar**
- **Giriş akışı yok:** çıkış ve hesap silme yalnızca Ayarlar'ı kapatıyor. Fixture'da oturum uygulama açık kaldıkça
  kapalı kalıyor (Hesap sayfası "yüklenemedi" gösterir), yeniden açılınca geri geliyor. Keychain'deki token'ların
  silinmesi giriş akışıyla gelecek.
- Hesap silinince cihazdaki tercihler (rota tercihleri, tema, batarya seviyesi) silinmiyor; açıklama sayfası
  "tercihlerin silinir" diyor. Sunucudaki tercihler backend'de silinecek; cihazdakilerin de silinip silinmeyeceği
  karara bağlanmalı.
- Destek Merkezi, Gizlilik politikası ve Kullanım koşulları satırları `App.xcconfig` satırları eklenene kadar görünmez.
- DesignSystem'in tüm dosya koruması sayısı eşikte (5).
- `StationDetailPresentationTests` pin dokunuşu (yukarıda).

**Sıradaki adım:** R2 — plan sonucu (alternatifler, harita balonları); ya da giriş akışının backend'e bağlanması
(oturum, Keychain, çıkış sonrası giriş ekranı).

---

## Adım 47 — Ayarlar sayfası, 1. bölüm (ProfileFeature)

**Tarih:** 2026-12-07

**Ne yapıldı**
- Ana sayfadaki menü düğmesi (`onMenu`) **Ayarlar**'ı açıyor (`App/Navigation/SettingsSheet.swift`). Sunum: sistem
  `.sheet`, tam yükseklik, `ModalHeader` (ortada "Ayarlar", sağda X). Liste üç gruplu karttan oluşuyor ve yalnızca sayfası
  olan satırları içeriyor: Araç, Şarj, Rotalama / Ekran ve görünüm / Hakkında. Satırlarda çizgi simge, ad ve ok var.
  Gruplar arasında `InsetDivider` kullanılıyor.
- **Gezinme yöntemi** (proje sahibinin onayıyla, CLAUDE.md 5.3 notu):
  - Ayarlar yığınını `NavigationPath` ile tutuyor ve başka özelliklere ait sayfaları yalnızca `SettingsDestination` ile
    bildiriyor. `App/` bunu görünüme çeviriyor.
  - GarageFeature ve RoutePlanningFeature'a birer **yığınsız giriş** eklendi: `GarageHostedFlow` (araç ayarları /
    "Araç ekle") ve `RoutePreferencesHostedFlow` (plan seçenekleri / şarj ağları). Bu girişler kendi yığınlarını kurmuyor,
    alt sayfalarını Ayarlar'ın yoluna itiyor. Geri listeye dönüyor, X, araç silme ve araç ekleme Ayarlar'ın tamamını
    kapatıyor.
  - Mevcut yığınlı girişler (`PlanOptionsView`, `VehicleSettingsView`, `GarageView`) ile yeni girişler aynı sayfaları ve
    aynı yönlendirmeyi paylaşıyor: `RoutePreferencesFlow`, `VehicleSettingsFlow`, `AddVehicleFlow`.
  - `ChargingNetworksView` ve alt sayfalar dışarıya açılmadı. Dışa açık yüzey iki giriş tipi ve onların `Entry`
    numaralandırmalarından ibaret.
- **Araç** satırı etkin aracın (varsayılan, yoksa ilk araç; ana sayfa kartıyla aynı kural) ayarlarını açıyor. Araç yoksa
  "Araç ekle" (markalar) açılıyor. Araç okunamazsa "Araç bilgisi yüklenemedi." uyarısı tekrar deneme seçeneğiyle
  gösteriliyor. Ayarlar kapanınca ana sayfadaki araç kartı yeniden yükleniyor.
- **Ekran ve görünüm:**
  - Tema Sistem / Açık / Koyu; varsayılan Sistem. Seçim anında tüm uygulamaya uygulanıyor; açık modallar ve harita stili
    dahil.
  - Dil satırı uygulamanın dilini gösteriyor; dokununca iOS Ayarlar'daki uygulama sayfası açılıyor
    (`UIApplication.openSettingsURLString`).
- **Hakkında:**
  - Logo (`BrandAsset.logo`), uygulama adı ve "Sürüm 1.0 (1)" bilgisi `Info.plist`'ten okunuyor.
  - "Açık kaynak lisansları" satırı beş paketin listesini ve her birinin lisans metnini açıyor.
  - "Mapbox hizmet koşulları" `https://www.mapbox.com/legal/tos` adresini tarayıcıda açıyor.
- `AppIcon`'a Ayarlar listesinin çizgi simgeleri eklendi: `settingsVehicle` (`car`), `settingsCharging` (`bolt`),
  `settingsRouting` (`arrow.triangle.branch`, iOS 14), `settingsDisplay` (`laptopcomputer.and.iphone`, iOS 14), `about`
  (`info.circle`) ve `externalLink` (`arrow.up.right.square`). 17 `settings.*` metni TR ve EN olarak eklendi.

**Dosyalar**
- Eklenen:
  - `App/Navigation/SettingsSheet.swift`.
  - ProfileFeature: `SettingsView.swift`, `SettingsDestination.swift`, `SettingsModel.swift`, `SettingsListPage.swift`,
    `DisplaySettingsPage.swift`, `AboutPage.swift`, `AppInfo.swift`, `AppearancePreference.swift`,
    `OpenSourceLicense.swift`, `OpenSourceLicensesPage.swift`, `LicenseTextPage.swift`, `SettingsPreviews.swift`,
    `Components/SettingsRow.swift` (`SettingsRow`, `SettingsCard`), `Components/SettingsPageChrome.swift`,
    `Resources/license-{mapbox-maps-ios,mapbox-core-maps-ios,mapbox-common-ios,turf-swift,phonenumberkit}.txt`.
  - GarageFeature: `GarageHostedFlow.swift`, `VehicleSettingsFlow.swift`, `AddVehicleFlow.swift`.
  - RoutePlanningFeature: `RoutePreferencesHostedFlow.swift`, `RoutePreferencesFlow.swift`.
  - Testler: `Packages/Features/Tests/FeaturesTests/SettingsTests.swift`, `OnsarjUITests/SettingsPresentationTests.swift`.
- Değişen:
  - `App/RootView.swift` (menü, tema uygulaması), `App/Navigation/AppRouter.swift` (`isSettingsPresented`).
  - `GarageView.swift`, `VehicleSettingsView.swift`, `VehicleSettingsPage.swift` (`onBack`),
    `Components/NoticeBanner.swift` (`garageNotice`), `PlanOptionsView.swift`. Bu dosyalarda yalnızca gezinme kabı ortak
    akışa taşındı; görünüm ve davranış değişmedi.
  - `AppIcon.swift`, `Localizable.xcstrings`.
  - `Packages/Features/Package.swift`: yalnızca ProfileFeature hedefine `resources: [.process("Resources")]` eklendi
    (proje sahibinin izniyle; önceki satırın `]`'i sözdizimi gereği `],` oldu).
  - `CLAUDE.md`: 5.3'ün altına yığınsız giriş notu (proje sahibinin izniyle).
- Silinen: `Packages/Features/Sources/ProfileFeature/ProfileFeature.swift` (yer tutucu).
- Proje sahibinin yaptığı değişiklik: `Onsarj.xcodeproj` içinde ProfileFeature uygulama hedefine bağlandı.

**Kararlar**
- **Tema seçici:** `SegmentedControl` seçildi. Üç kısa ve birbirini dışlayan seçenek tek bakışta görünüyor. Plan
  seçeneklerindeki "Şarj duraklamaları" ile aynı denetim, yeni bileşen gerektirmiyor. Seçim satırları üç satır ve onay
  işareti için daha fazla yer kaplardı.
- **Temanın uygulandığı yer:** `RootView`, tercihi pencerenin arayüz stiline uyguluyor
  (`UIWindow.overrideUserInterfaceStyle`, `AppearancePreference.userInterfaceStyle`). İlk denemede SwiftUI
  `preferredColorScheme` kullanıldı; UI testi koyudan Sistem'e dönüşte uygulamanın koyu kaldığını gösterdi (zemin
  parlaklığı 0,11). Pencere stili bu dönüşü de anında uyguluyor. Harita stili `colorScheme` ortamını izlediği için onunla
  birlikte geçiyor (ekran görüntüsüyle doğrulandı).
- **Tema tercihi cihazda saklanıyor:** `UserDefaults`, anahtar `appearancePreference`, Ayarlar ve kökte `@AppStorage`
  ile okunuyor. Bu yerel bir arayüz tercihi; **K-26 kapsamında değil**, backend'e gitmiyor. Bozuk değer Sistem sayılıyor.
- **Lisans metinleri** paketlerin kendi lisans dosyalarından bir kez, derleme dışında, terminalde `cat` ile kopyalandı.
  Depoya betik eklenmedi. Kaynak: `~/Library/Developer/Xcode/DerivedData/onsarj-verify/App/SourcePackages/checkouts/`.
  - mapbox-maps-ios 11.33.1 `LICENSE.md`.
  - mapbox-core-maps-ios 11.33.1 `LICENSE.md`.
  - mapbox-common-ios 24.33.1 `LICENSE.md`.
  - turf-swift 4.0.0 `LICENSE.md`.
  - PhoneNumberKit 5.0.12 `LICENSE`.

  Her dosyanın başında paket, sürüm, depo ve lisans dosyası yazıyor; bu başlık ekranda gösterilmiyor. Paket sürümü
  değişince dosyalar elle yenilenmeli. Metin olduğu gibi gösteriliyor; Markdown işaretleri (`##`, ` ``` `) görünüyor.
- Görevde istenmeyen ama gereken iki ek:
  - Araç okunamazsa çıkan uyarı (`settings.vehicleLoadFailed`).
  - `RootView`'ın gövdesi SwiftLint'in 300 satır sınırını aşınca Ayarlar kompozisyonu
    `App/Navigation/SettingsSheet.swift`'e taşındı.
- Ayarlar'dan araç eklenince veya silinince ana sayfadaki davranışla aynı şekilde modalın tamamı kapanıyor; Ayarlar
  listesine dönülmüyor.

**Doğrulama** (iPhone 17, iOS 27)
- `verify.sh quick`, son koşu: `lint 0:02 · build 0:04 · toplam 0:06` (testler aynı içerikle geçtiği için atlandı).
  Önceki koşularda:
  - Features'ın tüm grupları (101 test) ve Core geçti: `lint 0:02 · build 0:05 · tests(Core) 0:18 · tests(Features)
    0:27 · toplam 0:52`.
  - Yeni birim testleri (9 test, 3 grup) geçti: `tests(Features) 0:11`.
- `verify.sh ui SettingsPresentationTests` ✓ `build 0:04 · ui 0:34 · toplam 0:39`. Akış: menü → Ayarlar → Rotalama →
  geri → Ekran ve görünüm → Sistem (açık) → Koyu (zemin anında koyu) → X (ana sayfa koyu) → Sistem'e dönüş (yeniden açık).
- Mevcut modallar (proje sahibinin şartı; yalnızca bu üç akış koşuldu):
  `ui PlanOptionsPresentationTests VehicleSettingsPresentationTests GaragePresentationTests` → 6/6 ✓,
  `build 0:03 · ui 2:38 · toplam 2:42`.
  - İlk koşuda iki test simülatörde önceki oturumlardan kalan verilerle düştü (`onsarj.routePreferences`, batarya
    %46). İki testin beklediği fixture varsayılanları için yalnızca bu iki anahtar simülatörden silindi.
  - Aynı koşuda araç ayarlarının kök sayfasının ekran görüntüsünde bir kez geri oku göründü. Sonraki iki koşuda ve erişim
    ağacı dökümünde görünmedi; tekrarlanamadı.
- Ayarlar içindeki Araç (→ Konnektör türleri → geri → geri), Şarj (→ ağ seçici → geri → X), Hakkında ve lisans metni
  geçici bir yoklama testiyle denendi ve geçti. Yoklama dosyası silindi.
- Ekran görüntüleri: `/private/tmp/claude-501/s/526000763549/scratchpad/settings-ui/` (1-liste, 2-rotalama,
  3-ekran-sistem, 4-ekran-koyu, 5-ana-sayfa-koyu, 6-sisteme-donus) ve `/private/tmp/claude-501/s/526000763549/scratchpad/probe2/`.

**Bilinen eksikler**
- **iOS 18 ekran görüntüsü alınmadı:** makinede iOS 18 çalışma zamanı kurulu değil; kural gereği indirilmedi.
- Önizlemeler (liste, Ekran ve görünüm, Hakkında; SE / Pro Max × Large / xxxLarge × açık / koyu) yazıldı ve derleniyor;
  Xcode kanvasında tek tek açılıp bakılmadı.
- Hesap, Gizlilik ve veri, Destek Merkezi ve hesap kimliği satırları sonraki görevde. Kullanım koşulları ve gizlilik
  politikası bağlantıları adresleri bekliyor.

**Sıradaki adım:** Ayarlar 2. bölüm (Hesap, Gizlilik) ya da R2 — plan sonucu.

---

## Adım 46 — Hızlı doğrulama betiği (`verify.sh`)

**Tarih:** 2026-12-07

**Ne yapıldı**
- `Tooling/Scripts/verify.sh` eklendi, üç kipi var: `quick` (lint → Onsarj şemasının tek artımlı derlemesi →
  yalnızca git'te değişen paketlerin birim testleri), `tests <Paket> [Hedef…]` ve `ui <TestSınıfı>[/<test>]`.
- Derleme iPhone 17 (iOS 27) hedefiyle, sabit DerivedData'da (`~/Library/Developer/Xcode/DerivedData/onsarj-verify`),
  `clean` yapmadan ve paketleri yeniden çözümlemeden (`-skipPackageUpdates -disableAutomaticPackageResolution`) yapılır.
  Çıktı kısa: başarılıysa tek satır, hata varsa yalnızca hata satırları. Tam günlük `onsarj-verify/logs/` altında.
- Değişen paket bulma yalnızca okuyan git komutlarıyla yapılır (`status --porcelain`, `diff --name-only`).
  Domain, Services ve Core için `swift test` koşar. Features ve MapboxKit için yalnızca değişen hedefi içe aktaran
  test dosyalarındaki gruplar koşar (`-only-testing`). Değişen test dosyasının yalnızca kendi grupları koşar;
  `Package.swift` değiştiyse paketin tüm testleri koşar.
- Önbellek: içeriği değişmemiş ve en son testleri geçmiş birim (`Sources/<Hedef>`, `Tests/<TestHedefi>`,
  `Package.swift`) yeniden test edilmez. `quick --no-cache` önbelleği yok sayar.
- CLAUDE.md: 6.7'ye "Görev sonu doğrulaması" kuralı eklendi. 2.6'daki PROGRESS "Doğrulama" alanı, 5.6'daki klasör
  ağacı ve 6.8'deki paket doğrulama cümlesi `verify.sh`'e göre güncellendi.

**Dosyalar**
- Eklenen: `Tooling/Scripts/verify.sh`.
- Değişen: `CLAUDE.md` (2.6, 5.6, 6.7, 6.8, 9.1 K-18 ek notu), `OnsarjUITests/StationDetailPresentationTests.swift`
  (yalnızca biçim).
- Uygulama koduna dokunulmadı. `verify-ios.sh` yerinde duruyor.

**Kararlar**
- **Görevden sapma:** Features ve MapboxKit testleri uygulama derlemesini yeniden kullanamıyor. Bu test hedefleri
  yalnızca paket şemalarında (`<Paket>-Package`) var, uygulama şemasında yok; şemaya eklemek proje dosyasını
  değiştirmek demek. İki bağlam aynı DerivedData'yı paylaşınca da birbirini geçersiz kılıyor (ölçüldü: değişiklik
  yokken uygulama derlemesi 3 sn'den 24 sn'ye çıktı). Bu yüzden her paket kendi sabit klasöründe
  (`onsarj-verify/<Paket>`) artımlı derleniyor. `ui` kipi uygulamanın derlemesini aynen yeniden kullanıyor.
- Önbellek görevde istenmemişti, ekledim: aynı görevde `quick` art arda çalışınca testler boşuna tekrar koşmuyor.
  Proje sahibi `--no-cache` ile birlikte kalmasını onayladı.
- **Onay sonrası (proje sahibinin kararlarıyla):** CLAUDE.md 9.1'e "K-18 ek notu" yazıldı (K-18 metnine
  dokunulmadı). `OnsarjUITests` klasörü `quick`'in swift-format adımına eklendi. Tek ihlal
  (`StationDetailPresentationTests.swift:50`, satır uzunluğu) biçim olarak düzeltildi; test mantığı değişmedi.
  Bağlı paketlerin testlerinin koşmaması kabul edildi; derleme adımının yakalaması yeterli.
- `ui` kipine `-collect-test-diagnostics never` eklendi: başarısız bir UI testinden sonra xcodebuild
  `simctl diagnose` ile teşhis toplarken 10 dakikadan uzun asılı kaldı.

**Doğrulama** (iPhone 17, iOS 27)
- `quick`, ilk çalıştırma (soğuk DerivedData, değişen paket yok): `lint 0:01 · build 0:34 · toplam 0:35`.
- `quick`, ikinci çalıştırma (değişiklik yok): `lint 0:01 · build 0:04 · toplam 0:05`.
- Domain'e geçici boşluk: `lint 0:01 · build 0:04 · tests(Domain) 0:12 · toplam 0:17`. Yalnızca Domain koştu
  (61 test). Aynı içerikle tekrar: Domain atlandı, `toplam 0:05`. Değişiklik geri alındı.
- HomeMapFeature'a geçici boşluk: yalnızca 3 grup koştu (HomeMapModelTests, StationFeedTests,
  VehicleCardModelTests; 25 test). Paket test derlemesi soğukken `toplam 0:44`, sıcakken `tests(Features) 0:08 ·
  toplam 0:14`. Değişiklik geri alındı.
- `ui HomeMapButtonsPresentationTests`: `build 0:08 · ui 0:27 · toplam 0:35` ✓.
- `tests MapboxKit MapEngine`: 8 test ✓ (0:28, soğuk). `tests Domain RouteDraftTests`: 8 test ✓ (0:02).
- Onay sonrası `quick` (lint'e `OnsarjUITests` dahil): `lint 0:02 · build 0:04 · toplam 0:06`.
- Eski yöntem (`verify-ios.sh --package` Core, MapboxKit, Features; aynı gün, değişiklik yok): 27 sn + 73 sn +
  192 sn = **4:52**. Bunda test yok. Yeni yöntem değişiklik yokken 0:05, Domain değişince 0:17.

**Bilinen eksikler ve açık noktalar**
- Eski paket DerivedData klasörleri (`Features-…`, `MapboxKit-…`, `Core-…`; toplam ~3 GB) artık yalnızca
  `verify-ios.sh` için gerekli. İstenirse proje sahibi silebilir.
- Bir Domain değişikliği, Domain'e bağlı paketlerin testlerini koşturmaz (kabul edildi; derleme kırılması adım 2'de
  yakalanır).

**Sıradaki adım:** R2 — plan sonucu (tasarım referansları bekleniyor).

---

## Adım 45 — Ana sayfa harita düğmelerinin yeni düzeni

**Tarih:** 2026-12-07

**Ne yapıldı**
- **Kayıtlar (CLAUDE.md):** proje sahibinin kararı K-28 (tahmini rota istemciden Mapbox Directions ile; uygulaması
  backend bağlantı aşamasında, o zamana kadar fixture) 9.1'e yazıldı; `Docs/Backend/routes.md` ve
  `Docs/Backend/README.md`'deki açık karar bu kayda bağlanarak kapatıldı. 6.7'ye **simülatör kuralı** eklendi
  (iki iOS 27 simülatörü; alt sürüm için tek iOS 18; başka sürüm indirilmez; SE / Pro Max × yazı boyutu matrisi
  önizlemelerle); 2.9'daki "iOS 17'den güncel sürüme simülatörde deneme" ifadesi bu kurala bağlandı.
- **Yerleşim (`HomeMapView`):** profil düğmesi kalktı, yerine sağ üstte menü düğmesi (`onMenu`; kapanışın adı zaten
  buydu, `App/`'te boş). Haritadaki yer imi düğmesi ve `onSavedPlaces` kalktı (işlevi alttaki "Kayıtlı planlar"da).
  Şimşek ve konumuma dön sağ kenarda üst üste (`Spacing.screenMargin`, aralık `Spacing.sm`), sayfayla kayar.
- **Mapbox atfı (`MapEngine`):** logo ve bilgi düğmesi sol üstte, menüyle aynı yatay hizada (logo sıranın dikey
  ortasında, bilgi düğmesi logonun hemen sağında); kademeden bağımsız her zaman görünür. Ölçek çubuğu atfın altına,
  pusula menünün altına alındı. Kenar uzaklıkları `MapControlsLayout.ornamentMargins(logoSize:)` ile hesaplanır
  (birim testli); logo boyutu Mapbox'ın logo görünümünden okunur.
- **Simgeler (`AppIcon`):** yalnızca çizgi varyantları, durumla değişmez: `menu` (`line.3.horizontal`, iOS 15),
  `nearbyChargers` (`bolt`, iOS 13), `recenter` (`scope`, iOS 13). Kalkanlar: `profile`, `savedPlaces`, `locate`,
  `locateActive` (başka kullanan yoktu). `charger` (`bolt.fill`) arama satırı, pin ve istasyon ekranlarında kaldı.
  `RecenterButton` artık izleme durumunu almıyor.
- **Basma efekti:** `FloatingMapButtonStyle` (`.buttonStyle(.floatingMap)`): basılıyken 0,92 küçülme ve −0,08
  parlaklık, yaylı geri dönüş; "Hareketi azalt" açıkken yalnızca koyulaşma. Değerler stilin `Metrics`'inde.
  `FloatingMapButton` kullanan her yerde ve istasyon detayındaki paylaş düğmesinde (`ShareLink`) geçerli.
- **Metinler:** kullanılmayan `home.accessibility.savedPlaces` silindi; menü, şimşek ve konum anahtarlarının
  çevirmen notları yeni yerlere göre güncellendi.

**Dosyalar**
- Eklenen: `OnsarjUITests/HomeMapButtonsPresentationTests.swift`,
  `Packages/MapboxKit/Tests/MapboxKitTests/MapControlsLayoutTests.swift`.
- Değişen: `CLAUDE.md` (2.9, 6.7, 9.1 K-28), `Docs/Backend/{routes,README}.md`,
  `Packages/Core/Sources/DesignSystem/{AppIcon,Components/FloatingMapButton}.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`,
  `Packages/MapboxKit/Sources/MapEngine/{MapControlsLayout,MapView}.swift`,
  `Packages/Features/Sources/HomeMapFeature/{HomeMapView,Components/RecenterButton}.swift`,
  `Packages/Features/Sources/StationDetailFeature/StationDetailView.swift` (paylaş düğmesinin stili),
  `App/RootView.swift` (`onSavedPlaces` kalktı).

**Kararlar**
- K-28 (proje sahibi). Simülatör kuralı (proje sahibi, CLAUDE.md 6.7).
- Konum simgesi `scope`: hedef/artı biçimli, iOS 13'ten beri var; rota satırındaki "Benim konumum" da aynı sembolü
  kullanır ama anlamları farklı olduğu için ayrı ad (`recenter`) açıldı.
- Ölçek çubuğu kapatılmadı, atfın altına alındı: yalnızca yakınlaştırırken görünür ve sol üstte başka öğe yok.
- Kapanan alt şerit (pin ortalama, rota sığdırma) düğme sütununun üst kenarından ölçülür; sütun artık iki düğme
  yüksekliğinde olduğu için şerit bir düğme + aralık (52 pt) daha yüksek, pin ve rota biraz daha yukarıda kalır.

**Doğrulama**
- `verify-ios.sh --package Core` ✓, `--package MapboxKit` ✓, `--package Features` ✓.
- `swiftlint lint --strict` ✓ (0 ihlal); `swift format lint --strict` (App, Packages/*/Sources, Packages/*/Tests ve
  yeni UI testi) ✓.
- Simülatör (iOS 27, iPhone 17): `MapboxKit-Package` 9 test ✓ (2'si yeni). UI testi
  `HomeMapButtonsPresentationTests` açık ve koyu temada ✓: menü sağ üstte; şimşek ve konum aynı sağ kenarda, aralarında
  8 pt; "Kayıtlı yerler" düğmesi yok; Mapbox bilgi düğmesi sol yarıda, menüyle aynı dikey ortada ve dokunulabilir;
  küçük kademede düğmeler aşağı iner, atıf aynı yerde kalır. Orta ve küçük kademede ekran görüntüleri alındı.
- **iOS 18 denetimi yapılamadı:** makinede iOS 18 runtime'ı kurulu değil; kural gereği indirilmedi.
- Koyu tema notu: iOS 27 simülatöründe ne `XCUIDevice.appearance` ne de canlı `simctl ui appearance dark` uygulamaya
  yansıdı; simülatör koyu görünümde yeniden başlatılınca yansıdı. Test sonrası simülatör açık görünüme döndürüldü.

**Bilinen eksikler ve açık noktalar**
- Menü sayfası yok; `onMenu` `App/`'te boş.
- iOS 18 ekran görüntüsü yok (runtime yok).
- Önizlemeler (SE / Pro Max × `Large` / `xxxLarge` × açık / koyu) derleniyor; görsel kontrol Xcode kanvasında
  yapılmadı.
- Basma efektinin hissi cihazda denenmeli.

**Sonradan değişiklik (2026-12-07, proje sahibinin kararı): Mapbox atfının yeri**
- Logo Mapbox'ın varsayılan yerine (sol alt) döndü; sabit, alt sayfanın arkasında kalır. Bilgi (i) düğmesi sol
  kenarda (`Spacing.screenMargin`), alt kenarı konumuma dön düğmesininkiyle aynı; sayfayla birlikte kayar. Ölçek
  çubuğu sol üstte menüyle aynı üst hizada, pusula menünün altında.
- `MapControlsLayout.attributionBottomY` (pencere koordinatı) eklendi; `MapView` bunu Mapbox'ın güvenli alan
  kılavuzuna çevirir. SwiftUI'nin bildirdiği harita çerçevesi, güvenli alanı yok sayan haritanın gerçek alt kenarını
  vermiyor (840 / 874); ilk denemede (i) 34 pt aşağıda kaldı, bu yüzden hesap pencere koordinatında.
- `MapControlsLayoutTests` (3 test) ve `HomeMapButtonsPresentationTests` yeni yerleşime göre güncellendi: (i) sol
  kenarda ve iki kademede de konumuma dön ile aynı dikey ortada.
- Doğrulama: `verify.sh quick` → `lint 0:02 · build 0:06 · tests(Features) 0:17 · tests(MapboxKit) 0:12 · toplam
  0:37`; `verify.sh ui HomeMapButtonsPresentationTests` → `build 0:05 · ui 0:25 · toplam 0:30` ✓.
- Bilinen risk: logo orta ve küçük kademede sayfanın arkasında kalır, yani ekranda görünmez (CLAUDE.md 7,
  Mapbox'ın logo kuralı); proje sahibinin bilinçli kararı. İstasyon detayı ve Hedefler gibi sistem sayfaları
  açıkken (i) de o sayfanın arkasında kalır.

**Sıradaki adım:** R2 — plan sonucu (tasarım referansları bekleniyor).

---

## Adım 44 — R1: Hedefler ekranı ve haritada tahmini rota

**Tarih:** 2026-11-21

**Ne yapıldı**
- **Domain:** `RoutePoint` (konumum / yer / istasyon; `displayName`, `subtitle`, `coordinate`), `RouteDraft`
  (en az 2 nokta, konum en çok bir kez; `insertStop` hedeften önceye, `move` SwiftUI `onMove` anlamında, `remove`,
  `replace`, `reversed`; değişmezi bozan değişiklik uygulanmaz, `false` döner), `RouteEstimate` (şarj hesabı yok),
  `RouteEstimateError`, `RouteEstimating` protokolü.
- **Servis (`RoutePlanningService`):** istek/yanıt DTO'ları (`coordinates` dizisi; yanıt GeoJSON `LineString`),
  `RouteEstimateMapper`. Fixture (`#if DEBUG`): `FixtureRouteBackend` `POST /routes/estimate`'i bellekte taklit eder
  (istek JSON → doğrulama → yanıt JSON → DTO → eşleme). Hazır geometriler: Antalya → Gaziantep kıyı yolu,
  Antalya → Karaman → Gaziantep, Antalya → Ankara (ters sırada da eşleşir); diğer noktalarda ara noktalı kavisli
  çizgi. Mesafe çizgi uzunluğu, süre 80 km/sa. Release'de `estimate` `unavailable` fırlatır (`App/`).
- **Hedefler (`RoutePlanningFeature`):** `DestinationsView` (sistem `.sheet`, içerik yüksekliği, harita arkada
  dokunmaya açık; plan seçenekleri, şarj ağları ve ağ seçici aynı modalda itilir ve modal tam yüksekliğe çıkar),
  `DestinationsPage`, `DestinationsModel` (300 ms bekleme, önceki istek iptal, istek sürerken eski çizgi kalır;
  konum yoksa istek yok ve Plan pasif; konum 1 km'den az değişince yeni istek yok), `RoutePointList` (tutamaçtan
  sürükleyerek sıralama, VoiceOver'da ayarlanabilir tutamaç), `RoutePointRow`, `RoutePickTarget` (durak ekle /
  satırı değiştir; "Benim konumum"un sunulup sunulmayacağı). `PlanOptionsPage` itildiğinde solda geri oku.
- **Arama seçim kipi (`SearchFeature`):** `SearchMode.browse` / `.pick(title:offersCurrentLocation:)`; seçim
  kipinde başlık ve (taslağı bozmayacaksa) ilk satırda "Benim konumum". `browse` görünümü değişmedi; satır
  yerleşimi ortak `SearchRowLayout`'a alındı (görünüm aynı).
- **Harita (`MapEngine`, `HomeMapFeature`):** `MapRoutePreview` (Domain tipleriyle geometri, işaretler, etiket),
  `RouteLayer` (çerçeveli çizgi, başlangıç noktası / durak iğnesi / hedef bayrağı, "Tahmini rota" kapsülü; hepsi
  stil katmanı), kamera rotayı üst buton sırası ile alttaki sayfa ve ana sayfa butonları arasındaki alana sığdırır
  (yakınlaşma ve merkez Merkatör düzleminde hesaplanır). `HomeMapView` `routePreview` alır; `stationSheetTop` →
  `presentedSheetTop` (istasyon sayfası veya Hedefler). Kapanan alt şerit artık ana sayfa butonlarını da sayar.
- **App:** `AppRouter` rota durumu (`routeDraft`, `routePreview`, `routePick`, `routeSheetTop`); arama satırı ve
  istasyon detayındaki "Yol tarifi al" önceki sayfa kapanınca Hedefler'i açar. Hedefler açıkken ana sayfadan başka
  sayfa açılmaz, pine dokunmak detay açmaz. Debug arama verisine koordinatlar ve satır → `RoutePoint` çözümü.

**Dosyalar**
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/{RoutePoint,RouteDraft,RouteEstimate,RouteEstimateError}.swift`,
  `Packages/Domain/Sources/OnsarjDomain/Protocols/RouteEstimating.swift`, `Packages/Domain/Tests/DomainTests/RouteDraftTests.swift`,
  `Packages/Services/Sources/RoutePlanningService/DTO/{RouteEstimateDTOs,RouteEstimateMapper}.swift`,
  `Packages/Services/Sources/RoutePlanningService/Fixtures/{FixtureRouteBackend,FixtureRouteEstimator,FixtureRouteGeometryJSON}.swift`,
  `Packages/Services/Tests/ServicesTests/RouteEstimateTests.swift`,
  `Packages/MapboxKit/Sources/MapEngine/{MapRoutePreview,MapView+Route}.swift`,
  `Packages/MapboxKit/Sources/MapEngine/Route/{RouteLayer,RouteMarkerView,RouteLabelView}.swift`,
  `Packages/MapboxKit/Tests/MapboxKitTests/RouteFitTests.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/{DestinationsView,DestinationsPage,DestinationsModel,DestinationsPreviews,RoutePickTarget}.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/Components/{RoutePointList,RoutePointRow}.swift`,
  `Packages/Features/Sources/SearchFeature/SearchMode.swift`, `Packages/Features/Tests/FeaturesTests/DestinationsModelTests.swift`,
  `OnsarjUITests/RouteDestinationsPresentationTests.swift`, `Docs/Backend/routes.md`.
- Değişen: `Packages/Core/Sources/DesignSystem/{AppIcon,SemanticColors}.swift`,
  `Packages/Core/Sources/DesignSystem/Components/ModalHeader.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings` (`routePlanning.*`),
  `Packages/MapboxKit/Sources/MapEngine/{MapView,Stations/StationLayer}.swift`,
  `Packages/Features/Sources/HomeMapFeature/HomeMapView.swift`,
  `Packages/Features/Sources/SearchFeature/{SearchView,SearchModel,Components/SearchRowView}.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/{PlanOptionsPage,Components/PreviewRoutePlanningSources}.swift`,
  `Packages/Features/Tests/FeaturesTests/SearchModelTests.swift` (yeni suite eklendi, mevcut testler aynı),
  `App/RootView.swift`, `App/Navigation/AppRouter.swift`, `App/Composition/{AppDependencies,SearchDesignFixtures}.swift`,
  `Docs/Backend/README.md`.

**Kararlar**
- Sunum (2.9): sistem `.sheet`, içerik yüksekliği (`.height`) + büyük kademe (yalnızca plan seçenekleri itilince),
  `presentationBackgroundInteraction(.enabled(upThrough:))`. iOS 18.5'te tam genişlik, iOS 26.3'te kenarlardan
  içeride "yüzen" sayfa (K-22'deki bilinen sistem farkı; içerik ve yükseklik iki sürümde aynı).
- İçerik yüksekliğine alt güvenli alan eklenmez: `.height` kademesi onu kendisi ekliyor (iki sürümde ölçüldü).
- Katman sırası (aşağıdan yukarı): Standard stilin katmanları ve yer adları → rota çerçevesi → rota çizgisi →
  rota işaretleri → "Tahmini rota" etiketi → istasyon pinleri → kümeler → seçili pin → konum noktası.
- Token: `Theme.routeEstimate` (açık `blue300` / koyu `blue400`), `Theme.routeEstimateCasing` (`blue500` / `blue700`).
- Simgeler: `currentLocation` (`scope`), `routeStop` (`mappin`), `routeDestination` (`flag.fill`), `reorder`
  (`line.3.horizontal`, iOS 15), `reverseRoute` (`arrow.up.arrow.down`); `add`, `remove`, `options`, `directions`,
  `warning` mevcuttu.
- `ModalHeader`: `LeadingAction` → `CircleAction` (sağda da kullanılır); yeni başlatıcı "solda geri, sağda yuvarlak
  eylem, X yok". Yeni ortak bileşen değil, mevcut bileşenin genişlemesi.
- Plan seçenekleri sayfalarındaki X, Hedefler'e döner (Hedefler'in X'i yok; kapatma geri okuyla). **Varsayım.**
- Ön rota isteği başarısız olursa çizgi kalkar, hata gösterilmez (ön rota yalnızca önizleme). **Varsayım.**
- Son nokta istasyon olsa da simgesi bayraktır; haritada hedef bayrağı istasyon pininin altında kalır.

**Doğrulama**
- `Packages/Domain`: `swift build` ✓, `swift test` ✓ (61 test).
- `Packages/Services`: `swift build` ✓, `swift test` ✓ (92 test), `swift build -c release` ✓.
- `verify-ios.sh --package MapboxKit` ✓, `verify-ios.sh --package Features` ✓, uygulama şeması (Debug ve Release) ✓.
- Simülatörde (iOS 26.3, iPhone 17 Pro Max): `Features-Package` 101 test ✓, `MapboxKit-Package` 7 test ✓
  (rota sığdırma kamerası, etiket ortası).
- UI testi `RouteDestinationsPresentationTests` (2 test) iOS 26.3 (iPhone 17 Pro Max) ve iOS 18.5 (iPhone 16 Pro Max)
  ✓: arama → Gaziantep → Hedefler + tahmini rota → Durak ekle → Karaman (rota Karaman'dan geçer) → sürükleyerek
  sıralama → ters çevir → X ile kaldır → geri (katman kalkar); istasyon detayı → "Yol tarifi al" → Hedefler.
- `swiftlint lint --strict` ✓; `swift format lint --strict` (App, Packages/*/Sources, Packages/*/Tests) ✓.
- Release ikilisinde `FixtureRouteEstimator`, `FixtureRouteBackend`, `knownRoutesJSON`, `SearchDesignFixtures` ve
  hazır rota adları yok (`nm`/`strings` = 0); Debug'da (`Onsarj.debug.dylib`) var.

**Bilinen eksikler ve açık noktalar**
- **Açık karar:** ön rotanın kaynağı backend mi (`POST /routes/estimate`, K-26) yoksa istemciden doğrudan Mapbox
  Directions mı (`Docs/Backend/routes.md`).
- "Plan" `App/`'te boş (R2). ABRP'deki ⋮ nokta menüsü yok (sonraki adımlar).
- Yakındaki istasyonlar listesindeki kartın "Yol tarifi al"ı hâlâ boş: liste `Station.ID` veriyor, `App/`'te o
  istasyonun kaydı yok. Listeden itilen detaydaki düğme çalışıyor. Çözüm `StationListView` imzasının (istasyonu
  vermesi) değişmesini gerektiriyor; bu görevde yapılmadı.
- Sürükleyerek sıralama cihazda (titreşimsiz, his) denenmeli; simülatörde UI testiyle doğrulandı.
- Konum izni hiç verilmemişse Hedefler izin istemez; "Konum alınamadı" gösterir (izin ana haritadaki düğmeyle).
- `OnsarjUITests/StationDetailPresentationTests.swift:50` swift-format satır uzunluğu (önceki adımdan; görevin
  lint komutu `OnsarjUITests`'i kapsamıyor).

**Sıradaki adım:** R2 — plan sonucu (alternatifler, harita balonları).

---

## Adım 43 — Yakındaki istasyonlar listesi (şimşek düğmesi)

**Tarih:** 2026-11-18

**Ne yapıldı**
- **Önceki adımdan iki düzeltme:** Seçili pin artık açık istasyon sayfasının (detay/liste) orta kademesinin üstünde
  kalan alanın ortasına gelir. App sayfanın üst kenarını yalnızca orta kademedeyken ölçer; `HomeMapView` değeri
  300 ms durulunca kullanır, harita seçim sürerken kapanan alan değişince pini yeniden ortalar. `MapStations`
  seçili istasyonun konumunu da taşır: haritada yüklü olmayan (listeden uzaktaki) istasyona da gider ve pin, bölge
  yüklenmeyi beklemeden görünür. Şablon testi `testLaunchPerformance` silindi.
- **Domain:** `StationListItem`, `StationSort` (mesafe / güç / müsaitlik; eşitlikte mesafe, sonra kimlik),
  `StationQuery` (merkez, yarıçap 25 km, limit 50, süzgeçler; `matches` ve `arranged` backend kuralıdır),
  `GeoDistance` (haversine, adlandırılmış Dünya yarıçapı), `StationRepository.nearbyStations(_:)`.
- **Servis:** `NearbyStationsRequest` (sorgu → `GET /stations/nearby` parametreleri; varsayılan süzgeç parametre
  üretmez, kümeler sıralı), `NearbyStationDTO` (özet + liste alanları aynı nesnede), `NearbyStationMapper`.
  Fixture backend gibi: yarıçap içindeki istasyonların detayını alır, süzer, sıralar, sınırlar; liste öğesi detayla
  aynı kaynaktan (güç, sayılar, olanaklar tutarlı), `photoUrl` her zaman `null`, sonuç JSON → DTO → eşleme yolundan
  geçer. Release'de boş liste.
- **Ekran (`StationDetailFeature`):** `StationListView` (`NavigationStack`: kök liste, karta dokununca detay itilir,
  geri ile dönülür), `StationListModel` (süzgeç değişince 300 ms bekleme, önceki istek iptal), `StationListFilters`
  (uygulama katmanında oturum boyunca bellekte), `StationListOrigin` (konum / harita merkezi + not). Kart, ek
  filtreler sayfası (yalnızca müsait, aracımla uyumlu — araç yoksa pasif ve açıklamalı), süzgeç çipleri (sistem
  `Menu`'sü), iskelet / boş ("Filtreleri temizle") / hata ("Tekrar dene") halleri. Detay listeden itilince solda
  geri, sağda paylaş ve X. **Modül adı artık "istasyon ekranları" anlamına geliyor** (detay + liste).
- **Ortak bileşenler (proje sahibinin onayıyla):** `ModalHeader`'a solda yuvarlak eylem düğmesi
  (`LeadingAction`: simge, etiket, nokta işareti); `SelectableChip`'in görünümü `selectableChipSurface(isSelected:)`
  değiştiricisi olarak dışa açıldı (menü etiketleri bunu kullanır). Yeni renk token'ı ve simge eklenmedi
  (`options`, `dropdown`, `directions`, `back` mevcuttu).
- **App:** `AppRouter` haritadaki seçimi (`selectedStation`) ve açık istasyon sayfasını (`stationSheet`: detay /
  liste) ayırır; detay ve liste aynı anda açılamaz. Şimşek düğmesi konumu ve harita merkezini verir
  (`NearbyStationsOrigin`).

**Dosyalar**
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/{StationListItem,StationSort,StationQuery,GeoDistance}.swift`,
  `Packages/Domain/Tests/DomainTests/StationQueryTests.swift`,
  `Packages/Services/Sources/StationService/DTO/{NearbyStationsRequest,NearbyStationDTO,NearbyStationMapper}.swift`,
  `Packages/Services/Sources/StationService/Fixtures/FixtureStationRepository+Nearby.swift`,
  `Packages/Services/Tests/ServicesTests/NearbyStationsTests.swift`,
  `Packages/Features/Sources/StationDetailFeature/{StationListView,StationListModel,StationListFilters,StationList+Presentation,StationListPreviews}.swift`,
  `Packages/Features/Sources/StationDetailFeature/Components/{StationListCard,StationFilterBar,ExtraFiltersSheet,StationListPlaceholder,PreviewStationList}.swift`,
  `Packages/Features/Sources/HomeMapFeature/NearbyStationsOrigin.swift`,
  `Packages/Features/Tests/FeaturesTests/StationListModelTests.swift`, `OnsarjUITests/StationListPresentationTests.swift`.
- Değişen: `Packages/Domain/Sources/OnsarjDomain/Protocols/StationRepository.swift`,
  `Packages/Services/Sources/StationService/Fixtures/FixtureStationRepository.swift`,
  `Packages/Core/Sources/DesignSystem/Components/{ModalHeader,SelectableChip}.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings` (`stationList.*`, `common.all`),
  `Packages/MapboxKit/Sources/MapEngine/{MapStations,MapView+Stations}.swift`,
  `Packages/Features/Sources/HomeMapFeature/{HomeMapView,HomeMapModel}.swift`,
  `Packages/Features/Sources/StationDetailFeature/{StationDetailView}.swift`,
  `Packages/Features/Sources/StationDetailFeature/Components/{StationSummaryRow,StationDetailMetrics,PreviewStationDetails}.swift`,
  `Packages/Features/Tests/FeaturesTests/{StationFeedTests,StationDetailModelTests}.swift`,
  `App/Navigation/AppRouter.swift`, `App/RootView.swift`, `App/Composition/AppDependencies.swift`,
  `OnsarjUITests/OnsarjUITests.swift` (`testLaunchPerformance` silindi), `Docs/Backend/stations.md`,
  `Docs/Backend/README.md`.

**Kararlar**
- Sunum (2.9): sistem `.sheet`, orta ve büyük kademe; detayla aynı sayfa. Liste açıkken arkadaki harita dokunmaya
  kapalı (`presentationBackgroundInteraction(.disabled)`). Sistem davranışı: sayfanın üstündeki haritaya dokunmak
  pin seçmez, sayfayı kapatır (iOS 18.5 ve 26.3'te doğrulandı).
- Süzgeç çipleri sistem `Menu`'sü (proje sahibinin onayı): iOS 17–18'de klasik menü, iOS 26'da cam görünümlü;
  içerik ve onay işaretleri aynı. Ağlar menüsü çoklu seçimde açık kalır.
- Seçili çip "Ad: değer" yazar ("Sırala: Güç", "Hız: Hızlı ve üstü", "Soket: 4+"); ağlar "Ağlar · 2".
- Uzaklık: 1 km altı 10 m'ye yuvarlanır, 10 km altı bir ondalık, üstü tam sayı; birim yerel ayarla mile dönmez.
- `minSpeed` sözleşme değerleri `normal` / `fast` / `ultrafast` (öneri; backend onaylamalı).
- Konum yoksa merkez, haritanın en son durduğu bölgenin merkezi; harita hiç durmadıysa açılış bölgesinin merkezi.

**Doğrulama**
DOGRULAMA_43

**Bilinen eksikler ve açık noktalar**
- Yol tarifi düğmeleri (kart ve detay) ve "Oyları göster" `App/`'te boş.
- Fotoğraf (`photoUrl`) için önbellek yok (`AsyncImage`); backend fotoğraf verince disk önbelleği ayrı iş.
- Sayfa büyük kademeye sürüklenirken yakalanan ara üst kenar değeri, nadiren pini bir kez gereksiz kaydırabilir
  (büyük kademede pinin örtülmesi kabul edildi).
- Liste açıkken haritaya dokunmak listeyi kapatır (sistem davranışı); istenmiyorsa ayrı karar gerekir.

**Sıradaki adım:** Rota planlama ("Yol tarifi al") ve oylar.

---

## Adım 42 — İstasyon detayı (StationDetailFeature)

**Tarih:** 2026-11-17

**Ne yapıldı**
- **Domain:** `StationDetail` (özet + adres, saatler, erişim, son başarılı şarj, soket grupları, tarifeler, olanaklar,
  puan; hesaplanan en yüksek güç, toplamlar, müsaitlik), `OpeningHours` (24 saat / haftalık aralıklar, IANA saat
  dilimi, "şu an açık mı" ve sonraki açılış/kapanış; gece yarısını geçen aralık, `24:00`), `StationAccess`,
  `ConnectorGroup`, `Tariff` (`Decimal` fiyatlar), `PaymentMethod`, `Amenity`, `RatingSummary`, `ChargingSpeed`
  (eşikler yalnızca Domain'de: `fastThresholdKw` 50, `ultraFastThresholdKw` 150), `StationRepositoryError`.
  `StationRepository.stationDetail(_:)`.
- **Servis:** `StationDetailDTO` (özet alanları ile detay alanları aynı nesnede) ve `StationDetailMapper`; fiyatlar
  dizgeden `Decimal`'e kayıpsız (`^\d+(\.\d+)?$`, geçersiz fiyat yanıtı geçersiz kılar); tanınmayan olanak, ödeme
  yöntemi ve konnektör türü atlanır. Fixture: 5 elle yazılmış zengin detay (`st_001`–`st_004`, `st_012`), diğer
  tüm istasyonlar (`dense` dahil) için kimlikten türetilen sabit tohumlu detay; tarihler şimdiye kaydırılır;
  detayın müsaitliği özettekiyle tutarlı. `SplitMix64` ortak dosyaya alındı.
- **Ekran:** `StationDetailView` + `StationDetailModel`: paylaş (`ShareLink`, ad/ağ/adres/Apple Haritalar bağlantısı)
  ve kapat, başlık, özet satırı (1–3 şimşek, en yüksek güç, müsaitlik noktası ve boş/toplam, en çok 3 olanak),
  "Yol tarifi al", bilgi kartı (çalışma durumu, erişim rozeti, göreli son şarj, adres + kopyala; kopyalanınca satır
  içi "Adres kopyalandı" ve hafif titreşim), soketler, tarifeler, olanaklar ("Oyları göster"), derecelendirme.
  Yükleniyor halinde başlık özetle hemen, gövde `.redacted(.placeholder)` iskelet; hata ve "Tekrar dene".
- **Sunum (`App/`):** `AppRouter.selectedStation`; `HomeMapView` seçimi `Binding<Station?>` ile dışarı verir
  (model içindeki seçim kaldırıldı). Detay sistem `.sheet`, `[.medium, .large]`, sürükleme göstergesi,
  `presentationBackgroundInteraction(.enabled(upThrough: .medium))`; içerik `.id(station.id)` ile başka pine
  dokununca kapanmadan yenilenir; boş haritaya dokunmak veya kapatmak seçimi kaldırır.
- **Ortak bileşenler (onaylı):** `PrimaryButton`'a isteğe bağlı `icon: AppIcon?`; `FloatingMapButton` artık yalnızca
  `AppIcon` alıyor (`systemImage` başlatıcısı kullanıcısı kalmadığı için kaldırıldı; ana sayfadaki profil, şimşek,
  yer imi ve konum düğmeleri taşındı, görünüm aynı). Düğmenin yüzeyi `floatingMapButtonSurface()` olarak açıldı;
  paylaş düğmesi (`ShareLink`) aynı görünümü bununla alıyor.
- **Metinler:** `vehicleSettings.connector.*` → `common.connector.*` (garaj da çevrildi, eski anahtarlar silindi);
  `stationDetail.*` Türkçe ve İngilizce.

**Dosyalar**
- Eklenen: `Docs/Design/istasyon-detay-referans.png` (proje sahibi),
  `Packages/Domain/Sources/OnsarjDomain/Models/{StationDetail,OpeningHours,ConnectorGroup,Tariff,Amenity,
  ChargingSpeed,StationRepositoryError}.swift`, `Packages/Domain/Tests/DomainTests/StationDetailTests.swift`,
  `Packages/Services/Sources/StationService/DTO/{StationDetailDTO,StationDetailMapper}.swift`,
  `Packages/Services/Sources/StationService/Fixtures/{FixtureStationDetailJSON,StationDetailGenerator,
  SplitMix64}.swift`, `Packages/Services/Tests/ServicesTests/StationDetailTests.swift`,
  `Packages/Features/Sources/StationDetailFeature/{StationDetailView,StationDetailModel,StationShareText,
  StationDetail+Presentation,StationDetailPreviews}.swift`,
  `Packages/Features/Sources/StationDetailFeature/Components/{DetailCard,StationSummaryRow,StationInfoCard,
  ConnectorsSection,TariffsSection,AmenitiesSection,StationDetailMetrics,StationDetailPlaceholder,
  PreviewStationDetails}.swift`, `Packages/Features/Tests/FeaturesTests/StationDetailModelTests.swift`,
  `OnsarjUITests/StationDetailPresentationTests.swift`
- Silinen: `Packages/Features/Sources/StationDetailFeature/StationDetailFeature.swift` (yer tutucu)
- Değişen: `Packages/Domain/Sources/OnsarjDomain/Protocols/StationRepository.swift`,
  `Packages/Services/Sources/StationService/DTO/{StationDTO,ChargingNetworkDTO}.swift`,
  `Packages/Services/Sources/StationService/Fixtures/{FixtureStationRepository,DenseStationGenerator}.swift`,
  `Packages/Core/Sources/DesignSystem/{AppIcon,SemanticColors}.swift`,
  `Packages/Core/Sources/DesignSystem/Components/{FloatingMapButton,PrimaryButton}.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`,
  `Packages/Features/Sources/HomeMapFeature/{HomeMapModel,HomeMapView}.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/RecenterButton.swift`,
  `Packages/Features/Sources/GarageFeature/Vehicle+Presentation.swift`,
  `Packages/Features/Tests/FeaturesTests/{HomeMapModelTests,StationFeedTests}.swift`,
  `App/{RootView,Navigation/AppRouter,Composition/AppDependencies}.swift`, `Docs/Backend/{stations,README}.md`,
  `PROGRESS.md`. (`Onsarj.xcodeproj`: `StationDetailFeature` ürününü proje sahibi bağladı.)

**Kararlar**
- **Sunum (2.9):** sistem `.sheet`, orta ve büyük kademe; orta kademede arka plan etkileşimi açık. iOS 18.5'te tam
  genişlik, iOS 26.3'te orta kademede kenarlardan içeride ("yüzen") çiziliyor; büyük kademede ikisi de tam genişlik
  (K-22'de bilinen sistem farkı, araç sayfalarında da kabul edildi). Sayfa açıkken başka pine dokununca sayfa
  kapanmadan yenileniyor (iki sürümde de doğrulandı).
- **Saat metni:** "Açık · Kapanış 22:00" / "Kapalı · Açılış 08:00" (proje sahibinin kararı; Türkçe ek hesaplanmaz).
  Saat istasyonun saat diliminde ve yerel biçimde; açılış/kapanış 12 saatten uzak ve başka bir gündeyse kısa gün adıyla
  ("Kapalı · Açılış Pzt 08:00").
- **Konnektör adları** `common.connector.*`; CCS1/CCS2 korunur (referanstaki "CCS" belirsiz).
- **Seçim** uygulama katmanında (`AppRouter.selectedStation`); detay sayfası kapanınca pin seçimi kalkar.
- **Yeni token'lar:** `positiveSubtle` (green50 / green950), `onPositiveSubtle` (green800 / green300),
  `cautionSubtle` (amber50 / amber950), `onCautionSubtle` (amber800 / amber300).
- **Soket rozeti** zemini müsaitlik renginin `StationDetailMetrics.availabilityBadgeOpacity` (0,16) tonu.

**Doğrulama**
- `Packages/Domain`: `swift build`, `swift test` 45/45 (yeni: hız eşikleri 49,9/50/149/150; grup müsaitliği 4/4,
  1/4, 0/4, bilinmiyor; toplamlar; "şu an açık mı": 24 saat, gün içi, gece yarısını geçen, kapalı gün, `24:00`).
- `Packages/Services`: `swift build`, `swift test` 76/76 (detay eşlemesi, `Decimal` kayıpsız, geçersiz fiyat, tanınmayan
  olanak, tarih kaydırma, özetle tutarlı müsaitlik, sabit tohumlu detay deterministik, bulunamayan istasyon),
  `swift build -c release` geçti. `Packages/Core`: `swift build`, `swift test` geçti.
- `./Tooling/Scripts/verify-ios.sh --package Features`: geçti. Uygulama Debug ve Release derlemesi geçti.
- `xcodebuild test` Features (iPhone SE, iOS 18.3): 82/82 (yeni `StationDetailModelTests` 4: başlık hemen,
  hata → tekrar dene, kopyalama panoya yazar, paylaşım metni ve URL kodlaması).
- UI: `StationDetailPresentationTests` iOS 18.5 ve 26.3, açık ve koyu temada geçti: pine dokununca orta kademe →
  sayfa açıkken diğer pine dokununca sayfa yenilenir → sürükleme göstergesinden büyük kademe → kapat (pin seçimi
  kalkar). Tüm UI test paketi (iOS 18.5): 15/15.
- Release (simülatör): `FixtureStationRepository`, `StationDetailGenerator`, `FixtureStationDetailJSON`, `SplitMix64`,
  `PreviewStationRepository`, `PreviewStationDetails` sembolleri 0; fixture adres dizgesi 0; `NoStationsRepository`
  ve `StationDetailView` mevcut.
- `swiftlint lint --strict`, `swift format lint --strict`: 0 ihlal.

**Bilinen eksikler ve açık noktalar**
- **Derin bağlantı yok:** paylaşım bağlantısı Apple Haritalar adresi; uygulama içi bağlantı (istasyonu uygulamada
  açan) ayrı iş.
- "Yol tarifi al" (`onDirections`) ve "Oyları göster" (`onShowReviews`) `App/`'te boş.
- **Seçili pin ve sayfa:** seçili pin, ana sayfanın alt sayfasının üstündeki alana göre ortalanıyor; detay sayfası
  büyük kademedeyken pin sayfanın altında kalıyor (orta kademede görünür).
- **Müsaitlik rengi eşlemesi** (`StationAvailability` → `Theme`) MapEngine ve StationDetailFeature'da ayrı ayrı
  duruyor; iki modülün ortak bağımlılığı Domain'i bilmeyen DesignSystem olduğu için ortak yere alınamadı.
- Kopyala ve "Oyları göster" bağlantıları `brandPrimary` (yeşil) renginde; referanstaki mavi bizim token'larımızda yok.
- Konum noktası, iOS 26 XCUITest hareket sınırı ve uzun UI test süresi: Adım 41'deki açık noktalar sürüyor.

**Sıradaki adım:** Rota planlama ("Yol tarifi al") ya da şimşek listesi.

---

## Adım 41 — Haritada şarj istasyonu pinleri ve kümeleri

**Tarih:** 2026-11-17

**Ne yapıldı**
- **Domain:** `GeoCoordinate`, `GeoBoundingBox` (içerme, ölçekleme; ters köşeli kutu çökmez), `StationAvailability`
  (`available | partial | unavailable | unknown`), `Station` (`network: ChargingNetwork`), `StationRepository`.
  Operatör ayrı tip değil: `ChargingNetwork`'e `logoURL` eklendi (proje sahibinin kararı).
- **Servis:** `StationDTO` ve `StationMapper` (tanınmayan müsaitlik `unknown`, aralık dışı koordinat hatası);
  `FixtureStationRepository` (tamamı `#if DEBUG`, JSON dizge → DTO → Domain, kutu süzmesi): elle yazılmış 49
  istasyon (Antalya 40, İstanbul 5, Ankara 4) ve `-onsarjStationScenario dense` ile sabit tohumlu 1000 istasyon.
  Ağ kimlikleri plan seçenekleri kataloğuyla aynı; katalog fixture'ına Shell Recharge (`net_shell`) eklendi.
  Görsel adresi doğrulaması `OnsarjCore.MediaURL`'e taşındı (araç ve istasyon eşleyicileri ortak kullanıyor).
- **Harita (`MapEngine`):** GeoJSON kaynağı + kaynak düzeyinde kümeleme + üç sembol katmanı (pinler, kümeler,
  seçili pin). Pin ve küme görselleri SwiftUI ile (`StationPinView`, `StationClusterView`) bir kez çizilip stile
  eklenir; ağ × müsaitlik × seçili ve küme yazısı başına önbellek, harita görseli ilk istediğinde üretilir. Logolar
  bir kez yüklenir; gelince o ağın görselleri yeniden çizilir. `MapView` dışa yalnızca Domain tipleriyle konuşur
  (`MapStations`: istasyonlar, seçili kimlik, kapanan alt şerit, `onStationTapped`, `onMapTapped`, `onCameraIdle`).
  Kümeye dokununca kümenin açıldığı yakınlaşmaya yumuşak geçiş. Kullanıcının konum noktası pinlerin üstünde.
- **Ana sayfa:** `StationFeed` (300 ms bekleme, önceki isteği iptal, görünen bölgenin 1,5 katını isteme, son 8 bölgeyi
  hatırlama, 3° boylam eşiği, kimliğe göre birleştirme). `HomeMapModel` depoyu `init` ile alır; pine dokununca seçim,
  harita pini alt sayfa ve butonların üstünde kalan alanın ortasına getirir, `onStationSelected` çağrılır (`App/`
  boş geçiyor); boş haritaya dokununca seçim kalkar.
- **Token:** `Palette.amber50…950`; `Theme.availabilityAvailable/Partial/Unavailable/Unknown`, `mapPinSurface`,
  `mapPinBorder`, `mapPinSelected` (iki temada green500), `mapClusterFill`, `onMapCluster`. Şimşek için mevcut
  `AppIcon.charger`.
- **Bulunan ve düzeltilen iki hata:** (1) Küre görünümünde Mapbox sınırlarında batı boylamı doğudan büyük gelebiliyor;
  `GeoBoundingBox.contains` aralık kurduğu için çöküyordu (karşılaştırmaya çevrildi, MapEngine kutuyu normalleştiriyor,
  test eklendi). (2) Kamera kullanıcıyı izlerken harita hiç boşta kalmıyor ve `onMapIdle` gelmiyordu; istasyonlar
  hiç yüklenmiyordu. İzleme sırasında görünen bölge kamera değiştikçe en sık saniyede bir bildiriliyor.

**Dosyalar**
- Eklenen: `Docs/Design/pin-taslak.png` (proje sahibi), `Docs/Backend/stations.md`,
  `Packages/Core/Sources/OnsarjCore/MediaURL.swift`, `Packages/Core/Tests/CoreTests/MediaURLTests.swift`,
  `Packages/Domain/Sources/OnsarjDomain/Models/{GeoCoordinate,GeoBoundingBox,Station,StationAvailability}.swift`,
  `Packages/Domain/Sources/OnsarjDomain/Protocols/StationRepository.swift`,
  `Packages/Domain/Tests/DomainTests/GeoBoundingBoxTests.swift`,
  `Packages/Services/Sources/StationService/DTO/{StationDTO,StationMapper}.swift`,
  `Packages/Services/Sources/StationService/Fixtures/{FixtureStationRepository,FixtureStationJSON,
  FixtureStationScenario,DenseStationGenerator}.swift`, `Packages/Services/Tests/ServicesTests/StationRepositoryTests.swift`,
  `Packages/MapboxKit/Sources/MapEngine/{MapStations,MapView+Stations}.swift`,
  `Packages/MapboxKit/Sources/MapEngine/Stations/{StationLayer,StationPinView,StationClusterView,StationImageFactory,
  StationImageKey}.swift`, `Packages/Features/Sources/HomeMapFeature/StationFeed.swift`,
  `Packages/Features/Tests/FeaturesTests/StationFeedTests.swift`, `OnsarjUITests/StationLayerPresentationTests.swift`
- Değişen: `CLAUDE.md` (5.6'ya `Docs/Design/` satırı, proje sahibinin izniyle), `Docs/Backend/{README,charging-networks}.md`,
  `Packages/Core/Sources/DesignSystem/{ColorPalette,SemanticColors}.swift`,
  `Packages/Domain/Sources/OnsarjDomain/Models/ChargingNetwork.swift`,
  `Packages/Services/Sources/StationService/DTO/{ChargingNetworkDTO,ChargingNetworkMapper}.swift`,
  `Packages/Services/Sources/StationService/Fixtures/FixtureChargingNetworkCatalog.swift`,
  `Packages/Services/Sources/VehicleService/DTO/VehicleMapper.swift`,
  `Packages/Services/Tests/ServicesTests/ChargingNetworkCatalogTests.swift`,
  `Packages/MapboxKit/Sources/MapEngine/MapView.swift`,
  `Packages/Features/Sources/HomeMapFeature/{HomeMapModel,HomeMapView}.swift`,
  `Packages/Features/Tests/FeaturesTests/HomeMapModelTests.swift`,
  `App/Composition/{AppDependencies,FixtureImageExporter}.swift`, `App/RootView.swift`, `PROGRESS.md`

**Kararlar**
- **Kümeleme yaklaşımı (2.9):** GeoJSON kaynağı `cluster` + sembol katmanları, pin görselleri stile eklenmiş görsel.
  View annotation seçilmedi: Mapbox belgesi görünüm ek açıklamalarını "genellikle 100'ün altında" görünüm için
  öneriyor, üst üste binme açıkken 250'nin üstünde performansın düştüğünü yazıyor; yerleşik kümelemesi de yok. Kaynaklar:
  docs.mapbox.com/ios/maps/guides/annotations/view-annotations/, docs.mapbox.com/ios/maps/examples/point-clustering/,
  SDK 11.33.1 kaynağı (`PointClusteringExample.swift`, `GeoJSONSource.swift`, `MapboxMap.getGeoJsonClusterExpansionZoom`,
  `TapInteraction`). CLAUDE.md 5.4 ile aynı.
- **Kümeleme ayarı:** birleşme yarıçapı 50 pt, kümeleme en fazla 14. yakınlaşmaya kadar (15 = sokak düzeyi).
- **Katman sırası:** Standard'ın `top` yuvası şehir ve semt adlarının altında kaldığı için katmanlar stilin en üstüne,
  konum noktasının (`puck`) altına eklenir.
- **İstek eşiği:** `StationFeed.maximumRequestSpanDegrees = 3` (boylam; ≈7. yakınlaşma). Bekleme 300 ms, istek kutusu
  1,5 kat, hatırlanan bölge 8.
- **Küme halesi** taslaktaki kaynak değerle %22 opaklık (onaylanan varsayımda %28 yazıyordu; proje sahibinin verdiği
  ölçü esas alındı). Rengi `availabilityAvailable`.
- **Küme yazısı:** taslakta 15 ve 18 pt kalın. 6.6 `Font.system(size:)`'ı yasakladığı için `Typography.buttonSmall`
  (15) ve `Typography.headline` (17) kalın kullanıldı; büyük kümede 1 pt fark var. Görseller `large` yazı boyutunda ve
  açık temada çizilir (pin renkleri iki temada aynı).
- `MapView.accessibilityIdentifier` (`onsarj.map`): UI testleri harita hareketlerini bununla yapıyor.

**Doğrulama**
- `Packages/Domain`: `swift build`, `swift test` 36/36. `Packages/Core`: `swift build`, `swift test` 28 + 10.
- `Packages/Services`: `swift build`, `swift test` 69/69, `swift build -c release` geçti.
- `./Tooling/Scripts/verify-ios.sh --package MapboxKit` ve `--package Features`: geçti.
- `xcodebuild test` Features (iPhone SE, iOS 18.3): 78/78 (yeni: `StationFeedTests` 4, seçim testi 1).
- Tüm UI test paketi (iPhone 16 Pro Max, iOS 18.5, konum izni verili): 14/14. `StationLayerPresentationTests`
  iOS 18.5 açık ve koyu temada 4/4; iOS 26.3 açık ve koyu temada sokak düzeyi testi geçti, uzaklaşma gerektiren 3 test
  atlandı (bkz. açık noktalar). Ekran görüntüleri: dört müsaitlik rengi ve logolar, şimşekli pin, seçili pin ve
  ortalama, seçimin kalkması, kümeler (2–9), kümeye dokununca yakınlaşma, `dense` senaryosunda kümeler ve kaydırma.
- `dense` (1000 istasyon) kaydırma: simülatörde gözlemde takılma yok; ölçüm (`XCTHitchMetric`) yalnızca iOS 26'da var ve
  orada hareketler haritaya ulaşmadığı için ölçülemedi. Cihazda Instruments ile ölçülmeli.
- Release (simülatör): `FixtureStationRepository`, `DenseStationGenerator`, `handwrittenJSON`, `FixtureImageExporter`
  sembolleri 0, fixture istasyon adları 0, `NoStationsRepository` mevcut. Logo kataloğu ayarsız Release'de
  `Assets.car`'a giriyor (4 logo); `EXCLUDED_SOURCE_FILE_NAMES = */DebugFixtures/*` ile girmiyor (`Assets.car` hiç
  oluşmuyor; uygulamanın kendi kataloğunda derlenen görsel yok). Satırı proje sahibi `Release.xcconfig`'e ekleyecek.
- `swiftlint lint --strict`, `swift format lint --strict`: 0 ihlal.
- Not: konum izni verili simülatörde harita kullanıcıyı izlerken sürekli hareket ettiği için XCUITest bazı adımlarda
  uygulamanın boşa çıkmasını ~15 dk bekliyor (test geçiyor, süre uzuyor).

**Bilinen eksikler ve açık noktalar**
- **Erişilebilirlik:** pinler ve kümeler stil katmanında çizildiği için VoiceOver'da erişilemez; Mapbox stil
  katmanlarına erişilebilirlik etiketi verilemiyor. Erişilebilir yol sonraki görevlerdeki **şimşek listesi** olacak.
- **Hata:** istasyon isteği hata verirse haritada o bölgenin pinleri gösterilmez, kullanıcıya hata çıkmaz; kayıt
  Telemetry bağlanınca eklenecek.
- **Logo alanı:** taslakta logonun arkasında açık gri bir iç daire görünüyor; bunun için token yok, logo beyaz
  dairenin içinde 34 pt'lik daireye kırpılıyor. İstenirse ayrı token eklenmeli.
- **Pin gölgesi** açık tema değeriyle çiziliyor (görseller tek kez, açık temada çizilir).
- **Konum noktası** izleme sırasında ekranın alt kısmında (y ≈ 700 pt / 956) duruyor; alt sayfa açıkken noktanın
  hemen üstü sayfayla kapanıyor. Bu davranış bu görevden önce de vardı; izleme kamerasına alt sayfa payı verilmesi
  ayrı iş.
- **iOS 26 UI testi:** XCUITest'in iki parmakla dokunuş, kıstırma ve sürükleme hareketleri iOS 26.3 simülatöründe
  Mapbox haritasına ulaşmıyor; uzaklaşma gerektiren üç test orada atlanıyor (sokak düzeyi testi iki sürümde koşuyor).
- `onStationSelected` `App/`'te boş; istasyon detayı sonraki görev.

**Sıradaki adım:** İstasyon detayı sayfası (pine dokununca) ve şimşek listesi.

---

## Adım 40 — Araçlarınız ve Araç ekle (GarageFeature)

**Tarih:** 2026-11-15

**Ne yapıldı**
- **Önceki görevden kalanlar:** `SwipeBackProbeTests` silindi. Varsayılan araç silinince kalanlardan en son
  eklenen varsayılan olur (fixture uyguluyor, `vehicles.md` açık noktası kapandı). `ValueEditorSheet.initialText`
  kaldırıldı: geçersiz hal önizlemesi tüketimi aralık dışında (60) olan bir önizleme aracıyla kuruluyor.
- **Domain:** `VehicleBrand`, `VehicleModel`, `VehicleVariant`, `VehicleCatalog` protokolü;
  `VehicleRepository.addVehicle(variantID:)` ve `setDefaultVehicle(_:)`; hata `variantNotFound`,
  `invalidValue(.isDefault)`; `DrivingProfile.defaultMaxSpeedKmh` (120).
- **Servis:** katalog DTO'ları ve `VehicleCatalogMapper`; `FixtureVehicleCatalog` (10 marka, 20 model, 22 varyant;
  değerler örnek). `CreateVehicleRequestDTO` (`POST /vehicles`), varsayılan için `PATCH` gövdesine `isDefault`.
  Fixture backend aracı varyanttan oluşturuyor, varsayılanı tek tutuyor.
- **Ekranlar:** `GarageView` (kök, iki başlangıç), Araçlarınız (`VehicleListPage`, etkin araçta çerçeve),
  markalar (arama, logo yoksa araç simgesi, "N model"), modeller, varyantlar (onaysız ekleme, eklerken
  diğer satırlar pasif). `GarageModel`, `AddVehicleModel` (katalog yanıtları bellekte).
- **Ortak:** `SearchText` (`OnsarjCore`; şarj ağı fixture'ındaki arama anahtarı buraya taşındı, iki yer
  kullanıyor; yer tutucu `OnsarjCore.swift` silindi). `SearchField` (`DesignSystem`; proje sahibinin onayıyla
  `NetworkSearchField`'dan taşındı). `AppIcon.vehicle` (`car.fill`, iOS 13).
- **App:** `AppRouter.garage` (`GaragePresentation`), `onSwitchVehicle` ve `onAddVehicle` bağlandı; garaj ve
  ayarlar kapanınca kart yenileniyor (`vehiclesDidChange`). Release'de `EmptyVehicleCatalog`.

**Dosyalar**
- Eklenen: `Packages/Core/Sources/OnsarjCore/SearchText.swift`, `Packages/Core/Tests/CoreTests/SearchTextTests.swift`,
  `Packages/Core/Sources/DesignSystem/Components/SearchField.swift`,
  `Packages/Domain/Sources/OnsarjDomain/Models/VehicleCatalogModels.swift`,
  `Packages/Domain/Sources/OnsarjDomain/Protocols/VehicleCatalog.swift`,
  `Packages/Services/Sources/VehicleService/DTO/{VehicleCatalogDTOs,VehicleCatalogMapper}.swift`,
  `Packages/Services/Sources/VehicleService/Fixtures/{FixtureVehicleCatalog,FixtureVehicleCatalogJSON}.swift`,
  `Packages/Services/Tests/ServicesTests/VehicleCatalogTests.swift`,
  `Packages/Features/Sources/GarageFeature/{GarageView,GarageModel,AddVehicleModel,VehicleListPage,BrandListPage,
  ModelListPage,VariantListPage}.swift`,
  `Packages/Features/Sources/GarageFeature/Components/{CatalogList,VehicleListCard}.swift`,
  `Packages/Features/Tests/FeaturesTests/GarageModelTests.swift`, `OnsarjUITests/GaragePresentationTests.swift`,
  `Docs/Backend/vehicle-catalog.md`
- Silinen: `OnsarjUITests/SwipeBackProbeTests.swift`, `Packages/Core/Sources/OnsarjCore/OnsarjCore.swift`,
  `Packages/Services/Sources/StationService/Fixtures/NetworkSearchKey.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/Components/NetworkSearchField.swift`
- Değişen: `Packages/Domain/Sources/OnsarjDomain/{Protocols/VehicleRepository,Models/VehicleRepositoryError,
  Models/DrivingProfile}.swift`, `Packages/Services/Sources/VehicleService/DTO/{VehicleDTO,VehicleRequestDTOs}.swift`,
  `Packages/Services/Sources/VehicleService/Fixtures/{FixtureVehicleRepository,FixtureVehicleBackend}.swift`,
  `Packages/Services/Sources/StationService/Fixtures/FixtureChargingNetworkCatalog.swift`,
  `Packages/Services/Tests/ServicesTests/{VehicleRequestDTOTests,ChargingNetworkCatalogTests}.swift`,
  `Packages/Features/Sources/GarageFeature/{VehicleSettingsModel,ValueEditorSheet,Vehicle+Presentation}.swift`,
  `Packages/Features/Sources/GarageFeature/Components/{NoticeBanner,PreviewGarageSources}.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/PreviewVehicleSources.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/NetworkPickerView.swift`,
  `Packages/Features/Tests/FeaturesTests/TestVehicles.swift`, `Packages/Core/Sources/DesignSystem/AppIcon.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`, `App/Navigation/AppRouter.swift`,
  `App/RootView.swift`, `App/Composition/AppDependencies.swift`, `Docs/Backend/{README,vehicles}.md`, `PROGRESS.md`

**Kararlar**
- **Sunum (2.9):** sistem `.sheet`; `GarageView` kademeleri kendisi yönetir (`presentationDetents(_:selection:)`).
  Araçlarınız, sayfanın ölçtüğü ideal yükseklikte (üst çubuk + kartlar + düğme + alt güvenli alan) açılır;
  yığına sayfa eklenince `.large`'a, geri dönünce yeniden içerik yüksekliğine geçer. Kartın "Araç ekle"sinden
  yalnızca `.large`. iOS 18.5 ve 26.3'te çalıştırılıp ekran görüntüleriyle karşılaştırıldı.
  Davranış iki sürümde tutarlı: içerik yüksekliği doğru ölçülüyor (bir ve iki araçla, kesilme yok), "Yeni araç ekle"
  tam yüksekliğe çıkıyor, geri dönüş yeniden iniyor. Tek fark sistem görünümü: iOS 26.3'te içerik yüksekliğindeki
  sayfa kenarlardan içeride ("yüzen") çiziliyor, 18.5'te tam genişlik; tam yükseklikte ikisi de tam genişlik
  (K-22'deki davranış; değer modalında kabul edilen farkla aynı).
- **Varsayılan araç `PATCH /vehicles/{id}` ile** (`{"isDefault": true}`), ayrı uç nokta yok; `false` reddedilir.
- **Silinen varsayılan araç:** kalanlardan en son eklenen varsayılan olur (proje sahibinin kararı; backend kuralı).
- **Ortak metin taşımaları:** `networks.noResults` → `common.noResults` (ağ seçici, markalar);
  `vehicleSettings.saveFailed` → `common.saveFailed` (araç ayarları, Araçlarınız).
- `garage.modelCount %lld` anahtarı String Catalog çoğul biçimindedir; çoğul için anahtar `%lld` taşır
  (Türkçede tek biçim "N model", İngilizcede "1 model" / "N models").
- Profil adı karşılaştırmasında Türkçe `I/ı`, `İ/i` kuralı onaylandı (Adım 39).

**Doğrulama**
- `Packages/Core`: `swift build`, `swift test` 26/26.
- `Packages/Domain`: `swift build`, `swift test` 31/31.
- `Packages/Services`: `swift build`, `swift test` 62/62, `swift build -c release` geçti.
- `./Tooling/Scripts/verify-ios.sh --package Features`: geçti. Uygulama Debug derlemesi geçti.
- `xcodebuild test` Features (iPhone SE, iOS 18.3): 73/73.
- `GaragePresentationTests` (2 test) iOS 18.5'te geçti: karttaki adla Araçlarınız → "Yeni araç ekle" → Togg → T10X
  → V1 RWD → kart "Togg T10X"; Araçlarınız'dan BYD → kart "BYD Dolphin"; `noVehicles` ile "Araç ekle" doğrudan
  markaları açıyor, geri düğmesi yok, "BYD" araması yalnızca BYD'yi bırakıyor.
- iOS 26.3, tüm UI test paketi (10 test): garaj (2), araç ayarları (2), plan seçenekleri (2), arama (2) ve
  başlangıç testleri geçti.
- Uygulama Release: `FixtureVehicleCatalog`, `fixtureVehicleCatalogJSON`, `FixtureVehicleBackend`,
  `FixtureVehicleRepository`, `PreviewGarageRepository` sembolleri 0; `variant_togg` dizgesi 0; `GarageView` ve
  `EmptyVehicleCatalog` mevcut.
- `swiftlint lint --strict`, `swift format lint --strict`: 0 ihlal.

**Bilinen eksikler ve açık noktalar**
- **Açık nokta:** Kayıt akışı yeniden giriş noktası olduğunda kenardan kaydırarak geri dönme, o akışın kendi UI
  testi olarak yazılacak (`SwipeBackProbeTests` silindi; `RootView.opensMapOnLaunch` hâlâ `true`).
- **Geçici:** katalog ve araç değişiklikleri yalnızca bellekte; uygulama yeniden açılınca fixture'a döner.
- Katalog logoları ve görselleri `null`; eklenen Togg aracı görselsiz (BYD fixture aracının görseli bir Togg
  çizimi, Adım 35'ten bilinen tutarsızlık).
- Görselsiz araç kartı görselli karttan alçak (görsel alanı gizleniyor).
- Araçlarınız'da silme ve düzenleme yok (ayarlar sayfasında).

**Sıradaki adım**
- İstasyon katmanı (CLAUDE.md 5.4) veya kayıt akışının yeniden giriş noktası olması.

---

## Adım 39 — Araç ayarları ve sürüş profilleri (GarageFeature)

**Tarih:** 2026-11-15

**Ne yapıldı**
- **Ortak metinler (0):** `common.back`, `common.close`, `common.retry`, `common.search`, `common.save`,
  `common.cancel`, `common.delete` eklendi; ekranlar arası paylaşılan kullanımlar bunlara taşındı, eski
  anahtarlar silindi (taşıma tablosu aşağıda).
- **K-26 (1):** `CLAUDE.md` 9.1'e K-26 ve ek notu, 5.6'ya `Docs/Backend/` satırı eklendi (proje sahibinin izniyle).
- **Domain:** `DrivingProfile` (sınırlar: tüketim 5,0…50,0, hız 50…250, ad ≤ 40 ve araçta benzersiz),
  `DrivingProfileDraft`, `VehicleUpdate`, `VehiclePaint` (8 boya), `VehicleRepositoryError`; `Vehicle`'a
  `drivingProfiles`, `activeProfileID`, `activeProfile`, `batteryDegradationPercent` (aralık 0…50) eklendi,
  `consumptionWhPerKm` ve `rangeKm` kaldırıldı. Menzil: `kapasite × sağlık × yüzde ÷ etkin tüketim`
  (fixture %30 → 97 km). `VehicleRepository`'ye beş yazma işlemi.
- **Servis:** DTO'ya profiller ve `activeProfileId`; istek DTO'ları `UpdateVehicleRequestDTO`
  (etkin profil de bununla), `DrivingProfileRequestDTO`. `FixtureVehicleRepository` artık `actor`;
  `FixtureVehicleBackend` istekleri bir backend gibi doğrulayıp bellekteki DTO'ya uygular.
- **Ekranlar:** araç ayarları (görsel, profil çipleri, tüketim/hız, ayrıntılar, boya, "Aracı sil" + onay),
  değer modalı, konnektör türleri, sürüş profilleri listesi (kaydırarak sil), profil formu. Anlık seçimler
  hata olursa geri döner ve "Değişiklik kaydedilemedi" bildirilir.
- **Ana sayfa kartı:** alt başlık etkin profil adı; menzil yeni hesap; dişli aracın kimliğini verir; ayarlar
  kapanınca kart yenilenir (`vehicleRevision`), araç silindiyse "Araç ekle".
- **DesignSystem (proje sahibinin onayıyla):** `ModalHeader`, `WrappingHStack`, `SelectableChip`,
  `AddRowButton`/`InsetDivider` `RoutePlanningFeature`'dan taşındı; iki özellik de bunları kullanıyor.
  `AppIcon.disclosure` (`chevron.right`, iOS 13) eklendi.
- `Docs/Backend/` açıldı: `README.md`, `vehicles.md`, `route-preferences.md`, `charging-networks.md`.

**Metin anahtarı taşımaları**

| Eski | Yeni | Kullanan ekranlar |
|---|---|---|
| `signup.phone.accessibility.back` ("Geri dön") | `common.back` ("Geri") | Telefon, SMS kodu, ad ekranları; plan seçenekleri ve garaj üst çubuğu |
| `search.close` | `common.close` | Arama; plan seçenekleri ve garaj üst çubuğu |
| `vehicleCard.retry` | `common.retry` | Araç kartı, ağ seçici, araç ayarları |
| `search.submit` | `common.search` | Arama "Ara" düğmesi, ağ seçici yer tutucusu |
| `search.delete` | `common.delete` | Arama geçmişi, profil listesi, araç silme onayı |

`home.search.placeholder` ana sayfa ve arama sayfasında aynı soruyu sorduğu için ortak bırakıldı.

**Dosyalar**
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/{DrivingProfile,DrivingProfileDraft,VehicleUpdate,
  VehiclePaint,VehicleRepositoryError}.swift`, `Packages/Domain/Tests/DomainTests/DrivingProfileTests.swift`,
  `Packages/Services/Sources/VehicleService/DTO/VehicleRequestDTOs.swift`,
  `Packages/Services/Sources/VehicleService/Fixtures/FixtureVehicleBackend.swift`,
  `Packages/Services/Tests/ServicesTests/{FixtureVehicleWriteTests,VehicleRequestDTOTests}.swift`,
  `Packages/Features/Sources/GarageFeature/{VehicleSettingsView,VehicleSettingsPage,VehicleSettingsModel,
  ValueEditor,ValueEditTarget,ValueEditorSheet,ConnectorTypesView,DrivingProfilesView,DrivingProfileForm,
  DrivingProfileFormView,Vehicle+Presentation}.swift`,
  `Packages/Features/Sources/GarageFeature/Components/{SettingsRow,ValueInputField,PaintPicker,NoticeBanner,
  PreviewGarageSources}.swift`, `Packages/Features/Tests/FeaturesTests/{TestVehicles,
  VehicleSettingsModelTests}.swift`, `Packages/Core/Sources/DesignSystem/Components/{ModalHeader,
  SelectableChip,AddRowButton}.swift`, `OnsarjUITests/VehicleSettingsPresentationTests.swift`,
  `Docs/Backend/{README,vehicles,route-preferences,charging-networks}.md`
- Taşınan: `RoutePlanningFeature/Components/WrappingHStack.swift` → `DesignSystem/Components/WrappingHStack.swift`
- Silinen: `Packages/Features/Sources/GarageFeature/GarageFeature.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/Components/ModalHeader.swift`
- Değişen: `CLAUDE.md` (5.6, K-26), `Packages/Domain/Sources/OnsarjDomain/Models/Vehicle.swift`,
  `Packages/Domain/Sources/OnsarjDomain/Protocols/VehicleRepository.swift`,
  `Packages/Domain/Tests/DomainTests/VehicleTests.swift`,
  `Packages/Services/Sources/VehicleService/DTO/{VehicleDTO,VehicleMapper}.swift`,
  `Packages/Services/Sources/VehicleService/Fixtures/FixtureVehicleRepository.swift`,
  `Packages/Services/Tests/ServicesTests/VehicleMapperTests.swift`,
  `Packages/Features/Sources/HomeMapFeature/{HomeMapView,VehicleCardModel}.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/{VehicleCard,HomeSheetActions,PreviewVehicleSources}.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/{PlanOptionsPage,ChargingNetworksView,NetworkPickerView}.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/Components/{AvoidanceChips,NetworkRow,NetworkSearchField}.swift`,
  `Packages/Features/Sources/{AuthFeature/PhoneEntryView,AuthFeature/VerificationCodeView,AuthFeature/NameEntryView,
  SearchFeature/SearchView,SearchFeature/Components/SearchTopBar}.swift`,
  `Packages/Features/Tests/FeaturesTests/VehicleCardModelTests.swift`,
  `Packages/Core/Sources/DesignSystem/{AppIcon,Components/ScreenHeader}.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`,
  `App/Navigation/AppRouter.swift`, `App/RootView.swift`, `App/Composition/AppDependencies.swift`,
  `OnsarjUITests/{PlanOptionsPresentationTests,SwipeBackProbeTests}.swift`, `PROGRESS.md`
- Proje sahibi uygulama hedefine `GarageFeature` ürününü bağladı.

**Kararlar**
- **K-26** (proje sahibi) ve ek notu: DTO/fixture değişikliği aynı görevde `Docs/Backend/`'i günceller.
- **Ortak bileşenler `DesignSystem`'e taşındı** (proje sahibinin cevabı): kopyalamak 2.4'e aykırıydı.
- **Değer modalı sunumu (2.9):** sistem `.sheet`, içeriğin ölçülen yüksekliğinde (`presentationDetents(.height)`),
  görünür tutamaç; plan seçenekleri ve aramayla aynı yaklaşım. İçerik sürümler arasında aynı; iOS 26'da
  kısa sayfalar sistem gereği kenarlardan içeride ("yüzen") çizilir (K-22'deki davranış), iOS 18'de tam
  genişlik. Değer modalı kısa ömürlü bir giriş olduğu ve aşağı çekip kapatma gerektiği için kabul edildi;
  birebir aynılık istenirse karar proje sahibinde.
- **Etkin profil `PATCH /vehicles/{id}` ile** (`activeProfileId`): ayrı uç nokta açılmadı.
- **Takma ad:** boş dizge takma adı kaldırır; JSON'da `nil` alanlar yazılmadığı için "değişmesin" ile
  "kaldır" böyle ayrılır.
- Profil adı benzersizliği Türkçe `I/ı`, `İ/i`'yi aynı sayar (İngilizce "HIGHWAY"/"highway" de aynı kalsın diye).
- Kayıt başarısızsa değer modalı kapanır, değer eski haliyle kalır ve bildirim gösterilir; profil formu açık kalır.

**Doğrulama**
- `Packages/Domain`: `swift build`, `swift test` 31/31.
- `Packages/Services`: `swift build`, `swift test` 52/52, `swift build -c release` geçti.
- `./Tooling/Scripts/verify-ios.sh --package Features`: geçti. Uygulama Debug derlemesi geçti.
- `xcodebuild test` Features (iPhone SE, iOS 18.3): 65/65.
- `VehicleSettingsPresentationTests` (2 test) iOS 18.5'te geçti: dişliyle açılış, "Otoyol" çipi → kartta
  "Otoyol" ve ≈84 km (önce "Standart", 97 km), değer modalında geçersiz değer "5 ile 50 arasında bir değer gir" ve
  pasif Kaydet, 18,5 kaydı, aracı sil + onay → kart "Araç ekle".
- iOS 26.3, tüm UI test paketi: garaj (2), plan seçenekleri (2), arama (2) ve başlangıç testleri geçti.
  `SwipeBackProbeTests` (5) başarısız: testler kayıt akışının ilk ekranından başlıyor, uygulama ise Adım 27'den
  beri doğrudan haritayla açılıyor (`opensMapOnLaunch = true`). Bu adımdan bağımsız, önceden var olan durum;
  dosyada yalnızca "Geri dön" → "Geri" etiketi güncellendi.
- Uygulama Release: `FixtureVehicleRepository`, `FixtureVehicleBackend`, `FixtureChargingNetworkCatalog`,
  `PreviewGarageRepository` sembolleri 0; `prof_fixture` dizgesi 0; `VehicleSettingsView` mevcut.
- `swiftlint lint --strict`, `swift format lint --strict`: 0 ihlal.

**Bilinen eksikler**
- **Geçici:** Fixture değişiklikleri yalnızca bellektedir; uygulama yeniden açılınca araç fixture'a döner (K-26).
- Çevrimdışı davranış (son alınan aracın kullanılması) bu görevin dışında; K-26 açık noktası.
- "Araç" satırı ve profil adı gibi veriler arayüzde olduğu gibi gösterilir (marka/model çevrilmez).
- Görselli önizleme gerçek adres olmadığı için görselsiz çizilir; görsel simülatörde fixture'dan görünüyor.
- `ValueEditorSheet`'in `initialText` parametresini yalnızca önizleme kullanıyor.
- Silinen araç varsayılansa yeni varsayılanın seçimi backend'e ait (`vehicles.md` açık nokta).
- Araç değiştirme ("⌄") ve "Araçlarınız" ekranı yok.

**Sıradaki adım**
- "Araçlarınız" ekranı ve araç değiştirme; ya da istasyon katmanı.

---

## Adım 38 — Plan seçenekleri düzeltmeleri: X, özet düzeni, güçlü tercih kaldırıldı

**Tarih:** 2026-11-15

**Ne yapıldı**
- Plan seçenekleri başlığındaki "Tamamlandı" kaldırıldı; yerine alt sayfalardaki yuvarlak X (`ModalCloseButton`).
- Şarj ağları özeti yeniden düzenlendi: "Tercih edilen" ve "Kaçınılan" küçük başlık (`caption`, `textSecondary`),
  altında virgülle ayrılmış ağ adları (en çok 2 satır, "…"); iki grup ince bir çizgiyle ayrılıyor (ikisi de doluysa).
- **Güçlü tercih (kalp) tamamen kaldırıldı** (proje sahibinin kararı): `NetworkPreference` silindi,
  `RoutePreferences.preferredNetworks` artık `[ChargingNetwork.ID]`, `toggleStrong` yok. Şarj ağları sayfasındaki
  kalp düğmesi ve `StrongPreferenceToggleStyle` silindi. `AppIcon`'dan `preference`, `strongPreference` ve yalnızca
  özetteki kalp için eklenen `image` erişimcisi kaldırıldı.
- Tercih deposu eski kayıt biçimini (`{"id", "isStrong"}`) okuyabiliyor, yalnızca kimliği alıyor; yeni kayıt düz dizge.
- Metinler: `plan.done`, `plan.networks.preferredSummary`, `plan.networks.avoidedSummary`,
  `plan.networks.accessibility.strong`, `networks.accessibility.strong` silindi; `plan.networks.preferred`
  ("Tercih edilen"), `plan.networks.avoided` ("Kaçınılan") eklendi; `networks.preferred.note` kalp cümlesi çıkarılarak
  "Planlamada önceliklendirilir." oldu.

**Dosyalar**
- Silinen: `Packages/Domain/Sources/OnsarjDomain/Models/NetworkPreference.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/Components/StrongPreferenceToggleStyle.swift`
- Değişen: `Packages/Domain/Sources/OnsarjDomain/Models/RoutePreferences.swift`,
  `Packages/Domain/Tests/DomainTests/RoutePreferencesTests.swift`,
  `Packages/Services/Sources/RoutePlanningService/UserDefaultsRoutePreferencesStore.swift`,
  `Packages/Services/Tests/ServicesTests/RoutePreferencesStoreTests.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/{PlanOptionsView,PlanOptionsPage,ChargingNetworksView,
  RoutePreferencesModel,RoutePreferences+Presentation}.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/Components/{ModalHeader,NetworkRow,NetworkSummary,
  PreviewRoutePlanningSources}.swift`, `Packages/Features/Tests/FeaturesTests/RoutePreferencesModelTests.swift`,
  `Packages/Core/Sources/DesignSystem/AppIcon.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`,
  `OnsarjUITests/PlanOptionsPresentationTests.swift`, `PROGRESS.md`

**Kararlar**
- Güçlü tercihin tamamen kaldırılması (Domain modeli dahil) proje sahibinin kararı; Android tarafının da aynı
  modele uyması gerekir.
- Adım 37'deki karşılaştırma görüntüsünde görünen gri ikinci segment, 2.9 doğrulaması için geçici konan sistem
  `Picker`'ıydı; uygulamada yoktur.

**Doğrulama**
- `Packages/Domain`: `swift test` 18/18. `Packages/Services`: `swift test` 38/38 (eski biçim testi yeni),
  `swift build -c release` geçti. `Packages/Core`: `swift build` geçti.
- `xcodebuild test` Features (iPhone SE, iOS 18.3): 48/48.
- `PlanOptionsPresentationTests` (2 test): iOS 18.5 ve 26.3'te geçti. Akışa kaçınılan ağ ekleme eklendi; özet, X ile
  kapanma ve yeniden açılışta korunma doğrulandı.
- `swiftlint lint --strict`, `swift format lint --strict`: 0 ihlal.

**Bilinen eksikler**
- Adım 37'deki diğer eksikler geçerli ("Kaçınılıyor" kapsülü dolgusuz, ad çözümü hatası ayrımı, fixture geçici).

**Sıradaki adım**
- İstasyon katmanı veya rota planlama isteğinin tercihleri taşıması (K-10).

---

## Adım 37 — Plan seçenekleri ve şarj ağları (RoutePlanningFeature)

**Tarih:** 2026-11-15

**Ne yapıldı**
- Domain: `ChargeStopStrategy`, `RouteAvoidance`, `ChargingNetwork` (`ID` sarmalayıcı), `NetworkPreference`,
  `RoutePreferences` (değişmez: bir ağ iki listede birden olamaz, tekrar eklenmez; `init` de düzeltir) ve
  `RoutePreferencesStoring`, `ChargingNetworkCatalog` protokolleri.
- Servisler: `UserDefaultsRoutePreferencesStore` (batarya deposuyla aynı yaklaşım; tek anahtar
  `onsarj.routePreferences`, enum'lar dizge olarak); `FixtureChargingNetworkCatalog` (tamamı `#if DEBUG`, JSON → DTO →
  `ChargingNetworkMapper`, 15 ağ). Arama Türkçe kurallarla büyük/küçük harf ve aksan duyarsız "içerir"
  (`NetworkSearchKey`), sonuç Türkçe alfabe sırasıyla.
- Özellik: `PlanOptionsView` (kök, kendi `NavigationStack`'i), `PlanOptionsPage`, `ChargingNetworksView`,
  `NetworkPickerView` (iki kip). `RoutePreferencesModel` üç sayfada paylaşılıyor; her değişiklik bir kez ve sırayla
  `save` ediliyor, sonucu değiştirmeyen işlem kaydedilmiyor. `NetworkPickerModel`: 300 ms bekleme, `task(id:)` ile eski
  istek iptali, yükleniyor / sonuç yok / hata + "Tekrar dene".
- DesignSystem: `SegmentedControl` bileşeni; `AppIcon`'a 9 simge ve `Text` içinde kullanmak için `image` erişimcisi.
- App: `AppRouter.isPlanOptionsPresented`, `RootView` sunumu (`onOptions` bağlandı), `AppDependencies`'e tercih deposu
  ve katalog (Release'de `NoChargingNetworksCatalog`).
- `OnsarjUITests/PlanOptionsPresentationTests`: aç → seç → ağ ekle → güçlü tercih → kapat → uygulamayı yeniden aç →
  seçimler korunuyor; X ve aşağı çekme ile kapanma. Test sonunda tercihleri varsayılana döndürüyor.

**Dosyalar**
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/{ChargeStopStrategy,RouteAvoidance,ChargingNetwork,
  NetworkPreference,RoutePreferences}.swift`, `Packages/Domain/Sources/OnsarjDomain/Protocols/{RoutePreferencesStoring,
  ChargingNetworkCatalog}.swift`, `Packages/Domain/Tests/DomainTests/RoutePreferencesTests.swift`,
  `Packages/Services/Sources/RoutePlanningService/UserDefaultsRoutePreferencesStore.swift`,
  `Packages/Services/Sources/StationService/DTO/{ChargingNetworkDTO,ChargingNetworkMapper}.swift`,
  `Packages/Services/Sources/StationService/Fixtures/{FixtureChargingNetworkCatalog,NetworkSearchKey}.swift`,
  `Packages/Services/Tests/ServicesTests/{RoutePreferencesStoreTests,ChargingNetworkCatalogTests}.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/{PlanOptionsView,PlanOptionsPage,ChargingNetworksView,
  NetworkPickerView,RoutePreferencesModel,NetworkPickerModel,RoutePreferences+Presentation}.swift`,
  `Packages/Features/Sources/RoutePlanningFeature/Components/{ModalHeader,WrappingHStack,AvoidanceChips,
  StrongPreferenceToggleStyle,NetworkRow,NetworkSummary,NetworkSearchField,PickerRow,
  PreviewRoutePlanningSources}.swift`, `Packages/Features/Tests/FeaturesTests/RoutePreferencesModelTests.swift`,
  `Packages/Core/Sources/DesignSystem/Components/SegmentedControl.swift`,
  `OnsarjUITests/PlanOptionsPresentationTests.swift`
- Değişen: `Packages/Core/Sources/DesignSystem/AppIcon.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`, `App/Navigation/AppRouter.swift`,
  `App/RootView.swift`, `App/Composition/AppDependencies.swift`, `PROGRESS.md`
- Silinen: `Packages/Features/Sources/RoutePlanningFeature/RoutePlanningFeature.swift`,
  `Packages/Services/Sources/RoutePlanningService/RoutePlanningService.swift`,
  `Packages/Services/Sources/StationService/StationService.swift`
- Proje sahibi uygulama hedefine `RoutePlanningFeature`, `RoutePlanningService`, `StationService` ürünlerini bağladı.

**Kararlar**
- **Segment denetimi: kendi `SegmentedControl`'ümüz (2.9).** Sistem `Picker(.segmented)` geçici olarak kendi
  denetimimizin altına konup iOS 18.5 ve 26.3'te ekran görüntüsüyle karşılaştırıldı, sonra kaldırıldı. Sistem denetimi
  iki sürümde farklı çiziliyor (18.5: ayırıcılı yuvarlak dikdörtgen; 26.3: ayırıcısız kapsül). İkisinde de seçili parça
  beyaz ve dolgusuz, yazı küçük ve sabit. Tasarımın istediği belirgin dolgu yalnızca uygulama geneli
  `UISegmentedControl.appearance()` ile verilebiliyor. Bizimki: `backgroundCard` yol, seçili parça `actionPrimary` /
  `onActionPrimary`, eşit genişlik, büyük yazıda sarar, VoiceOver'da her parça düğme + "seçili".
- **Sunum:** arama sayfasıyla aynı sistem `.sheet` (görünür tutamaç). Üst çubuk sistem gezinme çubuğu değil,
  özelliğe ait `ModalHeader` (sürümler arası aynı görünüm; `hidesNavigationBar()` ile kenardan kaydırarak geri açık).
- **Simgeler (SF Symbols, iOS 17'de var):** `back` `chevron.left` (13), `preference` `heart` (13),
  `strongPreference` `heart.fill` (13), `remove` `xmark` (13), `checkmark` `checkmark` (13), `avoidTolls`
  `creditcard` (13), `avoidHighways` `road.lanes` (16), `avoidFerries` `ferry` (16), `avoidBorders` `flag` (13).
- **Yeniden kullanılan metinler:** geri `signup.phone.accessibility.back`, kapat `search.close`, tekrar dene
  `vehicleCard.retry`, arama yer tutucusu `search.submit` ("Ara"). Bu yüzden `networks.retry` eklenmedi.
  VoiceOver için `networks.accessibility.strong`, `networks.accessibility.remove`,
  `plan.networks.accessibility.strong` eklendi.
- Saklama: tanınmayan kaçınma değeri atlanır; tanınmayan durak stratejisi `optimal`'e düşer; kayıtta iki listede
  geçen ağ yalnızca tercih edilenlerde kalır.
- Yeni renk token'ı eklenmedi.

**Doğrulama**
- `Packages/Domain`: `swift build`, `swift test` 19/19.
- `Packages/Services`: `swift build`, `swift test` 37/37, `swift build -c release` geçti.
- `./Tooling/Scripts/verify-ios.sh --package Features`: geçti.
- `xcodebuild test` Features (iPhone SE, iOS 18.3): 48/48 (7 yeni).
- `PlanOptionsPresentationTests` (2 test): iOS 18.5, 26.3, 27.0'da geçti; tercihler yeniden açılışta korunuyor.
- Uygulama Release: `FixtureChargingNetworkCatalog` sembolü 0, `NetworkSearchKey` 0, "CHARGING TOGETHER" dizgesi 0
  (Debug'da 54 sembol); `UserDefaultsRoutePreferencesStore` mevcut.
- `swiftlint lint --strict`, `swift format lint --strict`: 0 ihlal.

**Bilinen eksikler**
- **Geçici, silinecek:** `StationService/Fixtures/` (katalog ve arama anahtarı), backend gelince (K-23).
- Katalog ad çözümünde hata alırsa kayıtlı ağlar "Bilinmeyen ağ" görünür (ağ hatası ile silinmiş ağ ayrılmıyor).
- "Kaçınılıyor" kapsülü dolu değil, onay simgeli kırmızı çerçeve: kırmızı dolgu için uygun token yok.
- Kaçınma çiplerinden feribot çipi simgesi nedeniyle birkaç nokta daha yüksek.
- `ModalHeader` `ScreenHeader`'a benziyor; başka modal da gerekirse `DesignSystem`'e taşınabilir.
- `xxxLarge` / iPhone SE matrisi önizlemede yazıldı; Xcode kanvasında gözle kontrol edilecek.

**Sıradaki adım**
- İstasyon katmanı veya rota planlama isteğinin tercihleri taşıması (backend sözleşmesi K-10 ile).

---

## Adım 36 — Arama sayfası, tasarım aşaması (SearchFeature)

**Tarih:** 2026-11-15

**Ne yapıldı**
- `SearchFeature` yazıldı: `SearchView` (kök), `SearchModel` (`@Observable`), `SearchRow` (`place`,
  `history`, `charger`); bileşenler `SearchTopBar`, `SearchRowView`, `SavedPlacesChips`. Yer tutucu
  `SearchFeature.swift` silindi.
- İki hal: **başlangıç** (kayıtlı yer çipleri + geçmiş; geçmiş satırı sola kaydırınca "Sil") ve **yazma**
  (çipler ve geçmiş gizli, öneri listesi). Yalnızca boşluktan oluşan sorgu başlangıç sayılır. Yazma halinde
  alanın içinde temizle düğmesi, kapat yerine "Ara" kapsülü; geçiş hareketli, "Hareketi Azalt" açıkken hareketsiz.
  Klavye arama tuşu "Ara" ile aynı; boş sorguda `onSubmit` çağrılmaz. Liste kaydırılınca klavye kapanır.
- Sayfa açılınca alan odaklanır, klavye açılır. Ekran geçiş yapmaz; tüm istekler kapanışlarla dışarı bildirilir.
- App: `AppRouter.isSearchPresented` (2.6 onayıyla), `RootView` ana haritanın üstünde sistem `.sheet`'i
  (büyük kademe, görünür tutamaç) sunuyor; `onSearchTapped` açıyor, `onClose` kapatıyor, diğer kapanışlar boş.
  `AppDependencies` geçmiş ve öneri kapanışlarını veriyor.
- `AppIcon`: `close` (`xmark`, iOS 13), `clearText` (`xmark.circle.fill`, 13), `home` (`house.fill`, 13),
  `work` (`briefcase.fill`, 13), `add` (`plus`, 13), `history` (`clock.arrow.circlepath`, 14),
  `place` (`mappin.and.ellipse`, 14), `charger` (`bolt.fill`, 13). `search.*` metinleri ve satır türü için
  VoiceOver anahtarları eklendi; yer tutucu için `home.search.placeholder` yeniden kullanıldı.
- `OnsarjUITests/SearchPresentationTests`: aç → odak ve klavye → yaz → temizle → X ile kapat; ve aşağı
  çekerek kapat. Her adımda ekran görüntüsü.

**Dosyalar**
- Eklenen: `Packages/Features/Sources/SearchFeature/{SearchView,SearchModel,SearchRow}.swift`,
  `Packages/Features/Sources/SearchFeature/Components/{SearchTopBar,SearchRowView,SavedPlacesChips}.swift`,
  `Packages/Features/Tests/FeaturesTests/SearchModelTests.swift`, `App/Composition/SearchDesignFixtures.swift`,
  `OnsarjUITests/SearchPresentationTests.swift`
- Değişen: `Packages/Core/Sources/DesignSystem/AppIcon.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`, `App/Navigation/AppRouter.swift`,
  `App/RootView.swift`, `App/Composition/AppDependencies.swift`, `PROGRESS.md`
- Silinen: `Packages/Features/Sources/SearchFeature/SearchFeature.swift`
- Proje sahibi Xcode'dan uygulama hedefine `SearchFeature` ürününü bağladı (`project.pbxproj`).

**Kararlar**
- **Sunum: sistem `.sheet` (büyük kademe).** Doğrulama (2.9): aynı UI testi iOS 18.5 (iPhone 16 Pro Max),
  26.3 (iPhone 17 Pro Max) ve 27.0 (iPhone 18 Pro Max) simülatörlerinde koşuldu, ekran görüntüleri
  karşılaştırıldı. Üçünde de üstte harita şeridi, yuvarlak köşe, tutamaç, alan odaklı ve klavye açık;
  X ve aşağı çekme ile kapanıyor. Sayfanın içi üçünde aynı. **Sürüme bağlı fark yalnızca sistemin arka
  planında:** iOS 18.5'te harita küçülüp geriye itiliyor (kart yığını, üstte siyah şerit); 26.3 ve 27.0'da
  harita yerinde kalıp karartılıyor, köşeler daha yuvarlak. Kendi `DetentSheet`'imiz bu farkı kaldırırdı,
  ama K-22 gereği hiçbir zaman kapanmaz; aşağı çekerek kapatma, klavye ve odak için yeni bir kapanabilir
  mod gerekirdi. İçerik birebir aynı kaldığı ve fark yalnızca arka plan olduğu için sistem sayfası seçildi.
  Arka planın da birebir aynı olması istenirse karar proje sahibinde (K-22'ye ek).
- **Token:** `actionInverse`/`onActionInverse` eklenmedi; istenen değerler mevcut `Theme.actionPrimary`
  (gray950 / beyaz) ve `Theme.onActionPrimary` (gray50 / ink0) ile aynı. "Ara" kapsülü bunları kullanıyor.
- **iOS 17 doğrudan denenmedi (açık nokta):** makinede iOS 17 simülatörü yok. Proje sahibinin kararıyla
  iOS 18.5, 26 öncesi davranışın temsilcisi sayıldı.
- "Ara" kapsülüne `accessibilityIdentifier` verildi: klavyenin arama tuşu da "Ara" etiketini taşıdığı için
  UI testi kapsülü kimlikle buluyor. Kimlik kullanıcıya görünmez.
- Liste ayırıcısı satır içeriğinin sağ kenarına hizalandı; iOS 18.5 varsayılan olarak ekran kenarına uzatıyordu.

**Doğrulama**
- `cd Packages/Core && swift build`: geçti.
- `./Tooling/Scripts/verify-ios.sh --package Features`: geçti.
- `xcodebuild test` Features (iPhone SE, iOS 18.3): 41/41 geçti (`SearchModel` 6 yeni test, `HomeMapModel` ve
  `VehicleCardModel` dahil).
- `SearchPresentationTests` (2 test): iOS 18.5, 26.3, 27.0'da geçti. Ayırıcı düzeltmesinden sonra iOS 18.5'te
  yeniden koşuldu, geçti.
- Uygulama Release: `SearchDesignFixtures` sembolü 0, "Raw Coffe" dizgesi 0 (Debug'da 2).
- `swiftlint lint --strict`, `swift format lint --strict`: 0 ihlal.

**Bilinen eksikler**
- **Geçici, silinecek:** `App/Composition/SearchDesignFixtures.swift` (yalnızca Debug) tasarım verisidir; arama
  kaynağı kararlaştırılıp bağlanınca silinir (K-23 ile aynı ilke). Release'de geçmiş ve öneriler boş.
- Şarj istasyonu rozeti `Theme.actionPrimary` dairesi üzerinde `onActionPrimary` simge kullanıyor (koyu temada
  beyaz daire). Anlamsal olarak eylem token'ı; ayrı bir rozet token'ı istenirse eklenmeli.
- Sonuç listesi ekranı, kayıtlı yer (ev, iş) ekranları ve geçmiş silmenin kalıcılığı yok; kapanışlar boş.
- Önizleme matrisi yazıldı; `xxxLarge` görünümü Xcode kanvasında/cihazda kontrol edilecek.

**Sıradaki adım**
- Sonuç listesi ekranı (Ara'ya basınca) ve arama kaynağının kararı.

---

## Adım 35 — Debug senaryoları, fixture görseli ve tutamaç token'ı (C3)

**Tarih:** 2026-11-14

**Ne yapıldı**
- `FixtureScenario` (`#if DEBUG`): `default`, `noImage`, `noVehicles`, `failure`; tanınmayan veya eksik
  değer `default`. Başlatma argümanı `-onsarjFixtureScenario <değer>` ile seçilir; okuma yalnızca
  `App/Composition` içinde, `#if DEBUG` altında.
- `FixtureVehicleRepository` senaryoyu ve `resourceLookup: @Sendable (String) -> URL?` kapanışını init'te
  alıyor. `failure` için ayrı `FixtureScenarioFailure` hatası. JSON'daki `imageUrl` artık görsel adı
  (`"vehicle-empty-state"`); depo adı `file://` adresine çevirip **eşlemeden önce** DTO'ya yazıyor.
- `VehicleMapper`'a dahili `acceptsFileImageURLs` parametresi (varsayılan `false`) eklendi; yalnızca
  fixture `true` veriyor. `true` iken de boş, geçersiz, `ftp://` ve yolsuz `file://` `nil` kalıyor.
- `App/Composition/FixtureImageExporter` (`#if DEBUG`): `Illustration.vehicleEmptyState`'i `ImageRenderer`
  ile şeffaf PNG'ye çevirip (ölçek 3) `Caches/onsarj-fixture/vehicle-empty-state.png`'ye yazıyor; yazılamazsa
  sözlük boş, araç görselsiz yükleniyor.
- `Theme.batteryThumb` (iki temada beyaz) eklendi; çubuk tutamacı onu kullanıyor, gölge aynı.

**Dosyalar**
- Eklenen: `Packages/Services/Sources/VehicleService/Fixtures/FixtureScenario.swift`,
  `Packages/Services/Tests/ServicesTests/FixtureScenarioTests.swift`,
  `App/Composition/FixtureImageExporter.swift`
- Değişen: `Packages/Services/Sources/VehicleService/Fixtures/FixtureVehicleRepository.swift`,
  `Packages/Services/Sources/VehicleService/DTO/{VehicleDTO,VehicleMapper}.swift`,
  `Packages/Services/Tests/ServicesTests/VehicleMapperTests.swift`,
  `Packages/Core/Sources/DesignSystem/SemanticColors.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/BatteryLevelSlider.swift`,
  `App/Composition/AppDependencies.swift`, `PROGRESS.md`

**Kararlar**
- **`acceptsFileImageURLs` (proje sahibinin kararı, Seçenek 1):** `file://` görsel adresi yalnızca
  `#if DEBUG` fixture'ının çağrısında kabul edilir. Gerekçe: eşleme her zaman `file` şemasını kabul etseydi
  backend'den gelebilecek hatalı bir yerel adres sessizce geçerli sayılırdı (Seçenek 2); fixture görseli
  eşlemeden sonra yazsaydı eşleme yolu atlanırdı (Seçenek 3). Parametre `internal`; Domain ve genel API değişmedi.
- `VehicleDTO.imageUrl` ve `VehicleListDTO.vehicles` `var` oldu (fixture'ın eşlemeden önce yazabilmesi için).

**Doğrulama**
- `Packages/Domain`: `swift build`, `swift test` 10/10.
- `Packages/Services`: `swift build`, `swift test` 24/24 (C1'in 14 testi aynen geçiyor; 3 eşleme, 7 senaryo testi
  yeni), `swift build -c release` geçti.
- `./Tooling/Scripts/verify-ios.sh --package Features`: geçti.
- `swiftlint lint --strict`, `swift format lint --strict … App Packages/*/Sources Packages/*/Tests`: 0 ihlal.
- Uygulama Release (genel iOS simülatörü): `FixtureScenario` sembolü 0, `FixtureVehicleRepository` sembolü 0,
  `onsarjFixtureScenario` dizgesi 0. Karşılaştırma için Debug'da (`Onsarj.debug.dylib`) 128 sembol ve 1 dizge.
- Simülatör (iPhone SE 3. nesil), dört senaryo ekran görüntüsüyle: `default` görselli kart; `noImage` görselsiz
  kart, yazılar tam genişlikte; `noVehicles` bulanık görsel + "Araç ekle"; `failure` "Araç yüklenemedi" +
  "Tekrar dene". **`AsyncImage` `file://` adresini simülatörde yüklüyor.** Dört halde kart yüksekliği aynı.

**Bilinen eksikler**
- Fixture görseli bir Togg, fixture aracı BYD Dolphin: yalnızca test için bilinen tutarsızlık. Gerçek Dolphin
  görseli gelince fixture'daki `imageUrl` değişir.
- Yazılan PNG ~3,6 MB (görselin doğal boyutu × 3). Yalnızca Debug'da ve `Caches`'te; uygulama her açılışta
  üzerine yazar.
- "Camiler" çipinde simge yok (`icon-category-mosque` henüz eklenmedi).

**Sıradaki adım**
- Proje sahibi şemada senaryoyu seçip cihazda dener; ardından arama modalı (`SearchFeature`).

---

## Adım 34 — Araç kartı sıkılaştırıldı, orta kademe içeriğe göre uzuyor

**Tarih:** 2026-11-14

**Ne yapıldı**
- Donanım paketi ("Standart") araç adının hemen altına alındı. Ad, ok ve donanım paketi artık tek
  düğme (`onSwitchVehicle`); iki satır birlikte dokunma alanını sağlıyor. Önceden ad satırının
  44 pt'lik dokunma alanı paketi aşağı itiyordu.
- Kartın dikey iç boşluğu `Spacing.lg` → `Spacing.md`, satır aralıkları `Spacing.md` → `Spacing.sm`.
  Ölçü iskeleti de buna göre güncellendi.
- `DetentSheet` orta kademesi içeriğe göre uzuyor: en az kullanılabilir yüksekliğin %50'si, içerik
  sığmazsa en çok %80'i; ötesinde içerik kayar. Amaç: tüm aksiyonların ilk bakışta görünmesi.
- Alt sayfa içeriğinin altına `Spacing.md` boşluk eklendi (butonlar ekran kenarına yapışmasın).

**Dosyalar**
- Değişen: `Packages/Features/Sources/HomeMapFeature/Components/{VehicleCard,HomeBottomSheet}.swift`,
  `Packages/Core/Sources/DesignSystem/Components/{DetentSheet,SheetDetent}.swift`, `PROGRESS.md`

**Kararlar**
- Orta kademenin üst sınırı %80 (`DetentSheet.maxMediumHeightRatio`): haritanın ve üstündeki
  butonların görünür kalması için. Proje sahibi cihazda değerlendirecek.

**Doğrulama**
- `verify-ios.sh --package Features`: geçti. `swift test` (Core): geçti.
- `swiftlint lint --strict`, `swift format lint --strict`: 0 ihlal.
- Uygulama iPhone SE (3. nesil) ve iPhone 16 Pro Max simülatöründe çalıştırıldı (Large, açık tema):
  iki cihazda da arama, çipler, araç kartı ve iki alt buton orta kademede tamamen görünüyor.

**Bilinen eksikler**
- "Camiler" çipinde simge görünmüyor: `icon-category-mosque` asset kataloğunda hâlâ yok.
- `xxxLarge` yazı boyutunda içerik %80 sınırını aşarsa kayar; cihazda bakılacak.

**Sıradaki adım**
- Kartın cihazda onayı; ardından arama modalı (`SearchFeature`).

---

## Adım 33 — Ana sayfa modalı iki kademe + araç kartı (C2)

**Tarih:** 2026-11-14

**Ne yapıldı**
- `DetentSheet` iki kademeye indi: `SheetDetent.expanded`, `SheetDetentHeights.expanded`,
  `draggableDetents` parametresi ve ulaşılabilir kademe hesabı kaldırıldı; `HomeMapModel.beginSearch()`
  ve `home.sheet.accessibility.expanded` metni silindi. Arama alanı artık sayfayı büyütmez;
  `HomeMapView` `onSearch` → `onSearchTapped` (K-25). Arama alanı VoiceOver'da yer tutucu metniyle düğme.
- Araç kartı (`VehicleCard`) çip şeridinin altına, alt butonların üstüne eklendi. Haller:
  yükleniyor, dolu, görselsiz, araç yok ("Araç ekle"), hata ("Tekrar dene"). Tüm haller aynı
  yüksekliği, dolu halin satırlarıyla aynı yazı tiplerinden oluşan görünmez bir ölçü iskeletinden alır.
- `BatteryLevelSlider`: yalnızca yatay başlayan sürüklemeyi alır (`DetentSheet` ile aynı kural ve
  eşik), 1'er adım, renk `BatteryLevel.band`'den, bant değişince seçim titreşimi (yalnızca sürüklerken),
  depoya sürükleme bitince bir kez yazılır; VoiceOver ayarlanabilir öğe, adım 5.
- `VehicleCardModel` (`@Observable`): `load()` (bir kez), `reload()`, `updateLevel(_:)`, `commitLevel()`.
  Kayıtlı yüzde yoksa `BatteryLevel.initial`; başlangıç değeri yazılmaz.
- DesignSystem: `Palette.yellow50…950`; `Theme.batteryLow/Medium/High/Track`; `Illustration.vehicleEmptyState`;
  `Effects.Muted` (bulanıklık 8, opaklık 0,6); `AppIcon.settings` (`gearshape`, iOS 14) ve
  `AppIcon.dropdown` (`chevron.down`, iOS 13). `.swiftlint.yml`'de `type_name` için `ID` istisnası;
  `Vehicle.ID`'deki satır içi istisna kaldırıldı.
- App: `AppDependencies` araç deposunu (Debug: `FixtureVehicleRepository`, Release: boş depo) ve
  `UserDefaultsBatteryLevelStore`'u veriyor; `RootView` yeni parametreleri boş kapanışlarla geçiriyor.
- CLAUDE.md 9.1'e **K-25** ve **K-22 ek notu** eklendi (proje sahibinin metni ve izniyle).

**Dosyalar**
- Eklenen: `Packages/Features/Sources/HomeMapFeature/VehicleCardModel.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/{VehicleCard,BatteryLevelSlider,PreviewVehicleSources}.swift`,
  `Packages/Features/Tests/FeaturesTests/VehicleCardModelTests.swift`,
  `Packages/Core/Sources/DesignSystem/{Illustration,Effects}.swift`
- Değişen: `Packages/Core/Sources/DesignSystem/{ColorPalette,SemanticColors,AppIcon}.swift`,
  `Packages/Core/Sources/DesignSystem/Components/{DetentSheet,DetentSheetTracker,SheetDetent,SheetDetentHeights}.swift`,
  `Packages/Core/Tests/CoreTests/DetentSheetTrackerTests.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`,
  `Packages/Features/Sources/HomeMapFeature/{HomeMapView,HomeMapModel}.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/{HomeBottomSheet,HomeSheetActions,MapSearchBar}.swift`,
  `Packages/Features/Tests/FeaturesTests/HomeMapModelTests.swift`,
  `Packages/Domain/Sources/OnsarjDomain/Models/Vehicle.swift`, `App/Composition/AppDependencies.swift`,
  `App/RootView.swift`, `.swiftlint.yml`, `CLAUDE.md`, `PROGRESS.md`
- Proje sahibi Xcode'dan uygulama hedefine `VehicleService` ürününü bağladı (`project.pbxproj`).

**Kararlar ve açık noktalar**
- K-25 ve K-22 ek notu kesinleşti. Kart **orta kademede** görünür; küçük kademede yalnızca arama
  satırı vardır. Tahmini hesapla SE'de orta kademe kartın tamamını göstermeyebilir, içerik kayar;
  proje sahibi cihazda onaylayacak.
- **Eksik token:** tutamaç için iki temada beyaz bir token yok. Şimdilik `Theme.backgroundCard`
  (açık temada beyaz, koyu temada ink2, gölgeli). İki temada beyaz istenirse `batteryThumb` eklenmeli.
- `Theme.backgroundSubtleElevated` depoda yok (Adım 31'de belirtildi) ve hiçbir yerde kullanılmıyor.
- Görsel `dynamicTypeSize >= .xxxLarge` iken gizlenir (uygulama kökü yazı boyutunu `xxxLarge`'da sınırlar).
- **Açık nokta:** Release'de araç deposu boştur (uydurma veri yok). K-23 gereği ilk TestFlight
  dağıtımından önce gerçek depo (backend) bağlanmalı; aksi halde TestFlight'ta kart "Araç ekle" halinde açılır.
- Yükleme hatası kullanıcıya gösterilir ama loglanmaz; `HomeMapFeature` henüz loglama arayüzüne bağlı değil.

**Doğrulama**
- `Packages/Core`: `swift build` geçti; `swift test` 23/23 + 10/10 geçti.
- `verify-ios.sh --package Core` ve `--package Features`: geçti.
- `xcodebuild test -scheme Features-Package -only-testing:FeaturesTests` (iPhone SE 3. nesil simülatörü):
  35/35 geçti (`VehicleCardModel` 9 test, bazıları parametreli).
- `xcodebuild build -scheme Onsarj` Debug ve Release (genel iOS simülatörü): geçti.
- `Packages/Domain` 10/10, `Packages/Services` 14/14 geçti.
- `swiftlint lint --strict`: 0 ihlal. `swift format lint --strict --configuration .swift-format
  --recursive App Packages/*/Sources Packages/*/Tests`: 0 ihlal.
- `cd Packages/Features && swift build` macOS'ta çalışmaz (Mapbox xcframework'lerinde macOS yok); 6.8/K-18
  gereği Features `verify-ios.sh` ile doğrulandı.
- Sürükleme hissi, titreşim ve görsel denge cihazda denenecek.

**Bilinen eksikler**
- Araç görselli önizleme yok: gerçek görsel adresi backend'den gelecek (K-24).
- `.github/workflows/lint.yml` swift-format adımı `--recursive App Packages` kullanıyor; CI temiz
  checkout'ta çalıştığı için `.build` yok, değiştirilmedi.
- Arama, araç değiştirme, araç ayarları, araç ekleme kapanışları `App/`'te boş; ekranları yazılınca bağlanacak.

**Sıradaki adım**
- Kartın cihazda onayı (kademe, SE yerleşimi, tutamaç rengi); ardından arama modalı (`SearchFeature`).

---

## Adım 32 — Araç veri katmanı (C1)

**Tarih:** 2026-11-14

**Ne yapıldı**
- `OnsarjDomain`'e araç modeli eklendi: `Vehicle` (tip güvenli `Vehicle.ID`, `displayName`,
  `estimatedRangeKm(at:)`, `activeVehicle(in:)`), `ConnectorType`, `BodyType`, `BatteryLevel`
  (0…100'e sıkıştırma, bant eşikleri 20/50 yalnızca burada, `initial` = %30), `BatteryLevelBand`,
  `StoredBatteryLevel`.
- Protokoller: `VehicleRepository` (`vehicles()`) ve `BatteryLevelStoring` (`storedLevel(for:)`,
  `save(_:for:at:)`).
- `VehicleService`: `VehicleDTO` + `VehicleListDTO` (camelCase, `{"vehicles": [...]}`),
  `VehicleMapper` (tanınmayan konektör atlanır, tanınmayan kasa `other`, geçersiz görsel adresi `nil`;
  hatalı renk, aralık dışı batarya sağlığı veya eksik zorunlu alan `VehicleMappingError` fırlatır;
  hata aracın kimliğini, alanın JSON adını ve sebebini taşır).
- `FixtureVehicleRepository` (tamamı `#if DEBUG`): gömülü JSON'u gerçek yoldan
  (`JSONDecoder` → DTO → `VehicleMapper`) geçirir. Tek araç: BYD Dolphin.
- `UserDefaultsBatteryLevelStore`: her araç için `onsarj.batteryLevel.<id>` anahtarında JSON
  kaydı (yüzde + tarih). Kayıt yoksa veya bozuksa `nil`; varsayılan değer vermez.
- CLAUDE.md 9.1'e proje sahibinin metniyle **K-24** ve **K-23 ek notu** eklendi (proje
  sahibinin bu görev için açık izniyle).

**Dosyalar**
- Eklenen: `Packages/Domain/Sources/OnsarjDomain/Models/{Vehicle,ConnectorType,BodyType,BatteryLevel}.swift`,
  `Packages/Domain/Sources/OnsarjDomain/Protocols/{VehicleRepository,BatteryLevelStoring}.swift`,
  `Packages/Services/Sources/VehicleService/DTO/{VehicleDTO,VehicleMapper}.swift`,
  `Packages/Services/Sources/VehicleService/Fixtures/FixtureVehicleRepository.swift`,
  `Packages/Services/Sources/VehicleService/UserDefaultsBatteryLevelStore.swift`,
  `Packages/Domain/Tests/DomainTests/{BatteryLevelTests,VehicleTests}.swift`,
  `Packages/Services/Tests/ServicesTests/{VehicleMapperTests,BatteryStoreTests}.swift`
- Silinen: `Packages/Services/Sources/VehicleService/VehicleService.swift`,
  `Packages/Domain/Sources/OnsarjDomain/{Models,Protocols}/.gitkeep`
- Değişen: `CLAUDE.md` (yalnızca 9.1'e iki satır), `PROGRESS.md`

**Kararlar (hepsi çözüldü)**
- **K-24 eksikti:** proje sahibi metni verdi, karar defterine eklendi.
- **K-23 ile fixture biçimi:** fixture JSON'u kaynak dosyası değil, `#if DEBUG` korumalı Swift
  dosyasında dizge sabiti (K-23 ek notu). Klasör adı K-23'le uyumlu olarak `Fixtures/`.
- **`OnsarjDomain.swift` yer tutucusu** zaten silinmişti; yalnızca `VehicleService.swift` ve iki
  `.gitkeep` silindi.
- **`UserDefaults` ve Swift 6:** `UserDefaults` bu SDK'da `Sendable` değil (derleyici hatası ile
  doğrulandı). Depo yalnızca suite adını (`String?`) tutar ve `UserDefaults`'u her çağrıda açar;
  `nil` standart depodur. `@unchecked Sendable` kullanılmadı.
- **SwiftLint istisnaları (satır içi, gerekçeli):** `Vehicle.ID` için `type_name` (görev adı
  şart koşuyor); fixture JSON'u ve mapper testindeki `#F2F2F2` için `no_hardcoded_hex_color` (araç
  boya verisi, arayüz rengi değil). İleride `Station.ID` gibi tipler gelirse `.swiftlint.yml`'de
  `type_name.excluded: [ID]` düşünülebilir.

**Doğrulama**
- `Packages/Domain`: `swift build` geçti, `swift test` 10/10 geçti.
- `Packages/Services`: `swift build` geçti, `swift test` 14/14 geçti, `swift build -c release` geçti.
- `FixtureVehicleRepository`'ye kaynak kodda başka başvuru yok; tek başvuru `VehicleMapperTests`
  içinde ve o da `#if DEBUG` altında.
- `swiftlint lint --strict`: 0 ihlal. `swift format lint --strict` (`App`, `Packages/*/Sources`,
  `Packages/*/Tests`): 0 ihlal. Görevdeki `--recursive App Packages` biçimi `.build`
  içindeki üçüncü parti kodu da taradığı için kaynak klasörleriyle sınırlandı.

**Bilinen eksikler**
- Gerçek (uzak) `VehicleRepository` yok: backend sözleşmesi (K-10) bekleniyor.
- Fixture/gerçek seçimi `App/Composition`'a bağlanmadı (görev kapsamı dışında, C2 ile).
- Görsel disk önbelleği ayrı görev (K-24).

**Sıradaki adım**
- C2: araç kartı arayüzü (`BatteryLevel.initial`, bant rengi, görselsiz kart durumu).

---

## Adım 31 — Mapbox bilgi butonu ve ölçek çubuğunun yeri, alt buton köşesi

**Tarih:** 2026-11-14

**Ne yapıldı**
- Mapbox bilgi (attribution) butonu sağ üste taşındı; sol üstteki menü butonuyla aynı hizada
  (üstten `Spacing.sm`, kenardan `Spacing.screenMargin`). Mapbox'ın kendi butonu kullanılıyor.
- Pusula bilgi butonunun altına alındı (varsayılan yeri sağ üstteydi, bilgi butonuyla çakışırdı).
  Ölçek çubuğu menü butonunun sağına alındı; artık menünün arkasında kalmıyor.
- Yerleşim `MapEngine`'in yeni tipi `MapControlsLayout` ile veriliyor; dışarıya Mapbox tipi
  açılmıyor. `HomeMapView` değerleri `Spacing` token'larından veriyor.
- `ActionTileButton` köşesi `Radius.button` (20) → `Radius.field` (12): aynı yükseklikteki arama
  alanıyla aynı. Bu bileşen yalnızca ana sayfada kullanılıyor.

**Dosyalar**
- Eklenen: `Packages/MapboxKit/Sources/MapEngine/MapControlsLayout.swift`
- Değişen: `Packages/MapboxKit/Sources/MapEngine/MapView.swift`,
  `Packages/Features/Sources/HomeMapFeature/HomeMapView.swift`,
  `Packages/Core/Sources/DesignSystem/Components/ActionTileButton.swift`, `PROGRESS.md`

**Kararlar ve açık noktalar**
- **Logo opaklığı değiştirilmedi.** Mapbox: *"You may not style the Mapbox logo."* Bilgi butonunun
  opaklığı için iOS'ta kural yok; belirsiz olduğu için tam opaklıkta.
- **Logo varsayılan yerinde (sol alt) kaldı; proje sahibinin kararı.** Orta ve büyük kademede sayfanın
  arkasında kalıyor. Mapbox'ın *"must stay visible on the map"* şartıyla çelişebilir; proje sahibi
  ABRP'nin de böyle yaptığını, sorun çıkarsa düzeltileceğini belirtti. Açık risk.
- **`Theme.backgroundSubtleElevated` — karar bekliyor.** Token depoda yok (`a0d8d7f`'de silinmiş);
  `MapSearchBar` zaten `Theme.backgroundCard` kullanıyor. Alternatif değer `45f0288`'de: açık
  `Palette.gray100`, koyu `Palette.ink2`. Seçilirse token geri eklenir ve `MapSearchBar`'da tek satır değişir.
- Sayfa öğelerinin hepsi `Theme.backgroundCard`: arama alanı, asistan butonu, çipler, alt butonlar.
- **Varsayım:** Yapay zekâ butonu daire kaldı (yükseklik/yarıçap oranı 2). Proje sahibi şekli
  değiştirmeyi istemedi; istenirse `Radius.field` olur.

**Doğrulama**
- `verify-ios.sh --package MapboxKit`, `--package Features`, `--package Core`: geçti.
- `swift test` (Core): 25/25 geçti.
- `swiftlint lint --strict` ve `swift format lint --strict`: 0 ihlal.
- Ornament yerleşimi cihazda denenecek; önizlemede harita (ve Mapbox öğeleri) çizilmeyebilir.

**Bilinen eksikler**
- `icon-assistant.imageset` `actool` ile derlenince hata veriyor: tek ölçekli ("Any") ve 1x girişleri
  bir arada. Xcode'da "Single Scale" + "Preserve Vector Data" seçilmeli. `icon-category-mosque` henüz yok.

**Sıradaki adım**
- SVG'ler düzeltilince önizlemede görünmelerinin doğrulanması; ardından ana sayfa B parçası.

---

## Adım 30 — Arama çubuğu koyu tema rengi, sürüklemede aramanın tetiklenmesi

**Tarih:** 2026-11-08

**Ne yapıldı**
- Arama çubuğundan başlayan sürükleme bırakılınca arama butonu da tetikleniyor ve sayfa büyük
  kademeye açılıyordu. Kullanıcı ortaya dönmekte zorlanıyordu. Sebep: başlığın sürükleme
  hareketi `simultaneousGesture` ile bağlıydı, parmak butonun üstünde kalkınca buton da
  çalışıyordu. `highPriorityGesture` yapıldı. Sürükleme eşiği geçilince butonun dokunuşu iptal
  oluyor, kısa dokunuş yine aramayı açıyor.
- Koyu temada arama çubuğunun zemini (`backgroundSubtle`, ink1) alt sayfa zeminiyle
  (`backgroundElevated`, ink1) aynıydı ve görünmüyordu. Yeni token eklendi:
  `Theme.backgroundSubtleElevated` (açık gray100, koyu ink2). Yalnızca `MapSearchBar` kullanıyor.
- `SemanticColors.swift` dosyasının sonundaki eksik satır sonu eklendi (lint hatası).

**Dosyalar**
- Değişen: `Packages/Core/Sources/DesignSystem/Components/DetentSheet.swift`,
  `Packages/Core/Sources/DesignSystem/SemanticColors.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/MapSearchBar.swift`

**Kararlar**
- Yeni token proje sahibinin onayıyla eklendi. `backgroundSubtle` değiştirilmedi, giriş
  ekranlarındaki alanlar etkilenmez.

**Doğrulama**
- `verify-ios.sh --package Core` ve `--package Features`: geçti.
- `swift test` (Core): 23/23 geçti.
- `swiftlint lint --strict` ve `swift format lint`: değişen dosyalarda ihlal yok.
- Sürükleme davranışı komut satırından sınanamıyor; cihazda denenecek.

**Bilinen eksikler**
- İçerik bölgesinin hareketi hâlâ `simultaneousGesture`. İçeriğe buton eklendiğinde aynı sorun
  orada da çıkabilir. Yatay listeleri bozmamak için şimdilik değiştirilmedi; B–D parçalarında
  içerik gelince ele alınacak.
- Mapbox kaynak gösteriminin alt sayfa altında kalması (Adım 29) açık.

**Sıradaki adım**
- Ana sayfa B parçası (kategori çipleri), proje sahibinin onayıyla.

---

## Adım 29 — Butonlar sayfayı izliyor, büyük kademe yalnızca aramayla
**Tarih:** 2026-11-08

**Ne yapıldı**
- Alt sıradaki üç buton (şimşek, konumuma dön, yer imi) artık `DetentSheet`'in **eşlikçisi**
  (`accessory`): sayfanın üst kenarının `Spacing.md` üstünde durur ve sürüklerken parmakla
  birlikte hareket eder. Orta kademenin üstüne çıkmaz; sayfa büyürken üzerlerinden geçer.
  Sayfayla aynı zaman çizelgesinden çizildikleri için oturma yayında da birlikte hareket ederler.
- Sol üstteki menü butonu ayrı ve hiç hareket etmiyor. Önceki düzende `.animation(value:)`
  tüm buton katmanına uygulanıyordu; o katman kaldırıldı.
- `DetentSheet`'e `draggableDetents` eklendi. Ana sayfada sürüklenebilir kademeler küçük ve
  orta; büyük kademeye yalnızca aramaya dokunarak gidiliyor. Ortadan yukarı çekişte lastik
  direnci var, bırakınca ortaya dönüyor. Büyük kademedeyken sayfa aşağı sürüklenebiliyor.
  VoiceOver artır/azalt da yalnızca ulaşılabilen kademeler arasında geçiyor.
- Kullanılmayan API'ler kaldırıldı: `onHeightsChange`, `SheetDetent.settleAnimation`,
  `larger`/`smaller`, `SheetDetentHeights.zero`/`ascending`. `SheetDetentHeights` modül içine
  kapandı.

**Dosyalar**
- Değişti: `Packages/Core/Sources/DesignSystem/Components/{DetentSheet,DetentSheetTracker,SheetDetent,SheetDetentHeights,SheetMotion}.swift`,
  `Packages/Core/Tests/CoreTests/DetentSheetTrackerTests.swift`,
  `Packages/Features/Sources/HomeMapFeature/HomeMapView.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/HomeBottomSheet.swift`, `PROGRESS.md`

**Kararlar ve açık noktalar**
- Proje sahibinin isteği: butonlar sayfayı sürüklerken izler (Adım 28'deki "izlemesin"
  kararı geri alındı; kendi bileşenimiz anlık konumu verdiği için artık mümkün).
- **Varsayım:** "Yukarıda hareket eden buton" orta kademenin üstündeki hareket olarak
  yorumlandı; butonlar ortanın üstünde artık sabit. Menü butonu hiç hareket etmiyor.
- İçerik, ulaşılabilen en büyük kademede kayıyor (ana sayfada orta kademe). İçerik şimdilik boş.

**Doğrulama**
- `swift test --filter "DetentResolver|DetentSheetTracker"`: 16/16 geçti (2 yeni: sürüklenemeyen
  kademeye çıkılamaması, büyük kademeden aşağı sürükleme).
- `./Tooling/Scripts/verify-ios.sh`: tüm paketler ve uygulama geçti.
- `swiftlint lint --strict` / `swift format lint`: yeni kodda 0 ihlal (tek ihlal yine
  `SemanticColors.swift:132`).
- Simülatör (iOS 26.3 Pro Max, orta kademe): butonlar sayfanın üstünde. Sürükleme sırasındaki
  takip simülatörde elle denenmedi; cihazda denenmeli.

**Bilinen eksikler**
- Mapbox kaynak gösterimi hâlâ sayfanın altında (Adım 27).
- Arama odağı arama görevine kaldı.

**Sıradaki adım**
- Cihazda sürükleme ve takip hissinin denenmesi; ardından B parçası (kategori çipleri).

---

## Adım 28 — Kendi alt sayfamız (`DetentSheet`, K-22) ve kademeye göre yüzen butonlar
**Tarih:** 2026-11-08

**Ne yapıldı**
- iOS 26+ sistem alt sayfasının küçük/orta kademede kenarlardan içeride ("yüzen") çizildiği
  simülatörde (iOS 26.3) ve SDK başlığında doğrulandı; kapatan API yok (iOS 27 SDK dahil).
  Proje sahibi kendi bileşenimizi seçti (K-22).
- `DesignSystem/Components/DetentSheet`: saf SwiftUI, tam genişlik, alt güvenli alanı dolduran
  arka plan, üst köşeler `Radius.sheet`, `Theme.backgroundElevated`, `Theme.shadowFloating`.
  Yalnızca kendi alanındaki dokunuşları alır; ekranı kaplayan görünmez katman yok.
- Sürükleme: başlık (gösterge + arama çubuğu) her zaman sayfayı sürükler. İçerikte yukarı
  çekiş önce sayfayı büyük kademeye kadar büyütür, artanı içeriği kaydırır; aşağı çekiş önce
  içeriği en üste döndürür, artanı sayfayı küçültür. Bölme her harekette yapıldığı için
  parmak kalkmadan modlar arası geçişte sıçrama yok (`DetentSheetTracker`). Sınır ötesinde
  lastik direnci; yatay başlayan sürükleme yok sayılıyor.
- Bırakma: yansıtılan bitiş konumuna göre kademe seçimi (`DetentResolver`, saf fonksiyon);
  yavaşta en yakın, hızlı fırlatmada (≥ 500 nk/sn) fırlatma yönündeki kademe. Oturma kritik
  sönümlü yayla, içerik ataleti üstel yavaşlamayla; ikisi de zamana bağlı kapalı formül
  (`SheetMotion`) ve `TimelineView` ile çiziliyor, hareket sürerken yakalanan sayfa sıçramıyor.
- Erişilebilirlik: sürükleme göstergesi ayarlanabilir öğe (artır/azalt = kademe, değer
  seslendiriliyor); içerik VoiceOver kaydırmasına açık; "Hareketi Azalt"ta yay yerine 0,2 sn
  sade geçiş. Klavye: sayfa küçülmüyor, içeriğin altına klavye kadar boşluk ekleniyor.
- Yüzen butonlar: küçük kademede alt sıradaki üç buton sayfanın hemen üstüne iniyor, orta ve
  büyükte orta kademenin üstünde; menü butonu sabit. Geçiş, sayfanın bırakıldığı anda seçilen
  kademeyle, sayfanın oturma yayıyla aynı eğride (`SheetDetent.settleAnimation`); sürüklerken
  parmağı izlemiyor. Önceki `presentationDetents` kodu kaldırıldı.

**Kademe yükseklikleri** (ekranın alt kenarından, alt güvenli alan dahil)
- Küçük = sürükleme göstergesi + başlığın (arama çubuğu) ölçülen yüksekliği + `Spacing.md` +
  alt güvenli alan. Yazı boyutu büyüdükçe ölçüm, dolayısıyla kademe büyüyor.
- Orta = güvenli alanlar dışındaki yüksekliğin yarısı + alt güvenli alan (küçük ile büyük
  arasına sıkıştırılır).
- Büyük = ekran yüksekliği − üst güvenli alan − `Spacing.sm`.
- Ölçüm görünmez, dokunuş almayan üç katmanla: ekran, klavye hariç güvenli alan, klavye
  dahil görünür alan.

**Dosyalar**
- Eklendi: `Packages/Core/Sources/DesignSystem/Components/{DetentSheet,DetentSheetTracker,DetentResolver,SheetMotion,SheetDetent,SheetDetentHeights}.swift`,
  `Packages/Core/Tests/CoreTests/{DetentResolverTests,DetentSheetTrackerTests}.swift`
- Değişti: `Packages/Features/Sources/HomeMapFeature/{HomeMapView,HomeMapModel}.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/HomeBottomSheet.swift` (artık
  `DetentSheet` üzerine ince sarmalayıcı), `Localizable.xcstrings` (4 metin:
  `home.sheet.accessibility.{label,collapsed,medium,expanded}`), `PROGRESS.md`

**Kararlar ve açık noktalar**
- K-22 (proje sahibi): alt sayfa kendi bileşenimiz.
- İçerik kaydırması yerel `ScrollView` ile değil, sayfanın kendi sürüklemesiyle yapılıyor:
  iOS 17'de SwiftUI `ScrollView`'un sürüklemesi dıştaki `DragGesture`'a pürüzsüz devredilemiyor.
  Bedeli: kaydırma göstergesi yok; içerikte yerel `ScrollView`/`List` kullanılmamalı (yatay
  listeler sorun değil, dikey sürüklemeyi sayfa alıyor).
- Butonların geçişi sayfa *bırakıldığında* (hedef kademe belli olunca) başlıyor ve sayfayla
  aynı eğride bitiyor; tam durduktan sonra başlatmak gecikmeli hissettiriyordu.
- `DesignSystem` `Localization`'a bağımlı değil; VoiceOver metinleri bileşene dışarıdan veriliyor.
- **Çatışma:** "Aramaya dokununca odağı ver" ile "arama çubuğuna dokunma" bir arada
  yapılamadı; çubukta metin alanı yok. Dokununca sayfa büyük kademeye geçiyor, odak arama
  çubuğu görevinde gelecek. Klavye desteği bileşende hazır.
- Gösterge rengi `Theme.indicatorInactive`, boyutu `Spacing.xxl` × `Spacing.xs`; ayrı token yok.
- Fizik sabitleri (`SheetMotion`, `DetentResolver`) adlandırılmış ve belgelenmiş; tasarım
  token'ı değil.

**Doğrulama**
- `swift test --filter "DetentResolver|DetentSheetTracker"` (macOS): 14/14 geçti (yavaş bırakma,
  hızlı fırlatma, kademe atlama, sınır dışı, tek kademe, boş liste, kademenin tam üstü; içerik ↔
  sayfa devri iki yönde, başlık sürüklemesi, lastik direnci, yatay sürükleme).
- `./Tooling/Scripts/verify-ios.sh` (tüm paketler + uygulama): geçti, Swift uyarısı yok.
  `cd Packages/Core && swift build`: geçti.
- `swiftlint lint --strict` ve `swift format lint`: yeni kodda 0 ihlal; tek ihlal yine
  `SemanticColors.swift:132` (proje sahibinin açık düzenlemesi, dokunulmadı).
- Simülatör: iOS 26.3 Pro Max orta kademe — sayfa tam genişlik, alt kenara kadar, butonlar orta
  kademenin üstünde. iOS 18.3 SE `xxxLarge` küçük kademe — arama çubuğu tam görünüyor, üç buton
  sayfanın hemen üstüne inmiş. Küçük kademe görüntüsü için açılış kademesi derleme süresince
  geçici değiştirildi, hemen geri alındı.
- **Doğrulanmadı:** sürükleme, fırlatma, içerik devri, VoiceOver ve "Hareketi Azalt"
  simülatörde elle denenmedi (komut satırından sürükleme yapılamıyor). Cihazda denenmesi gerekiyor.

**Bilinen eksikler**
- Mapbox kaynak gösterimi hâlâ sayfanın altında (Adım 27 açık noktası).
- Sayfa içeriği şimdilik boş; içerik kaydırması yalnızca önizlemedeki örnekle denenebilir.
- Arama odağı ve klavye akışı arama görevine kaldı.

**Sıradaki adım**
- Proje sahibinin cihazda sürükleme hissini denemesi; ardından B parçası (kategori çipleri).

---

## Adım 27 — Ana sayfa A parçası: yüzen butonlar ve alt sayfa iskeleti
**Tarih:** 2026-11-08

**Ne yapıldı**
- Açılış yeniden doğrudan ana haritaya sabitlendi (proje sahibinin isteği):
  `RootView.opensMapOnLaunch = true`, `AppRouter.init(flow:)`. Kayıt → harita bağlantısı
  (Adım 26) duruyor; anahtar `false` yapılınca geri gelir.
- `DesignSystem/Components/FloatingMapButton`: dairesel, `Theme.backgroundElevated` zemin,
  `Theme.shadowFloating` gölge, `Theme.textPrimary` simge, `Spacing.minTapTarget` boyut,
  zorunlu VoiceOver etiketi. `RecenterButton` bu bileşene taşındı; izin akışı ve dolu/boş
  simge değişimi aynı (eski ince kenarlık tasarıma uymadığı için kalktı).
- `HomeMapView` iki katmana ayrıldı. Arka plan: harita + dört sabit buton (sol üst menü,
  sol alt şimşek ve konumuma dön, sağ alt yer imi). Ön katman: `.sheet` ile sunulan
  `HomeBottomSheet`. Ekran dışarıya `onMenu`, `onSearch`, `onNearbyChargers`, `onSavedPlaces`
  kapanışlarını veriyor; `RootView` henüz boş kapanış veriyor (hedef ekranlar yok).
- `HomeBottomSheet`: `presentationDetents` ile üç kademe (küçük / orta / büyük), sürükleme
  göstergesi, `Theme.backgroundElevated` zemin, `Radius.sheet` köşe, kapatılamaz
  (`interactiveDismissDisabled`), orta kademeye kadar harita etkileşime açık
  (`presentationBackgroundInteraction(.enabled(upThrough:))`). Açılış orta kademede.
- `MapSearchBar`: görsel arama çubuğu (büyüteç + yer tutucu, `Theme.backgroundSubtle`,
  `Radius.field`). Dokununca model sayfayı büyük kademeye alıyor ve `onSearch` çağrılıyor.
- `HomeMapModel`: `SheetDetent` (`collapsed`, `medium`, `expanded`), `sheetDetent` (varsayılan
  `.medium`), `beginSearch()`. Konum izni reddedildi uyarısı sayfanın üzerine taşındı (sayfa
  açıkken arkadaki görünüm ikinci bir sunum açamaz).
- 4 metin eklendi: `home.search.placeholder`, `home.accessibility.{menu,nearbyChargers,savedPlaces}`.

**Kademe yükseklikleri**
- **Küçük:** `Spacing.xl` (üst; sürükleme göstergesine yer) + arama çubuğunun ölçülen
  yüksekliği (`onGeometryChange`) + `Spacing.lg` (alt). Yazı boyutu büyüyünce çubuk uzar,
  ölçüm değişir, kademe de büyür.
- **Orta:** haritanın güvenli alan içindeki yüksekliği × 0,5
  (`HomeBottomSheet.mediumHeight(forContainerHeight:)`, sistemin `.medium` mantığı). Sistem
  `.medium` kullanılmadı; yüksekliği dışarıdan okunamıyor, butonların ise tam üstünde durması
  gerekiyor. Aynı fonksiyon hem kademeyi hem butonların alt boşluğunu (`orta + Spacing.md`)
  veriyor; iki taraf tek kaynaktan besleniyor.
- **Büyük:** sistemin `.large` kademesi.
- Yükseklikler ölçümle değiştiği için seçim modelde kademe adıyla (`SheetDetent`) tutuluyor;
  sistemin `PresentationDetent` değeri her çizimde güncel yükseklikten üretiliyor.

**Dosyalar**
- Eklendi: `Packages/Core/Sources/DesignSystem/Components/FloatingMapButton.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/{HomeBottomSheet,MapSearchBar}.swift`
- Değişti: `Packages/Features/Sources/HomeMapFeature/{HomeMapView,HomeMapModel}.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/RecenterButton.swift`,
  `Packages/Features/Tests/FeaturesTests/HomeMapModelTests.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`,
  `App/RootView.swift`, `App/Navigation/AppRouter.swift`, `PROGRESS.md`

**Kararlar ve açık noktalar**
- **Mapbox kaynak gösterimi alt sayfanın altında kalıyor** (CLAUDE.md 7 ile çatışma). Logo ve
  bilgi butonu haritanın sol/sağ alt köşesinde; sayfa en küçük kademede bile onları örtüyor.
  Çözüm `MapEngine.MapView`'a süs öğelerinin alt boşluğunu alan bir parametre eklemek; görev
  dosya listesi dışında olduğu için yapılmadı, proje sahibinin onayı bekleniyor.
- Mapbox ölçek çubuğu sol üstte menü butonuyla üst üste biniyor (simülatörde görüldü). Aynı
  `MapEngine` değişikliğiyle ele alınabilir (gizlemek ya da taşımak).
- Gölgenin yayılımı ve kayması `Spacing.sm` / `Spacing.xs`'ten alındı; gölge geometrisi
  token'ı yok. Ayrı bir token istenirse eklenir (Theme dosyasına dokunulmadı).
- Tasarım dosyası bu oturumda erişilebilir değildi; arama çubuğu ve butonların görsel
  ayrıntıları (simge seçimi, çubuk zemini, köşe yarıçapı) token'larla makul varsayımla yazıldı.
- Orta kademe oranı (0,5) B–D parçalarının içeriğine göre yeniden ayarlanabilir; tek nokta
  `HomeBottomSheet.mediumHeightRatio`.
- `HomeMapFeature/HomeMapFeature.swift` yer tutucusu modülde gerçek tipler olduğu halde duruyor
  (5.6 kural 6); bu görevin kapsamında olmadığı için silinmedi.

**Doğrulama**
- `./Tooling/Scripts/verify-ios.sh --package Features`: geçti, uyarı yok.
- `./Tooling/Scripts/verify-ios.sh --app`: geçti.
- `cd Packages/Core && swift build`: geçti (`FloatingMapButton` macOS'ta da derleniyor).
- `swiftlint lint --strict`: yeni/değişen dosyalarda 0 ihlal. Tek ihlal
  `SemanticColors.swift:132` (dosya sonu satır sonu eksik); bu proje sahibinin açık
  düzenlemesi (`shadowFloating` eklenmesi), dokunulmadı. `swift format lint`: aynı tek uyarı.
- Simülatör (iPhone SE 3, `xxxLarge`, açık tema): orta kademede butonlar sayfanın üst kenarının
  bir boşluk üstünde; **küçük kademede arama çubuğu kırpılmadan tam görünüyor**, butonlar
  yerinde. Küçük kademe, açılış kademesi derleme süresince geçici olarak değiştirilip görüntü
  alınarak doğrulandı; değişiklik hemen geri alındı.
- Önizlemeler: SE / Pro Max × `Large` / `xxxLarge` × açık / koyu (orta kademe) + SE `xxxLarge`
  üzerinde üç kademe. Önizlemeler Xcode kanvasında açılmadı.
- `HomeMapModelTests`'e 2 test eklendi (açılış kademesi, aramanın sayfayı büyütmesi);
  çalıştırılmadı, proje sahibi koşuyor.

**Bilinen eksikler**
- Mapbox kaynak gösterimi sayfanın altında kalıyor (yukarıda).
- Butonlar ve arama hiçbir ekran açmıyor; hedef ekranlar yazılınca `AppRouter`'a bağlanır.
- Pro Max ve koyu tema simülatörde denenmedi, yalnızca önizlemeleri yazıldı.

**Sıradaki adım**
- Kaynak gösterimi için `MapEngine` kararı; ardından ana sayfa B parçası (kategori çipleri).

---

## Adım 26 — Uygulama akışı: kayıt → ana harita
**Tarih:** 2026-11-07

**Ne yapıldı**
- Geçici `RootView.opensMapOnLaunch` sabiti kaldırıldı; açılış yeniden kayıt akışıyla başlıyor.
- `AppRouter`'a akış durumu eklendi: `AppRouter.Flow` (`signUp`, `home`) ve salt okunur `flow`.
- `AppRouter.completeSignUp()`: gezinme yığınını boşaltır ve `flow`'u `.home` yapar; ana
  haritadan geri dönerek kayıt ekranlarına ulaşılamaz.
- Ad-soyad ekranının `onContinue`'su `completeSignUp()`'a bağlandı. `RootView` `flow`'a göre
  kayıt akışını ya da `HomeMapView`'ı gösteriyor.
- `AppRouterTests`'e iki test eklendi: açılışın kayıt akışıyla başlaması, kayıt bitince
  haritaya geçilip yığının boşalması.

**Dosyalar**
- Değişti: `App/Navigation/AppRouter.swift`, `App/RootView.swift`,
  `OnsarjTests/AppRouterTests.swift`, `PROGRESS.md`

**Kararlar ve açık noktalar**
- Akış değişikliği proje sahibinin açık isteğiyle yapıldı ("kayıttan sonra ana sayfaya
  yönlendir"). `Route`'a yeni durum eklenmedi; harita yığına itilen bir ekran değil, ayrı bir
  akışın kökü.
- Ad ve soyad henüz hiçbir yere gönderilmiyor (K-10 bekleniyor).
- **Açık nokta:** Oturum kalıcı değil. Kayıt tamamlandı bilgisi saklanmadığı için uygulama her
  açılışta kayıt akışıyla başlıyor. Saklanacak şey gerçek oturum token'ı olmalı (Keychain,
  CLAUDE.md 7) ve `AuthService` + backend sözleşmesine (K-10) bağlı. Sahte bir "kayıtlı"
  bayrağı yazılmadı (CLAUDE.md 2.3).
- Uygulama hedefine ürün bağlama veya `project.pbxproj` değişikliği gerekmedi.

**Doğrulama**
- `./Tooling/Scripts/verify-ios.sh --app`: geçti. Bağlayıcıdan (`ld`) iki
  "address ... points before section(33) start" uyarısı geldi; Swift kodundan değil,
  bağlama aşamasından.
- `swiftlint lint --strict`: 0 ihlal. `swift format lint` (değişen dosyalar): 0 ihlal.
- `AppRouterTests` çalıştırılmadı; proje sahibi testleri kendisi koşuyor.

**Bilinen eksikler**
- Oturum saklanmıyor (yukarıda). Giriş yap (`WelcomeView.onLogin`) hâlâ bağlı değil.
- Haritadan çıkış / oturumu kapatma yok; profil ekranı yazılınca ele alınır.

**Sıradaki adım**
- Proje sahibinin cihazda kayıt → harita akışını denemesi; ardından istasyon katmanı.

---

## Adım 25 — Mapbox Maps SDK, MapEngine, konum izni ve ana harita ekranı
**Tarih:** 2026-11-02

**Ne yapıldı**
- Token yönetimi: `Config/Secrets.xcconfig.template`, `Base.xcconfig`'te `#include?` ile
  isteğe bağlı `Secrets.xcconfig`. Token uygulamaya kısmi Info.plist (`App/Support/Info.plist`,
  `MBXAccessToken = $(MAPBOX_PUBLIC_TOKEN)`) ve yalnızca uygulama hedefine bağlı
  `Config/App.xcconfig` (`INFOPLIST_FILE`) üzerinden ulaşıyor; SDK token'ı kendisi okuyor.
- `ci_scripts/ci_post_clone.sh`: `MAPBOX_DOWNLOAD_TOKEN` → `~/.netrc`, `MAPBOX_PUBLIC_TOKEN` →
  `Config/Secrets.xcconfig` (ikisi de izin 600). Değişken eksikse, indirme token'ı `sk.` ya da
  genel token `pk.` ile başlamıyorsa açık mesajla duruyor.
- `MapboxKit`: Maps SDK `exact: "11.33.1"`, yalnızca `MapEngine` hedefinde. `MapEngine`:
  `MapView` (UIViewRepresentable; dışarıya sade `UIView` döner, Mapbox tipi sızmaz), `MapStyle`
  (açık: Standard + `day`, koyu: Standard + `night`; tema değişince kendiliğinden geçer),
  `MapCamera` (başlangıç bölgesi, `followUser()`, `isFollowingUser`).
- Başlangıç görünümü cihazın bölge ayarındaki ülke: `LocationKit/CountryBounds` paket içi
  tablodan (237 ülke, Natural Earth v5.1.2, kamu malı) ülkenin sınır kutusunu verir; harita
  açılınca kutu ekrana sığdırılır. Bölge belirlenemezse `CountryBounds.fallbackRegionCode`
  (`"TR"`). İnternet gerekmez (K-03).
- `LocationKit`: `LocationAuthorization` (3 durum), `LocationSource` protokolü, `CountryBounds`,
  `DeviceLocationSource` (`CLLocationManager`; izin ve konum `AsyncStream` olarak, konum
  güncellemeleri yalnızca abone varken ve izin verilmişken çalışır).
- `HomeMapFeature`: `HomeMapView` + `HomeMapModel` + `Components/RecenterButton`. Tam ekran
  harita, konum göstergesi, sağ altta "konumuma dön". İzin yalnızca butona ilk dokunuşta
  isteniyor; reddedilmişse Ayarlar'a yönlendiren uyarı açılıyor.
- `NSLocationWhenInUseUsageDescription` (en/tr) ve 5 `home.map.*` metni eklendi.

**Dosyalar**
- Eklendi: `Config/Secrets.xcconfig.template`, `Config/App.xcconfig`, `App/Support/Info.plist`,
  `ci_scripts/ci_post_clone.sh`,
  `Packages/MapboxKit/Sources/MapEngine/{MapView,MapStyle,MapCamera}.swift`,
  `Packages/MapboxKit/Tests/MapboxKitTests/MapStyleTests.swift`,
  `Packages/Core/Sources/LocationKit/{LocationAuthorization,LocationSource,DeviceLocationSource,CountryBounds}.swift`,
  `Packages/Core/Sources/LocationKit/Resources/CountryBounds.json`,
  `Packages/Core/Tests/CoreTests/CountryBoundsTests.swift`,
  `Packages/Features/Sources/HomeMapFeature/{HomeMapView,HomeMapModel}.swift`,
  `Packages/Features/Sources/HomeMapFeature/Components/RecenterButton.swift`,
  `Packages/Features/Tests/FeaturesTests/HomeMapModelTests.swift`
- Değişti: `Config/Base.xcconfig`, `Packages/MapboxKit/Package.swift`, `Packages/Core/Package.swift`
  (yalnızca `LocationKit`'e `resources: [.process("Resources")]`, proje sahibinin izniyle),
  `Packages/Features/Package.swift`, `App/Composition/AppDependencies.swift`, `App/RootView.swift`,
  `App/Resources/InfoPlist.xcstrings`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`
- Değişti (otomatik, paket çözümlemesi): `Packages/{MapboxKit,Features,Services}/Package.resolved`,
  `Onsarj.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`
- Değişti (proje sahibi, Xcode arayüzünden): `Onsarj.xcodeproj/project.pbxproj` — Info.plist
  üyelik istisnası, `App.xcconfig` referansı ve uygulama hedefinin iki yapılandırmasına bağlanması;
  `HomeMapFeature` ve `LocationKit` ürünlerinin uygulama hedefine bağlanması
- Silindi: `Packages/MapboxKit/Sources/MapEngine/MapEngine.swift`,
  `Packages/Core/Sources/LocationKit/LocationKit.swift` (yer tutucular)

**Kararlar ve açık noktalar**
- Sürüm `exact: "11.33.1"` (proje sahibi). 11.34.1 bir günlüktü; fark yalnızca çevrimdışı
  yöneticideki bir düzeltme. Navigation SDK eklenince ikisi birlikte güncel sürüme çıkar.
- `INFOPLIST_KEY_MBXAccessToken` çalışmadı: Xcode yalnızca tanıdığı `INFOPLIST_KEY_*`
  anahtarlarını aktarıyor. Kısmi Info.plist + `App.xcconfig` seçildi (proje sahibi, seçenek a).
- `MAPBOX_DOWNLOAD_TOKEN` zorunlu (proje sahibi). Maps 11.33.1 ikilileri şu an token'sız iniyor;
  Navigation SDK için kesin gerekecek. `MAPBOX_PUBLIC_TOKEN` Xcode Cloud'da Secret değil
  (uygulamaya gömülüyor, gizli değil); yalnızca indirme token'ı Secret.
- Standard'ın ayrı bir `standardNight` adresi yok; koyu tema aynı stilin `night` ışık ön
  ayarıyla veriliyor. Adres iki temada aynı olduğu için tema değişimi stili yeniden yüklemiyor.
- Mapbox'a konum verisi `LocationKit`'ten veriliyor (`LocationDataModel`). Mapbox kendi
  `AppleLocationProvider`'ını oluşturmuyor; aksi halde gösterge ilk çizildiğinde izni kendisi
  isterdi. Uygulamada tek konum kaynağı var.
- **Platform koruması yazılmadı** (CLAUDE.md 6.8: MapboxKit'te koruma yazılmaz; Mapbox'ın
  macOS sürümü de yok). Proje sahibi onayladı; sayaç **3**.
- Kamera davranışları (proje sahibi onayladı): izin daha önce verilmişse açılışta kamera
  kullanıcıya gider; izlerken zoom 15, kuzey yukarı, eğim yok (yön ve eğim navigasyonun işi);
  izin reddedilmişse butona dokununca Ayarlar uyarısı açılır.
- Başlangıç görünümü (proje sahibi): sabit Türkiye görünümü yerine cihazın bölgesindeki ülke.
  Veri kaynağı olarak paket içi sınır kutuları seçildi; CLGeocoder ağ gerektirdiği için (K-03),
  elle yazılmış liste her yeni pazarda kod değişikliği gerektirdiği için elendi.
  Kutu yöntemi: ülkenin en büyük poligonu + ona en fazla 3° uzaklıkta, alanı ana karanın en az
  %0,5'i olan parçalar; uzak denizaşırı topraklar (Fransız Guyanası, Alaska, Hawaii) dışarıda.
  Kaynak, sürüm, lisans, alınma tarihi ve yöntem JSON dosyasının başında yazılı. Yalnızca dört
  sayılık kutular var, poligon yok (10 KB). Kutular 180. boylamı geçmiyor.
- `"TR"` yedeği iki yerde duruyor: `CountryBounds.fallbackRegionCode` ve
  `PhoneNumberFormatter.fallbackRegionCode`. İki modül birbirine bağımlı değil; ortak bir yere
  almak bağımlılık değişikliği gerektirir. Ana pazar değişirse ikisi birlikte değişir.
- `MapEngine` `LocationKit`'e bağımlı olmadığı için iki benzer tip var: `CountryBounds`
  (LocationKit) ve `MapCamera.Region` (MapEngine); `HomeMapModel` birini diğerine çevirir.
- **Geçici açılış** (proje sahibinin açık kararı, CLAUDE.md 2.3'e bilinçli istisna):
  `RootView.opensMapOnLaunch = true`. Kayıt akışı silinmedi, dokunulmadı.
- Kenardan kaydırarak geri dönme düzeltmesi (commit `37e212c`, `6aa85df`) proje sahibi
  tarafından cihazda denendi, çalışıyor; ayrı bir adım olarak kaydedilmedi.
  `OnsarjUITests/SwipeBackProbeTests.swift`'in kalıcı mı olacağı karar bekliyor.

**Doğrulama**
- Swift 6 katı eşzamanlılık: `MapEngine` ve `HomeMapFeature` `-swift-version 6` ile,
  Mapbox modülleri (`MapboxMaps`, `MapboxCommonWrapper`, `MapboxCoreMapsWrapper`) kendi
  paketlerinin bildirdiği `-swift-version 5` ile derlendi. Derleme günlüklerinde **sıfır uyarı,
  sıfır hata.** Mapbox protokolü `ViewportStatusObserver` için `@preconcurrency` uyumu kullanıldı.
- `cd Packages/Core && swift build`: geçti.
- `verify-ios.sh`: tüm paketler ve uygulama şeması geçti. Bölge sığdırmada önce kullanılan
  `camera(for:padding:bearing:pitch:maxZoom:offset:)` kullanımdan kaldırılmış çıktı; yerine
  `camera(for:camera:coordinatesPadding:maxZoom:offset:)` kullanıldı, uyarı yok.
- `xcodebuild test` (iPhone 16 Pro simülatörü): `HomeMapModelTests` 8/8, `MapStyleTests` 3/3,
  `CountryBoundsTests` 6/6 geçti (son ikisi kaynak dosyasının iOS paketine girdiğini de sınar).
  `swift test --filter CountryBoundsTests` (macOS): 6/6.
- `swiftlint lint --strict`: 0 ihlal. `swift format lint`: 0 ihlal.
- Açık/koyu stil seçimi birim testiyle doğrulandı (Mapbox'ın `standard(lightPreset:)` tanımına
  eşit). Harita proje sahibi tarafından cihazda çalıştırıldı.
- Token yolu: üretilen `Onsarj.app/Info.plist`'te `MBXAccessToken` dolu; test hedeflerinde yok.

**Bilinen eksikler**
- **Geçici:** Açılış doğrudan haritaya gidiyor, kayıt akışı atlanıyor
  (`App/RootView.swift`, `opensMapOnLaunch`). Geri almak tek satır: `false`.
- Ülke kutusuyla açılış cihazda henüz denenmedi (önceki sabit Türkiye görünümü denendi).
- Takımada ülkelerinde (ör. Endonezya) kutu yalnızca ana kümeyi kapsar; ilk görünüm ülkenin
  bir kısmını gösterir.
- `HomeMapView` önizlemesinde harita çizilmeyebilir (token ve ağ gerekir); beklenen durum.
- Konum göstergesi yönü `course`'tan (hareket yönü) geliyor; pusula yönü (heading) yok.
- CLAUDE.md bölüm 10 maddeleri kapanmadı, bkz. aşağı.

**CLAUDE.md bölüm 10**
- "Mapbox SDK'larının Swift 6 strict concurrency ile uyumu": **Maps SDK için sıfır uyarı, sıfır
  hata.** Madde işaretlenmedi (proje sahibi): Maps ve Navigation'ı birlikte kapsar,
  Navigation SDK eklendiğinde kapanır.
- Özel Mapbox stilinin telefonda görünmesi: hazır Standard stil kullanılıyor, özel stil yok;
  açık kalıyor.

**Sıradaki adım:** Ülke kutusuyla açılışın cihazda denenmesi; ardından istasyon katmanı.

---

## Adım 24 — Uygulamanın Türkçe açılması
**Tarih:** 2026-10-25

**Ne yapıldı**
- Neden bulundu: Telefon dili Türkçeyken uygulama İngilizce açılıyordu. iOS uygulamanın dilini,
  ana paketin (`Onsarj.app`) bildirdiği dillere göre seçer. Türkçe metinler yalnızca
  `Core_Localization.bundle/tr.lproj` içindeydi; ana pakette hiç `.lproj` klasörü ve
  `CFBundleLocalizations` yoktu. Bu yüzden iOS geliştirme diline (`en`) düşüyordu.
- Neden doğrulandı: Aynı derlemenin Info.plist'ine yalnızca `CFBundleLocalizations = [en, tr]`
  eklenince uygulama Türkçe açıldı. Deneme geçici bir derleme kopyasında yapıldı, depoya girmedi.
- Proje sahibi Xcode'dan Turkish yerelleştirmesini ekledi (`knownRegions` listesine `tr`).
- `App/Resources/InfoPlist.xcstrings` oluşturuldu. İlk anahtar `CFBundleDisplayName`:
  en ve tr karşılığı `onsarj`. Derleme artık ana pakette `en.lproj` ve `tr.lproj` üretiyor.
- Dört ekran (karşılama, telefon, SMS kodu, ad-soyad) simülatörde Türkçe açılıp gezildi.

**Dosyalar**
- Eklendi: `App/Resources/InfoPlist.xcstrings`
- Değişti (proje sahibi, Xcode arayüzünden): `Onsarj.xcodeproj/project.pbxproj`, yalnızca
  `knownRegions` listesine `tr` satırı.

**Kararlar ve açık noktalar**
- Uygulamanın desteklediği dilleri bildirme yolu olarak `InfoPlist.xcstrings` seçildi
  (Apple'ın standart yolu). Alternatifi `CFBundleLocalizations` anahtarıydı; bunun için ayrı
  bir Info.plist, `xcconfig` ayarı ve senkronize klasörde üyelik istisnası gerekiyordu.
- İzin metinleri (`NSLocation*`, `NSUserNotifications*`) şimdi eklenmedi; harita ekranına
  gelindiğinde aynı dosyaya girecek. Ana paketten çevrilmeleri gerektiği için yerleri burası.
- Dil bildirimi artık uygulama hedefinde duruyor. Yeni bir dil eklenirse hem paketteki
  `Localizable.xcstrings`'e hem `InfoPlist.xcstrings`'e o dilin karşılıkları girilmeli;
  aksi halde iOS o dili uygulamada görmez.

**Doğrulama**
- Geçici UI testi (iPhone 17 Pro simülatörü, `-AppleLanguages (tr)`): dört ekranın Türkçe
  başlığı ve butonları bulunup ekran görüntüleri alındı, test geçti. Test sonra silindi.
- Simülatörün sistem dili `tr-TR` iken uygulama argümansız başlatıldı: karşılama ekranı Türkçe.
- `verify-ios.sh --app`: geçti. `swiftlint lint --strict`: ihlal yok.

**Bilinen eksikler**
- Ad-soyad ekranında simülatörün kendi klavye tanıtım sayfası İngilizce çıktı. Bu sistem
  klavyesinin dili, uygulamayla ilgisi yok.

**Sıradaki adım:** Kenardan kaydırarak geri dönmenin düzeltilmesi.

---

## Adım 23 — Koyu tema denetimi
**Tarih:** 2026-10-17

**Ne yapıldı**
- Dört ekran (`WelcomeView`, `PhoneEntryView`, `VerificationCodeView`, `NameEntryView`), alt
  bileşenleri (`AuthFeature/Components`) ve `DesignSystem/Components` altındaki üç bileşen
  tarandı: `Palette`'e doğrudan başvuru, `.white`/`.black`, `Color(.system…)`, `UIColor`
  sabiti yok. Tek sabit `CodeInputField`'deki `.clear`; görünmez giriş alanı için bilerek
  kullanılıyor, renk değil.
- `PrimaryButton`: devre dışıyken metin `Theme.onActionPrimaryDisabled` (önce her durumda
  `onActionPrimary` idi; koyu temada devre dışı butonda siyah zemin üzerinde siyah metin olurdu).
- Önizlemeler: dört ekranın her durumuna ve `ScreenHeader`, `FormTextField` önizlemelerine
  koyu tema varyantı eklendi (iPhone 17 Pro Max · Large · koyu). Ekran önizlemelerindeki
  görünüm kurulumu yardımcı fonksiyona alındı, tekrar etmiyor.
- Logo: `brand-logo` koyu varyantı (`brand-logo-white.svg`) tanımlı ve doğru seçiliyor.
  Geçici bir testle simülatörde ölçüldü: opak piksellerin ortalama parlaklığı açık temada
  0,16, koyu temada 0,78. Test sonra silindi.
- UIKit tarafı: `PhoneNumberTextField`'deki `UIColor(Theme.textPrimary)` ve
  `UIColor(Theme.textPlaceholder)` dönüşümlerinin dinamik kaldığı (açık/koyu farklı çözülüyor)
  aynı geçici testle doğrulandı.

**Dosyalar**
- Değişti: `Packages/Core/Sources/DesignSystem/Components/{PrimaryButton,ScreenHeader,FormTextField}.swift`,
  `Packages/Features/Sources/AuthFeature/{WelcomeView,PhoneEntryView,VerificationCodeView,NameEntryView}.swift`,
  `Packages/Core/Sources/DesignSystem/{UITypography,SemanticColors,ColorPalette}.swift` (yalnızca son satır sonu)
- Değişmedi (denetlendi, sorun yok): `AuthFeature/Components/{IconBadge,PhoneNumberField,
  PhoneNumberTextField,CodeInputField,ResendCodeButton,OnboardingSlide,PageIndicator,CountryPicker}.swift`

**Kararlar ve açık noktalar**
- `CountryPicker` (alt sayfa) liste zemini, satır zemini, ayraçlar, arama çubuğu ve boş arama
  görünümü (`ContentUnavailableView`) sistem renklerini kullanıyor; açıkça yazılmış renk yok.
  Koyu temada alt sayfanın sistem zemini `#1C1C1E` = `Palette.ink1` = `Theme.backgroundElevated`,
  yani görünür fark yok. Token'a bağlanması istenirse ayrı iş: `scrollContentBackground` ve
  `listRowBackground` ile `Theme.backgroundElevated`; ayraç için `Theme.borderSubtle`.
- Koyu temada yer tutucu (`ink4` `#5A5A5F`) alan zemini (`ink1`) üzerinde düşük kontrastlı
  (yaklaşık 2,5:1). Yer tutucu için kabul edilebilir; token değeri proje sahibinin kararı.

**Doğrulama**
- `verify-ios.sh --package Features`, `--package Core`, `--app`: geçti. `swift build` (Core): geçti.
- `swiftlint lint --strict`, `swift format lint --strict`: ihlal yok. `UITypography.swift`,
  `SemanticColors.swift`, `ColorPalette.swift` sonunda eksik olan satır sonu, proje sahibinin
  bu seferlik izniyle eklendi (renk değerlerine dokunulmadı).
- Ekranlar simülatörde koyu temada gözle kontrol edilmedi; önizlemeler eklendi.

**Bilinen eksikler**
- Koyu temanın SE ve xxxLarge kombinasyonları ayrı önizlenmiyor (koyu varyant yalnızca
  Pro Max · Large).

**Sıradaki adım:** Önizlemelerin Xcode'da koyu temada gözden geçirilmesi. `CountryPicker`
ve yer tutucu kontrastı proje sahibince kontrol edildi, olduğu gibi kalıyor.

---

## Adım 22 — Ad ve soyad ekranı, ortak form metin alanı
**Tarih:** 2026-10-17

**Ne yapıldı**
- `FormTextField` (`DesignSystem/Components`): tek satırlık form alanı. Görünümü ve yüksekliği
  telefon ekranındaki numara alanıyla aynı (`Theme.backgroundSubtle`, `Radius.field`, en az
  `Spacing.minTapTarget` + üstte/altta `Spacing.xs`). Dışarıdan: metin, yer tutucu anahtarı +
  paket, `textContentType`, büyük harf davranışı, dönüş tuşu, hata durumu (kenarlık
  `Theme.borderError`). Bağlamanın sahibi değeri keserse alan bunu kendi metnine geri yazar.
- `NameEntryView` + `NameEntryModel`: diğer iki ekranla aynı düzen. Ekran açılınca ad alanı
  odaklanıyor. Ad alanında `.next` soyada geçiriyor, soyadda `.done` klavyeyi kapatıyor.
  `.givenName` / `.familyName`, `.words`, otomatik düzeltme kapalı.
- Doğrulama: kırpıldıktan sonra en az 2 karakter ve en az bir harf. Karakter süzülmüyor.
  Her alan en fazla 50 karakter, fazlası kesiliyor. İki alan geçerli olana kadar "Devam"
  devre dışı. `onContinue` kırpılmış değerleri veriyor.
- Yönlendirme: `Route.nameEntry` eklendi. SMS ekranının `onSubmit`'i her kodda ad ekranına
  geçiyor (kayıtlı kullanıcı ayrımı K-10'u bekliyor). Ad ekranından geri dönüş
  `AppRouter.pop(to: .phoneEntry)` ile telefon ekranına gidiyor; harcanmış kodun ekranına
  dönülmüyor. `onContinue` bağlı değil, sonraki ekran tasarlanmadı.
- `user-entry-icon` görsel setinin `Contents.json`'ı diğer iki simgeyle aynı yapıya getirildi
  (tek ölçek, vektör korunuyor, `Original` çizim). Önceki hali SVG'yi 1x'e rasterleyip
  bulanık gösterirdi.
- 6 `signup.name.*` metni eklendi (İngilizce ve Türkçe).

**Dosyalar**
- Eklendi: `Packages/Core/Sources/DesignSystem/Components/FormTextField.swift`,
  `Packages/Features/Sources/AuthFeature/{NameEntryView,NameEntryModel}.swift`,
  `Packages/Features/Tests/FeaturesTests/NameEntryModelTests.swift`
- Değişti: `App/Navigation/{Route,AppRouter}.swift`, `App/RootView.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`,
  `Packages/Features/Sources/AuthFeature/Resources/Media.xcassets/user-entry-icon.imageset/Contents.json`

**Kararlar**
- `FormTextField.swift` dosyasının tamamı `#if canImport(UIKit)` içinde (proje sahibinin
  kararı, CLAUDE.md 6.8 "üçüncü durum"). Core'da `swift build` ayakta kalıyor.
  **Ayırma eşiği sayımı:** tüm dosyası korunan dosyalar `UITypography.swift` ve
  `FormTextField.swift`, yani **2**. `SemanticColors.swift`'te yalnızca import ve bir başlatıcı
  korunuyor, sayılmadı. Proje sahibi "üçüncüsü" demişti; sayımın teyidi bekleniyor. Eşik: 5.
- `IconBadge` değiştirilmedi. Görevin 2. maddesi zaten karşılanmıştı: bileşen `Image` alıyor,
  hem asset hem SF Symbol kabul ediyor. Ayrıca bileşen `DesignSystem`'de değil,
  `AuthFeature/Components` içinde.
- 50 karakter sınırı geçersizlik değil, kesme olarak uygulandı: fazlası alana girmez.
- Soyad alanındaki "Bitti" yalnızca klavyeyi kapatıyor, formu göndermiyor (varsayım).
- `FormTextField`'in hata durumu bu ekranda kullanılmıyor; tasarımda hata gösterimi yok.
- Geri oku etiketi `signup.phone.accessibility.back` yeniden kullanıldı (SMS ekranındaki gibi).

**Doğrulama**
- `verify-ios.sh --package Features`, `--package Core`, `--app`: geçti. `swift build` (Core): geçti.
- `xcodebuild test -scheme Features-Package` (iPhone 16 Pro simülatörü): 2 suite, 17 test geçti.
  `NameEntryModel` testleri: kırpma, 2 karakter alt sınırı, harfsiz girdinin reddi, isim içi
  noktalama, 50 karakter üst sınırı, butonun etkinleşmesi.
- `swiftlint lint --strict` ve `swift format lint`: yeni ihlal yok. Var olan iki ihlal:
  `UITypography.swift` ve `SemanticColors.swift` sonunda satır sonu eksik. Görev bu dosyalara
  dokunmayı yasakladığı için düzeltilmedi.
- Ekran proje sahibi tarafından simülatörde kontrol edildi, sorun bildirilmedi.

**Bilinen eksikler**
- Akıllı tırnak: SwiftUI'da kapatan bir değiştirici yok. Otomatik düzeltme kapalıyken
  sistemin akıllı tırnak uygulamadığı varsayıldı, `O'Brien` girişiyle cihazda denenmedi.
  Tutmazsa ya `FormTextField` UIKit'e geçer ya da kesme işareti kayıt sırasında normalleştirilir.
- Kenardan kaydırarak geri dönme çalışmıyor (Adım 21'den beri).
- `UITypography.swift` ve `SemanticColors.swift` lint ihlalleri.

**Sıradaki adım:** Ad-soyad sonrası ekranın tasarımı; K-10 gelince kod doğrulama ve
kayıt servislerinin bağlanması.

---

## Adım 21 — Ortak üst çubuk (ScreenHeader), SMS ekranı metinleri
**Tarih:** 2026-10-14

**Ne yapıldı**
- `ScreenHeader` (`DesignSystem/Components`): ortada başlık, solda geri oku. Telefon ve SMS
  ekranlarındaki yerel `toolbar` kopyaları silindi; iki ekran da sistem gezinme çubuğunu
  gizleyip bu bileşeni kullanıyor. Önizleme: SE ve Pro Max × Large ve xxxLarge.
- Geri oku: iOS 26'nın çizdiği cam çerçeve ve arka plan yok, yalnızca ok. Ok küçüldü
  (`Typography.buttonSmall`). Dokunma alanı `Spacing.minTapTarget` karesi (`contentShape`).
- SMS ekranından "Değiştir" kaldırıldı: `onChangeNumber` kapanışı, `RootView` bağlantısı ve
  `verification.action.changeNumber` anahtarı silindi. Numarayı değiştirmek için geri oku kullanılıyor.
- Tekrar gönderme satırı: önce soluk "Kod gelmedi mi?", yanında geri sayım ya da altı çizili
  "Kodu tekrar gönder". Büyük yazıda alt alta geçiyor.
- Metinler: başlık "Enter your code" / "Kodunu gir". Açıklama "We sent a 6-digit code by SMS to" /
  "6 haneli kodu SMS ile şu numaraya gönderdik:". Yeni anahtar: `verification.resend.question`.

**Dosyalar**
- Eklendi: `Packages/Core/Sources/DesignSystem/Components/ScreenHeader.swift`
- Değişti: `Packages/Features/Sources/AuthFeature/{PhoneEntryView,VerificationCodeView}.swift`,
  `Packages/Features/Sources/AuthFeature/Components/ResendCodeButton.swift`, `App/RootView.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`

**Kararlar**
- `ScreenHeader` bir `toolbar` öğesi değil, görünüm olarak yazıldı (`safeAreaInset(edge: .top)`).
  Böylece görünüm iOS 17'den 26'ya kadar aynı kalıyor; iOS 26'nın cam arka planını
  sürüm kontrolüyle kapatmak gerekmiyor.
- DesignSystem `Localization`'a bağlı olmadığı için metinler `PrimaryButton`'daki gibi anahtar +
  paket olarak veriliyor.
- Başlık, uygulamadaki diğer başlıklar gibi cümle düzeninde yazıldı: "Enter your code".

**Doğrulama**
- `swift build` (Core), `verify-ios.sh` (tam: uygulama ve tüm paketler): geçti.
- `swiftlint --strict`, `swift format lint`: yeni ihlal yok.
- Simülatörde (iPhone 16 Pro, İngilizce) iki ekranın görüntüsü alınıp kontrol edildi.
  Geçici UI testi silindi.

**Bilinen eksikler**
- Sistem gezinme çubuğu gizli olduğu için kenardan kaydırarak geri dönme çalışmıyor
  (önceden de geri düğmesi gizli olduğu için çalışmıyordu).
- Simülatörde `-AppleLanguages (tr)` ile başlatılan uygulama İngilizce açıldı. Uygulamanın
  Türkçe yerelleştirmeyi bildirip bildirmediği (Info.plist / proje bölgeleri) kontrol edilmeli.
  İncelenmedi, proje dosyasına dokunulmadı.
- SE ve xxxLarge matrisi cihazda gözle kontrol edilmedi.

**Sıradaki adım:** Türkçe dil sorununun kontrolü; ardından ad-soyad ekranı (tasarım bekleniyor).

---

## Adım 20 — SMS kodu ekranında görsel düzeltmeler
**Tarih:** 2026-10-14

**Ne yapıldı**
- Simge: SF Symbol yerine proje sahibinin `sms-entry-icon` SVG'si. Görsel seti
  `phone-entry-icon` ile aynı yapıya getirildi: tek ölçek, vektör korunuyor, `Original` çizim.
- Kod alanı 6 ayrı kareye bölündü (`Typography.numericLarge`, `Theme.backgroundSubtle`,
  `Radius.field`, kareler eşit genişlikte). Sıradaki hanenin karesi kenarlıkla vurgulanıyor,
  yazıldıkça bir sonrakine geçiyor. Hata varken bütün kareler `Theme.borderError`.
- Alanın üstünde görünen yer tutucu metin ("Verification code, 6 digits") kaldırıldı.
  Etiket artık yalnızca VoiceOver'a veriliyor.
- "Değiştir" ve "Kodu tekrar gönder": yeşil yerine altı çizili `Theme.textPrimary`,
  `Typography.secondary`. Geri sayım soluk düz metin.
- Kod alanı ile tekrar gönderme satırı arası daraltıldı: aralık `Spacing.xs`, satırın 44pt
  dokunma alanı metnin altına doğru uzuyor.

**Dosyalar**
- Değişti: `Packages/Features/Sources/AuthFeature/VerificationCodeView.swift`,
  `Packages/Features/Sources/AuthFeature/Components/{CodeInputField,ResendCodeButton}.swift`,
  `Packages/Features/Sources/AuthFeature/Resources/Media.xcassets/sms-entry-icon.imageset/Contents.json`

**Kararlar**
- **[Onay]** Etkin karenin kenarlığı `Theme.actionPrimary`. Odak kenarlığı için ayrı bir
  token yok ve yeni token eklenmedi. İstenirse `borderFocused` token'ı proje sahibince eklenir.
- Adım 19'daki "Devam açılmıyor" bildirimi kodda tekrar oluşturulamadı. Simülatörde akış
  çalışıyor; büyük olasılıkla eski derlemeden kaynaklandı.

**Doğrulama**
- `verify-ios.sh --package Features` ve `--app`: geçti. `swiftlint --strict`,
  `swift format lint`: yeni ihlal yok.
- Simülatörde (iPhone 16 Pro, Large) geçici bir UI testiyle ekran görüntüsü alınıp kontrol
  edildi. Test dosyası sonra silindi, depoda kalmadı.

**Bilinen eksikler**
- SE ve xxxLarge matrisi gözle kontrol edilmedi.
- Hata mesajı alanı boşken de bir satır yer kaplıyor (zıplamayı önlemek için).
- Önceki görevin 1. ve 2. maddeleri (`ScreenHeader` ortak bileşeni, geri butonunun
  sadeleşmesi) henüz yapılmadı.

**Sıradaki adım:** `ScreenHeader` ve geri butonu.

---

## Adım 19 — SMS doğrulama kodu ekranı
**Tarih:** 2026-10-14

**Ne yapıldı**
- `VerificationCodeView`: telefon ekranıyla aynı dikey düzen. Gezinme çubuğu, `IconBadge`
  (`message.fill`), başlık, açıklama + numara + "Değiştir" bağlantısı, kod alanı, hata
  mesajı, tekrar gönderme satırı, altta `PrimaryButton`. Numara E.164 olarak gelir,
  `PhoneNumberFormatter` ile `+90 553 735 93 94` biçiminde gösterilir.
- `CodeInputField`: tek kutuda 6 hane (`Typography.numeric`), boş haneler
  `Theme.textPlaceholder` renginde `minus` simgesi. Üzerine metni ve imleci saydam bir
  SwiftUI `TextField` bindirildi (`.numberPad`, `.oneTimeCode`), ekran açılınca odaklanıyor.
  Hata varken kenarlık `Theme.borderError`. VoiceOver'a tek alan olarak sunuluyor.
- `VerificationCodeModel`: rakam dışı karakter ve 6'dan fazla hane süzülüyor. 6 hane
  dolunca kod kendiliğinden gönderiliyor. Süren gönderim (`submission`) varken ikinci
  gönderim yapılmıyor. Yeni bir rakam yazılınca hata temizleniyor.
- `ResendCodeButton`: geri sayım, başlangıç anı + süreden hesaplanıyor (`TimelineView`,
  1 sn). Arka planda geçen süre de sayılıyor. Süre dışarıdan veriliyor (varsayılan 60 sn).
- Hata görünümü: `VerificationCodeError` (şimdilik `invalidCode`). Mesaj alanı hata yokken
  de saydam olarak yerini koruyor, içerik zıplamıyor. Hata çıkınca VoiceOver'a duyuruluyor.
  Geri sayım `updatesFrequently` ile her saniye seslendirilmiyor.
- `Route.verificationCode(phoneNumber:)` eklendi. Telefon ekranındaki "Devam" artık bu
  ekrana geçiyor. "Değiştir" ve geri oku telefon ekranına dönüyor, girilen numara dolu kalıyor.

**Dosyalar**
- Eklendi: `Packages/Features/Sources/AuthFeature/{VerificationCodeView,VerificationCodeModel,VerificationCodeError}.swift`,
  `Packages/Features/Sources/AuthFeature/Components/{CodeInputField,ResendCodeButton}.swift`,
  `Packages/Features/Tests/FeaturesTests/VerificationCodeModelTests.swift`
- Değişti: `App/Navigation/Route.swift`, `App/RootView.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings` (9 `verification.*` anahtarı)

**Kararlar** (proje sahibinin onayını bekleyenler işaretli)
- **[Onay]** `onSubmit` imzası `(code) async throws(VerificationCodeError)`. Hata
  "dışarıdan" bu kapanıştan fırlatılarak veriliyor. Kapanış sürdüğü sürece gönderim kilitli
  kalıyor; çift gönderim böyle engelleniyor. Ayrı bir hata parametresi, modelin durumuyla
  çift sahiplik yaratırdı.
- **[Onay]** Görevdeki dört dosyaya ek olarak `VerificationCodeError.swift` açıldı
  (CLAUDE.md 6.3, özelliğin kendi hata tipi).
- **[Onay]** Kod alanı `opacity(0)` yerine saydam metin + saydam `tint` kullanıyor. Saydam
  görünüm SwiftUI'da dokunuşu ve VoiceOver erişimini kaybediyor. Gizli alan, süzülen değeri
  kendi metnine geri yazıyor; kabul edilmeyen karakter alanda birikmiyor.
- Geri sayım metni `%lld` ile yazıldı (görevdeki `%d` yerine). `Int` argümanının doğru
  biçim belirteci bu.
- Görev tanımına uygun olarak `Route`'a yeni durum eklendi (CLAUDE.md 2.6, ekranlar arası yeni geçiş).
- "Değiştir" de `pop()` yapıyor. Telefon ekranı yığında durumunu koruduğu için numara dolu kalıyor.
  Geri okundan farkı şimdilik yalnızca kapanış düzeyinde.
- Geri düğmesi etiketi olarak mevcut `signup.phone.accessibility.back` anahtarı kullanıldı.
- Yazı tipleri: "Değiştir" ve tekrar gönderme `Typography.caption`. Geri sayım rakamları ve
  numara `.monospacedDigit()`. Rakam haneleri yayılmıyor, `Spacing.lg` aralıkla ortalanıyor.

**Doğrulama**
- `swift build` + `swift test` (Core): geçti, 11 test.
- `verify-ios.sh --package Features` ve `verify-ios.sh --app`: geçti.
- `xcodebuild test -scheme Features-Package` (iPhone 16 Pro simülatörü):
  `VerificationCodeModel` paketindeki 9 test geçti.
- `swiftlint --strict`, `swift format lint --strict`: ajanın dosyalarında ihlal yok.
  `UITypography.swift` ve `SemanticColors.swift` sonunda satır sonu eksik (proje sahibinin dosyaları).

**Bilinen eksikler**
- Önizleme matrisi derleniyor ama gözle kontrol edilmedi. Cihazda `.oneTimeCode` önerisi,
  otomatik odak ve VoiceOver davranışı elle denenmeli.
- `onSubmit` ve `onResend`, `RootView` içinde boş kapanış (backend yok, K-10).
  Kod doğrulanınca nereye gidileceği belirsiz.
- Tekrar gönderme başarısız olursa ne gösterileceği tanımlı değil.
- Hata mesajı alanı tek hata türünün yüksekliğini ayırıyor. Daha uzun mesajlı bir tür
  eklenirse bu alan yeniden ele alınmalı.

**Sıradaki adım:** Cihaz testi; ardından doğrulama sonrası ekran (K-10 ile).

---

## Adım 18 — Uluslararası telefon numarası girişi (K-21)
**Tarih:** 2026-10-13

**Ne yapıldı**
- `PhoneNumbers` hedefi (Core): PhoneNumberKit'in tek import noktası (5.3 kural 11).
  `PhoneNumberFormatter` (`@MainActor`; kütüphane tipleri `Sendable` değil), `PhoneCountry`
  (ISO kodu, arama kodu, bayrak, cihaz dilinden ad), `ParsedPhoneNumber` (ülke, ulusal
  rakamlar, biçimlenmiş metin, E.164, `isValid`).
- `PhoneNumberTextField`: `UITextField` sarmalayıcı. Rakam dışı karakter, ulusal ön ek (`0`)
  ve fazla basamak alana hiç girmez; yazılırken ülke biçimine göre gruplanır; imleç
  biçimlendirmeden sonra aynı rakamın arkasında kalır; ayraç silinince önceki rakam silinir.
  `+` ile başlayan yapıştırma/otomatik doldurmada ülke numaradan belirlenir.
- `CountryPicker`: aranabilir liste (ad, ISO kodu, arama kodu), sheet olarak açılır. Boş
  sonuçta `ContentUnavailableView.search`. Varsayılan ülke `Locale.current.region`, yoksa TR.
  Ülke değişince numara yeni biçime göre yeniden biçimlenir. Yer tutucu ülkenin örnek numarası.
- `onContinue` artık E.164 veriyor: `+905537359394`. Geçerlilik gevşek (uzunluk), kütüphaneden.
- `verify-ios.sh --package <Paket>`: tek paketi iOS için derler, uygulamayı atlar.
- `AppDependencies`: `PhoneNumberFormatter` tek örnek, ilk ihtiyaçta oluşturuluyor.

**Dosyalar**
- Eklendi: `Packages/Core/Sources/PhoneNumbers/{PhoneNumberFormatter,PhoneCountry,ParsedPhoneNumber}.swift`,
  `Packages/Core/Tests/PhoneNumbersTests/PhoneNumberFormatterTests.swift`, `Packages/Core/Package.resolved`,
  `Packages/Features/Sources/AuthFeature/Components/{PhoneNumberTextField,CountryPicker}.swift`,
  `App/Composition/AppDependencies.swift`
- Değişti: `Packages/Core/Package.swift`, `Packages/Features/Package.swift`,
  `Packages/Features/Sources/AuthFeature/{PhoneEntryView,PhoneEntryModel}.swift`,
  `Packages/Features/Sources/AuthFeature/Components/PhoneNumberField.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings` (3 anahtar),
  `App/RootView.swift`, `App/OnsarjApp.swift`, `Tooling/Scripts/verify-ios.sh`
- Silindi: `Packages/Features/Sources/AuthFeature/PhoneCountry.swift` (yerine `PhoneNumbers`)

**Kararlar**
- **K-21 sürüm düzeltmesi (proje sahibi onayı):** `4.3.0` yalnızca terk edilmiş
  `marmelroy` deposunda var; yeni depo `5.0.0` ile başlıyor. Kural
  `.upToNextMinor(from: "5.0.0")`, çözülen sürüm `5.0.12`. K-21 metni proje sahibince güncellenecek.
- `PhoneNumberKitUI` (hazır alan ve seçici) çekilmedi; kendi alanımız yazıldı.
- Testler ayrı `PhoneNumbersTests` hedefinde; `CoreTests` dokunulmadı (proje sahibi kararı).
- Features için platform koruması yazılmadı; `swift build` (Features) artık macOS'ta derlenmez,
  doğrulaması `verify-ios.sh --package Features` ile (proje sahibi kararı).
- UIKit yazı tipi: proje sahibinin eklediği `UITypography.numeric` kullanılıyor. Ajanın
  `Typography.swift`'e eklediği eşdeğer `numericUIFont` geri alındı (dosya HEAD ile aynı).
- Kütüphanenin `PartialFormatter`'ı iç durum taşıyor; her çağrıda yenisi oluşturuluyor.
  `PhoneNumberUtility` ilk oluşturmada ~25 ms (macOS ölçümü), bu yüzden tek örnek.
- Ülke seçici sheet; ekran içi sunum, `Route` değişmedi. Ek metin anahtarları:
  `signup.country.title`, `signup.country.search`, `signup.phone.accessibility.country`.
- Gevşek doğrulamanın sonucu: TR'de `4XX` ile başlayan 10 haneli numara da geçerli sayılır.

**Doğrulama**
- `swift build` + `swift test` (Core): geçti; `PhoneNumbersTests` 10 test / 12 durum geçti.
- `swift build` (Features): bilerek geçmez (UIKit). `verify-ios.sh` (tam): tüm şemalar geçti.
- `swiftlint --strict`, `swift format lint --strict`: ajanın dosyalarında ihlal yok.
  `UITypography.swift` ve `SemanticColors.swift` sonunda satır sonu eksik (proje sahibinin dosyaları).

**Bilinen eksikler**
- `PhoneNumbers` ürünü uygulama hedefine açıkça bağlı değil (`App/Composition` import ediyor,
  şu an `AuthFeature` üzerinden geçişli çözülüyor). Xcode'dan bağlanmalı.
- `PhoneNumberTextField` imleç/silme davranışı için otomatik test yok; cihazda elle denenmeli.
- Ülke seçici kapandıktan sonra klavye yeniden açılmıyor; kullanıcı alana dokunmalı.
- `PhoneEntryModel`, `WelcomeModel` birim testleri hâlâ ayrı görev.

**Sıradaki adım:** Cihaz testi; ardından SMS kodu ekranı.

---

## Adım 17 — Telefon ekranında özel simge
**Tarih:** 2026-10-13

**Ne yapıldı**
- Rozetteki SF Symbol (`phone.fill`) yerine proje sahibinin SVG simgesi
  (`phone-entry-icon`, 24×24, iki renkli) kullanılıyor. Gri daire korundu.
- Proje sahibinin eklediği iki ayrı görsel seti (`phone-entry-icon`,
  `phone-entry-icon-dark`) tek sette birleştirildi: koyu sürüm `Dark` görünümünde,
  `Original` çizim, vektör verisi korunuyor, tek ölçek.
- `IconBadge` artık `Image` alıyor: özel görsel kendi renk ve doğal boyutuyla, SF Symbol
  verilirse `Typography.titleSmall` + `Theme.textSecondary` ile çiziliyor.

**Dosyalar**
- Değişti: `Packages/Features/Sources/AuthFeature/Components/IconBadge.swift`,
  `Packages/Features/Sources/AuthFeature/PhoneEntryView.swift`,
  `Packages/Features/Sources/AuthFeature/Resources/Media.xcassets/phone-entry-icon.imageset/`
- Silindi: `.../Media.xcassets/phone-entry-icon-dark.imageset/`

**Kararlar**
- Simge yalnızca bu ekrana ait; `DesignSystem`'e değil `AuthFeature` kaynaklarına konuldu.
- Simge 24pt sabit (doğal boyut), yazı boyutuyla ölçeklenmiyor; daire ölçekleniyor.

**Doğrulama**
- `swift build` (Features) ve `verify-ios.sh --app`: geçti. Lint: ajanın dosyalarında ihlal yok.

**Bilinen eksikler**
- **Açık ve koyu SVG dosyaları birebir aynı.** Koyu tema sürümü proje sahibi tarafından
  `Dark` kutusuna yeniden eklenmeli.

**Sıradaki adım:** Telefon numarası biçiminin düzenlenmesi.

---

## Adım 16 — İlk yönlendirme: AppRouter ve Route
**Tarih:** 2026-10-13

**Ne yapıldı**
- `AppRouter` (`@Observable`): gezinme yığını (`path`), `push` ve `pop`. Özellikler arası
  tek geçiş noktası (CLAUDE.md 5.3 kural 1).
- `Route`: ilk hedef `phoneEntry`. Karşılama ekranı yığının tabanı, `Route`'ta yer almaz.
- `RootView`: `NavigationStack(path:)`; karşılamadaki "Telefon ile Devam Et" →
  `PhoneEntryView`, geri oku → `pop`.
- Karşılama ekranında gezinme çubuğu gizlendi; boş çubuk logoyu aşağı itiyordu.

**Dosyalar**
- Eklendi: `App/Navigation/{AppRouter,Route}.swift`
- Değişti: `App/RootView.swift` (dosya sonundaki eksik satır sonu da giderildi)

**Kararlar**
- Proje sahibi ekranı cihazda test edebilmek için bağlantıyı istedi. CLAUDE.md'deki yapıya
  uygun olarak `App/Navigation/` altında kuruldu. `App/` senkronize klasör olduğu için
  `project.pbxproj` değişmedi.
- Bağlanmamış istekler boş kapanış: "Giriş yap" ve telefon ekranındaki "Devam"
  (SMS kodu ekranı henüz yok). İlgili ekranlar yazıldığında bağlanacak.
- `DeepLinkHandler` ve ekran görüntüleme telemetrisi (K-19) kapsam dışı.

**Doğrulama**
- `verify-ios.sh --app`: geçti. `swiftlint` ve `swift format lint`: `App/` temiz.

**Bilinen eksikler**
- `PhoneEntryView` sistem geri düğmesini gizlediği için kenardan kaydırarak geri dönme
  hareketi çalışmayabilir (aşağıda, Adım 15).

**Sıradaki adım:** Proje sahibinin cihaz testi; ardından SMS kodu ekranı.

---

## Adım 15 — Telefon numarası giriş ekranı ve ortak birincil buton
**Tarih:** 2026-10-13

**Ne yapıldı**
- `PrimaryButton` (`DesignSystem/Components`): `WelcomeView`'daki gizli stil ortak bileşene
  taşındı, ölçüler birebir korundu (en az 58pt yükseklik, `Typography.button`, `Radius.button`).
  Devre dışı durumu standart `.disabled(_:)` ile; arka plan `Theme.actionPrimaryDisabled`.
- `PhoneEntryView`: gezinme çubuğu (geri oku + başlık), simge rozeti, başlık, açıklama,
  ülke kodu + numara alanı, klavyenin üstünde kalan "Devam" butonu (`safeAreaInset`).
  Açılışta numara alanı odaklanır. İçerik `ScrollView` içinde (SE + xxxLarge).
- `PhoneEntryModel`: numara yalnızca rakam olarak tutulur, `(5XX) XXX XX XX` biçiminde
  gösterilir. Geçerlilik: 10 hane, ilk hane 5. Yapıştırma/otomatik doldurmada baştaki
  `+90` ve `0` atılır. `onContinue` ülke kodu dahil yalnızca rakam verir (`905537359394`).
- `PhoneCountry`: ülke kodu, bayrak, basamak sayısı, gruplama kalıbı, ilk hane kuralı.
  Bileşene dışarıdan verilir; ülke seçimi eklendiğinde liste bu tipten oluşur.
- `PhoneNumberField`, `IconBadge` bileşenleri; 7 `signup.phone.*` metni (en + tr).

**Dosyalar**
- Eklendi: `Packages/Core/Sources/DesignSystem/Components/PrimaryButton.swift`,
  `Packages/Features/Sources/AuthFeature/{PhoneEntryView,PhoneEntryModel,PhoneCountry}.swift`,
  `Packages/Features/Sources/AuthFeature/Components/{PhoneNumberField,IconBadge}.swift`
- Değişti: `Packages/Features/Sources/AuthFeature/WelcomeView.swift` (gizli stil silindi,
  `PrimaryButton` kullanıyor), `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`

**Kararlar**
- `PhoneCountry` görevde listelenmeyen ayrı bir dosya: "dosya adı = tip adı" kuralı.
  `OnsarjDomain`'e konmadı; şimdilik yalnızca giriş akışının bilgisi.
- Gezinme çubuğu `toolbar` ile (sistem çubuğu); ekran bir `NavigationStack` içinde
  gösterilmeli. Sistem geri düğmesi gizlendi ki geri dönüş `onBack` ile App katmanından geçsin.
- `IconBadge` çapı 56pt, `@ScaledMetric` ile yazı boyutuyla ölçekleniyor (simge
  `Typography.titleSmall`); büyük yazıda simge daireden taşmasın diye.
- Klavye tipi ve `textContentType` macOS'ta yok; tek bir `#if os(iOS)` koruması
  (`phoneNumberInputTraits()`) ile `swift build` döngüsü korundu.
- Numara alanı ve ülke kodu `Typography.numeric` (sabit genişlikli rakam) kullanıyor.

**Doğrulama**
- `swift build` (Core, Features): geçti. `verify-ios.sh`: tüm şemalar geçti.
- `swiftlint --strict` ve `swift format lint --strict`: ajanın dosyalarında ihlal yok.
  `SemanticColors.swift` sonunda satır sonu eksik (proje sahibinin kaydedilmemiş değişikliği).
- Biçimlendirme mantığı geçici bir betikle sınandı (kalıcı test değil): kısmi girişler,
  11. hane reddi, `+90 …` ve `0 …` yapıştırma, harf ayıklama, ilk hane kuralı — beklendiği gibi.
- Önizleme matrisi (SE / Pro Max × Large / xxxLarge × boş / dolu) kanvasta gözle kontrol edilmedi.

**Bilinen eksikler**
- `PhoneEntryModel` ve `WelcomeModel` için birim testi yok (ayrı görev).
- Sistem geri düğmesi gizli olduğu için kenardan kaydırarak geri dönme hareketi devre dışı
  kalabilir. Cihazda kontrol edilmeli; gerekirse karar verilecek.
- Ülke kodu seçimi MVP'de yok (görev gereği).

---

## Adım 14 — Karşılama ekranı: başlık, açıklama hizası, buton köşesi
**Tarih:** 2026-10-12

**Ne yapıldı** (proje sahibinin cihaz kontrolüne göre)
- Slayt başlığı `Typography.display` (34pt) → `Typography.title` (28pt). İstek ~%10
  küçültmeydi (~31pt); Dynamic Type'ta 34 ile 28 arasında kademe yok, en yakın olan seçildi.
  Harf aralığı %2 daraltmaya çıkarıldı (28pt için -0,56, `relativeTo: .title`); %1 cihazda
  yetersiz göründü.
- Açıklama metni en az 2 satırlık yer kaplıyor (`lineLimit(2...)`). Tek satıra sığan
  açıklamada da görsel ve başlık diğer slaytlarla aynı hizada kalıyor. Metin 2 satırı
  aşarsa (dar ekran, büyük yazı) kırpılmadan uzuyor.
- `Radius.button` 16 → 20pt.
- Açıklama sütunu en fazla 300pt genişliğinde (`@ScaledMetric`, yazı boyutuyla ölçekleniyor).
  Geniş ekranlarda (Pro Max) 1. slaydın açıklaması tek satıra sığıyor ve altında boş satır
  kalıyordu; artık altı açıklama da (en + tr) iki satıra bölünüyor. Metinlerin tek satır
  genişliği 15pt'de ölçüldü: 370–434pt.

**Dosyalar**
- Değişti: `Packages/Core/Sources/DesignSystem/Radius.swift`,
  `Packages/Features/Sources/AuthFeature/Components/OnboardingSlide.swift`

**Kararlar**
- Açıklamanın satırları elle bölünmedi (metne `\n` eklenmedi). Satırın nerede kırılacağı
  ekran genişliğine, dile ve yazı boyutuna bağlı; elle bölme SE ve xxxLarge'da bozulur.
  Bunun yerine her açıklamaya en az 2 satırlık yer ayrıldı.
- `Radius.button` yalnızca bu butonda kullanılıyor; token değeri güncellendi.

**Doğrulama**
- `swift build` (Core, Features): geçti. `verify-ios.sh --app`: geçti.
- `lineLimit(2...)` davranışı `ImageRenderer` ile ölçüldü: tek satırlık metin 2 satır
  yüksekliği aldı, uzun metin sınırsız uzadı.
- Lint: ajanın dosyalarında ihlal yok. `App/RootView.swift` sonunda satır sonu eksik
  (proje sahibinin dosyası).

**Bilinen eksikler**
- Cihazda gözle kontrol edilmedi. `WelcomeModel` birim testleri bekliyor.

**Sıradaki adım:** Proje sahibinin cihaz kontrolü.

---

## Adım 13 — Karşılama ekranı görsel düzeltmeleri (cihaz testi sonrası)
**Tarih:** 2026-10-12

**Ne yapıldı** (proje sahibinin iPhone 16 üzerindeki testine göre)
- Logo %10 büyütüldü: `BrandAsset.logoHeight` 32 → 35pt.
- Slayt illüstrasyonları ekranın iki kenarına dayanıyor (yatay kenar boşluğu yalnızca
  metne uygulanıyor). Dikey alan yetmezse görsel küçülmüyor, üstten/alttan kırpılıyor
  (CSS `object-fit: cover` karşılığı). Yeterli alanda doğal oranında, kırpılmadan görünüyor.
- Slayt başlığı `Typography.title` (28pt) → `Typography.display` (34pt); harf aralığı
  punto büyüklüğünün %1'i kadar daraltıldı (`@ScaledMetric`, yazı boyutuyla ölçekleniyor).
  İlk denemedeki %10 cihazda fazla sıkı göründü.
- Başlık–açıklama arası `Spacing.sm` → `Spacing.xs`.
- Birincil buton yüksekliği ~54 → 58pt. İlk denemede 64pt (%20) ve 20pt yazı denendi;
  cihazda fazla büyük göründü, yükseklik %10 azaltıldı ve yazı 17pt'ye geri alındı.
- Giriş satırı `Typography.caption` (13pt) → `Typography.secondary` (15pt).

**Dosyalar**
- Değişti: `Packages/Core/Sources/DesignSystem/BrandAsset.swift`,
  `Packages/Features/Sources/AuthFeature/WelcomeView.swift`,
  `Packages/Features/Sources/AuthFeature/Components/OnboardingSlide.swift`

**Kararlar**
- `Typography.button` önce 20pt'ye çıkarıldı, cihaz kontrolünden sonra 17pt'ye geri alındı.
  Sonuçta `Typography.swift` değişmedi.
- İllüstrasyon en-boy oranı `OnboardingSlide` içinde `private` sabit (1:1). Görseller kare
  değişirse güncellenmeli.
- Buton en küçük yüksekliği (`58`) ve başlık harf aralığı (`-0.34`, 34pt'nin %1'i) bileşene
  özel `private` sabitler (Adım 12'deki "boyut ≠ boşluk" kararı).

**Doğrulama**
- `swift build` (Core, Features): geçti.
- `verify-ios.sh --app`: geçti.
- `swiftlint --strict` ve `swift format lint --strict`: ajanın dosyalarında ihlal yok. Tek ihlal
  hâlâ `App/RootView.swift` sonunda satır sonu eksik (proje sahibinin dosyası).

**Bilinen eksikler**
- Değişiklikler cihazda ve iPhone SE + xxxLarge'da henüz gözle kontrol edilmedi.
- `WelcomeModel` birim testleri (Adım 12'den devam).

**Sıradaki adım:** Proje sahibinin cihaz kontrolü ve sonraki görsel düzeltmeler.

---

## Adım 12 — Karşılama ekranı düzeltmeleri ve macOS platform bildirimi
**Tarih:** 2026-10-12

**Ne yapıldı**
- Beş paketin `platforms` bildirimine `.macOS(.v14)` eklendi. `swift build` artık beş pakette
  de macOS'ta geçiyor; günlük geri bildirim döngüsü hızlı kalıyor.
- Otomatik ilerleme **son slaytta duruyor**, başa dönülmüyor. Son slayda bir kez
  ulaşıldıktan sonra zamanlayıcı bir daha başlamıyor; parmakla kaydırma çalışmaya devam ediyor.
- `BrandAsset.logoHeight` (32pt) eklendi; logo bu yükseklikte, genişliği en-boy oranından
  hesaplanarak gösteriliyor (önceden doğal boyutu 291×82 pt idi).
- `PageIndicator` nokta boyutları `Spacing` yerine dosyaya özel `private` sabitlerden
  geliyor (çap 8pt, aktif kapsül genişliği 24pt). Noktalar arası aralık `Spacing.sm` kaldı.
- `WelcomeModel` zamanlayıcı mantığı üç bağımsız koşulu birleştiriyor: ortam izni
  (ön plan + VoiceOver kapalı), kullanıcının kaydırması (sıfırlama), son slayda ulaşılması.

**Dosyalar**
- Değişti: `Packages/{Core,Domain,MapboxKit,Services,Features}/Package.swift` (yalnızca
  `platforms` satırı), `Packages/Core/Sources/DesignSystem/BrandAsset.swift`,
  `Packages/Features/Sources/AuthFeature/{WelcomeModel,WelcomeView}.swift`,
  `Packages/Features/Sources/AuthFeature/Components/PageIndicator.swift`

**Kararlar** (proje sahibi)
- **macOS 14 platform bildirimi:** ucuz çözüm kabul edildi. iOS'a özel API'ler
  (`UIApplication` vb.) girdikçe `swift build` yine kırılacak; o noktada `verify-ios.sh`'a
  tek paket doğrulayan bir seçenek eklenecek. `.tabViewStyle(.page)` için `#if os(iOS)`
  koruması bu yüzden yerinde kaldı (macOS'ta bu stil yok).
- **Son slaytta durma:** kullanıcı üç slaydı da görmüştür; döngü bilgi eklemeden hareket
  ekler ve `TabView` başa dönerken geriye kayarak bozuk görünür.
- **Varsayım (yanlışsa söyleyin):** son slayda ulaşıldıktan sonra kullanıcı geri kaydırsa
  da otomatik ilerleme yeniden başlamaz. Uygulama arka plandan dönünce de başlamaz.
- **Buton stili** `WelcomeView` içinde `private` kalıyor; telefon girişi ekranında ikinci
  kullanımla `DesignSystem`'e taşınacak.
- **Boyut ≠ boşluk:** bileşene özel boyutlar o bileşenin `private` sabitidir; paylaşılan
  marka öğesinin boyutu (`logoHeight`) `DesignSystem`'dedir.

**Doğrulama**
- `swift build`: Domain, Core, Services, MapboxKit, Features — hepsi geçti.
- `verify-ios.sh`: tüm şemalar geçti (uygulama dahil; `RootView` artık `WelcomeView` gösteriyor).
- `swiftlint lint --strict` ve `swift format lint --strict`: ajanın dosyalarında ihlal yok.
  Tek ihlal `App/RootView.swift` sonunda satır sonu eksik (proje sahibinin bağlama
  çalışması; ajan dokunmadı).

**Bilinen eksikler**
- `WelcomeModel` birim testi yok; ayrı görev olarak verilecek (projenin ilk testi, deseni
  kuracak): kaydırınca sıfırlama, arka planda durma, VoiceOver'da durma, son slaytta durma.
- Önizleme matrisi (CLAUDE.md 6.7) Xcode kanvasında gözle kontrol edilmedi.

**Sıradaki adım:** `WelcomeModel` birim testleri.

---

## Adım 11 — Karşılama (onboarding) ekranı
**Tarih:** 2026-10-12

**Ne yapıldı**
- `WelcomeView`: logo, üç slaytlı kaydırmalı alan (`TabView` + `.page`), sayfa göstergesi,
  tam genişlik birincil buton ve "Giriş yap" satırı. Ekran geçiş yapmaz; `onContinue` ve
  `onLogin` kapanışlarını dışarı açar (CLAUDE.md 5.3 kural 1).
- `WelcomeModel` (`@Observable`): aktif slayt ve 3 saniyelik otomatik ilerleme. Son slayttan
  sonra başa döner. Kullanıcı kaydırınca zamanlayıcı sıfırdan başlar. Uygulama ön planda
  değilken veya VoiceOver açıkken otomatik ilerleme durur.
- `PageIndicator`: aktif nokta kapsül, pasifler yuvarlak, geçiş animasyonlu. Ekran
  okuyucudan gizli (gezinme kaydırmalı alandan yapılır).
- String Catalog kuruldu: `Localizable.xcstrings`, 9 `welcome.*` anahtarı, en + tr.
  `Bundle.onsarj` erişim noktası eklendi.
- `BrandAsset.logo`: `DesignSystem` içindeki logoya erişim noktası.
- Önizleme: iPhone SE (3rd generation) ve iPhone 17 Pro Max × `Large` ve `xxxLarge`.

**Dosyalar**
- Eklendi: `Packages/Features/Sources/AuthFeature/{WelcomeView,WelcomeModel}.swift`,
  `Packages/Features/Sources/AuthFeature/Components/{OnboardingSlide,PageIndicator}.swift`,
  `Packages/Core/Sources/Localization/LocalizationBundle.swift`,
  `Packages/Core/Sources/Localization/Resources/Localizable.xcstrings`,
  `Packages/Core/Sources/DesignSystem/BrandAsset.swift`
- Değişti: `Packages/Core/Package.swift` (`defaultLocalization: "en"`; `Localization` ve
  `DesignSystem` hedeflerine `resources`), `Packages/Features/Package.swift` (`AuthFeature`
  hedefine `resources`). Görevde izin verilen satırlar dışında değişiklik yok.
- Silindi: `Packages/Features/Sources/AuthFeature/AuthFeature.swift`,
  `Packages/Core/Sources/Localization/Localization.swift` (yer tutucular, CLAUDE.md 5.6 kural 6)

**Kararlar**
- **Buton köşesi `Radius.button`** (Adım 10 kararı). Görev metni `Radius.pill` diyordu;
  proje sahibine soruldu, `Radius.button` onaylandı.
- **`.tabViewStyle(.page)` `#if os(iOS)` ile korundu** (proje sahibi onayı, `SemanticColors`
  emsali). macOS'ta bu stil yok.
- Görev metnindeki `Assets.xcassets` yerine mevcut `Media.xcassets` kullanıldı (Adım 10
  kararı; SPM katalog adına bakmaz).
- Birincil buton stili `WelcomeView.swift` içinde `private` tanımlandı. İkinci ekranda
  birincil buton gerektiğinde `DesignSystem`'e ortak bileşen olarak taşınmalı.
- Giriş satırı `ViewThatFits` ile sığmazsa alt alta diziliyor (SE + xxxLarge).
- Sayfa göstergesi nokta boyutları `Spacing.sm` (çap) ve `Spacing.xl` (aktif genişlik)
  token'larından alındı; ayrı bir boyut token'ı yok.

**Doğrulama**
- `swift build` (Core): başarılı.
- `swift build` (Features): **başarısız.** Paket yalnızca `.iOS(.v17)` bildiriyor; macOS'ta
  varsayılan dağıtım hedefi düşük olduğu için `@Observable` (macOS 14) ve `Duration`
  (macOS 13) kullanılamıyor. Kod hatası değil, platform bildirimi meselesi (açık nokta).
- `Tooling/Scripts/verify-ios.sh`: tüm şemalar geçti (uygulama + 5 paket, AuthFeature dahil).
- `swiftlint lint --strict`: yeni dosyalarda ihlal yok. Önceden var olan 2 hata:
  `Radius.swift` ve `SemanticColors.swift` sonunda satır sonu eksik.
- `swift format lint --strict`: yeni dosyalarda ihlal yok. Önceden var olan hatalar:
  aynı iki dosyada satır sonu, `Typography.swift:70` `public extension`.
- Önizleme matrisi Xcode kanvasında **gözle kontrol edilmedi** (ajan ortamında kanvas yok).

**Bilinen eksikler**
- Ekran uygulamaya bağlı değil; `RootView` hâlâ boş. `DesignSystem`, `Localization`,
  `AuthFeature` ürünlerinin uygulama hedefine Xcode arayüzünden eklenmesi gerekiyor.
- `onsarjDynamicTypeRange()` hâlâ uygulanmadı (uygulama köküne bağlanınca).
- Son slayttan ilk slayda dönüşte `TabView` aradaki slaytların üzerinden geriye kayar.
  Kesintisiz sonsuz döngü görünümü istenirse ayrı iş.
- `WelcomeModel` için birim testi yazılmadı (görev kapsamında değildi).
- Logo SVG'nin doğal boyutunda (291×82 pt) gösteriliyor; logo boyutu için token yok.

**Sıradaki adım:** Karşılama ekranını `RootView`'a bağlamak ve 6.7 matrisinde gözle kontrol.

---

## Adım 10 — Anlamsal renk token'ları ve görseller
**Tarih:** 2026-10-12

**Ne yapıldı**
- `SemanticColors.swift`: `Theme` enum'u. Yüzey, metin, eylem, marka ve sayfa göstergesi
  token'ları; her biri açık ve koyu tema değeriyle birlikte.
- `Color(light:dark:)` yardımcısı: temayı çalışma zamanında çözer, tema değişiminde
  ekranın yeniden çizilmesi gerekmez.
- `Radius.button` eklendi (16pt).
- Görseller: `DesignSystem/Resources/Media.xcassets` → `brand-logo` (açık + koyu);
  `AuthFeature/Resources/Media.xcassets` → `onboarding-charger`, `onboarding-route`,
  `onboarding-navigation`.

**Kararlar**
- **Koyu tema değerleri mekanik olarak türetildi**, gri merdiveninin tersi alınarak
  (açıkta 950 → koyuda 50). Bunlar yer tutucu değildir: kontrast oranları korunur ve
  her ekran koyu temada doğru görünür. Tasarım ekibi koyu tema paletini ayrıca
  kurguladığında yalnızca `SemanticColors.swift` güncellenir, hiçbir ekran değişmez.
  Bu, bölüm 2.3'teki "geçici kod yasağı" ile çelişmez — eksik bir şey bırakılmıyor.
- **`Color(light:dark:)` platform korumasıyla yazıldı** (`#if canImport(UIKit)`).
  Gerekçe: UIKit macOS'ta yok, koruma olmasa `swift build` tüm `Core` paketinde
  kırılırdı ve her değişiklikte dakikalar süren `verify-ios.sh` beklenirdi. macOS dalı
  dağıtılmaz, yalnızca geliştirme döngüsünü hızlı tutar.
- **Buton yarıçapı: `Radius.button` (16pt)**, kapsül değil. Adım 9'dan beri açık olan
  soru kapandı. `card` ile aynı değerde ama ayrı token — ileride bağımsız değişebilsin.
- Katalog adı `Media.xcassets` olarak bırakıldı. SPM `.xcassets` uzantılı her klasörü
  işler, ad önemli değil.

**Bilinen eksikler**
- `DesignSystem` uygulama hedefine bağlı değil; `onsarjDynamicTypeRange()` hâlâ
  kullanılmıyor. Xcode arayüzünden proje sahibi bağlayacak.
- `Package.swift` dosyalarında `resources:` bildirimi yok. Karşılama ekranı görevinde
  eklenecek (o görev için özel izin verildi).
- **Onboarding PNG'leri büyük:** @3x dosyalar ~1,4–1,6 MB. Üç görsel × iki çözünürlük
  ≈ 9 MB. İlk açılış ekranı olduğu için uygulama boyutunu ve açılış süresini etkiler.
  Çözüm: Figma'dan PDF olarak yeniden dışa aktarmak veya ImageOptim'den geçirmek.
- Durum renkleri (başarı/uyarı/hata) henüz token olarak tanımlanmadı; ihtiyaç doğunca
  eklenecek.

---

## Kayıt biçimi

Her adım şu başlıklarla yazılır: ne yapıldı, hangi dosyalar, alınan kararlar, bilinen eksikler,
sıradaki adım. En yeni kayıt en üstte olacak şekilde eklenir.

---

## Adım 9 — Tasarım sisteminin temel katmanı
**Tarih:** 2026-10-04

**Ne yapıldı**
- `ColorPalette.swift`: 7 aile, 77 renk basamağı (gray, green, red, blue, indigo,
  violet, purple), hepsi 50–950 arası.
- `Typography.swift`: Dynamic Type üzerine kurulu metin token'ları + yazı boyutu
  aralığını sınırlayan `onsarjDynamicTypeRange()`.
- `Spacing.swift`: 4pt ızgaraya oturan boşluk ölçeği, ekran kenar boşluğu,
  minimum dokunma alanı.
- `Radius.swift`: kullanım yerine göre adlandırılmış köşe yarıçapları.
- `DesignSystem.swift` yer tutucusu silindi.

**Dosyalar**
- Eklendi: `Packages/Core/Sources/DesignSystem/{ColorPalette,Typography,Spacing,Radius}.swift`
- Silindi: `Packages/Core/Sources/DesignSystem/DesignSystem.swift`
- Değişti: `CLAUDE.md` (bölüm 6.5, 6.6, 6.7)

**Renklerin kaynağı**
- Marka tarafından verilenler: `#4BBC17` (logo yeşili → green500), `#050715`
  (koyu marka rengi → gray950), `#F5F5F6` (gray100), `#E6E6EA` (gray200),
  `#C3C3CD` (gray300).
- Gray ve green ölçekleri bu çapalardan OKLCH uzayında türetildi; basamaklar
  algısal olarak eşit aralıklı.
- Red, blue, indigo, violet, purple **Tailwind v4'ün resmi OKLCH tanımlarından**
  çevrildi. Dikkat: v4'te değerler v3'ten farklı (örn. `red500` artık `#FB2C36`).

**Kararlar**
- **İki katmanlı renk sistemi (CLAUDE.md 6.5).** Ham palet + anlamsal token'lar.
  Ham palet `public` bırakıldı; başlangıçta `internal` yapılıp erişimin derleyiciyle
  engellenmesi önerildi ancak tasarımı tek kişi yönettiği için gereksiz sürtünme
  yaratacağı gerekçesiyle reddedildi.
- **Tipografi Dynamic Type üzerine kuruldu.** `Font.system(size:)` kullanılmıyor.
  Desteklenen aralık `xSmall`–`xxxLarge`; erişilebilirlik kademeleri kapsam dışı.
- **Test matrisi (CLAUDE.md 6.7):** her ekran Large ve xxxLarge yazı boyutlarında,
  iPhone SE ve Pro Max'te kontrol edilir.
- Değişen sayılar için sabit genişlikli rakam token'ları (`numeric`). Navigasyonda
  sayı güncellenirken metnin yatayda zıplamasını önlüyor.
- Özel yazı tipi yok, sistem yazı tipi kullanılıyor.

**Doğrulama**
- `swift build` (Core paketi) hatasız.
- `swiftlint lint --strict` ve `swift format lint --strict` temiz.

**Bilinen eksikler**
- **Anlamsal renk token'ları ve koyu tema yok.** İlk ekran yazılırken tanımlanacak.
- `onsarjDynamicTypeRange()` tanımlandı ama hiçbir yere bağlanmadı. `DesignSystem`
  henüz uygulama hedefine bağlı değil; ilk ekranda `App/OnsarjApp.swift` içinde
  kök görünüme uygulanacak.
- Buton köşe yarıçapı belirsiz: paylaşılan iki tasarımda farklı görünüyor
  (`Radius.pill` mi `Radius.field` mi). İlk butonda netleşecek.
- Yeşilin 700–950 tonları sRGB sınırına dayandı; koyu zeminde fazla parlak
  görünürse yumuşatılacak.

**Sıradaki adım:** İlk ekran + anlamsal renk token'ları + koyu tema.

---

## Adım 8 — CI kurulumu
**Tarih:** 2026-10-04

**Ne yapıldı**
- **GitHub Actions** (`.github/workflows/lint.yml`): SwiftLint ve swift-format,
  Linux makinelerinde. İki iş de yeşil.
- **Xcode Cloud** "Build and Test" akışı: Branch Changes (main), Pull Request Changes
  (herhangi bir daldan main'e), Manual Start. Eylemler: Build - iOS, Test - iOS.
  Post-Actions boş.
- Paylaşılan Xcode şeması ve Xcode Cloud manifest dosyası depoya eklendi.

**Dosyalar**
- Eklendi: `.github/workflows/lint.yml`,
  `Onsarj.xcodeproj/xcshareddata/xcschemes/Onsarj.xcscheme`,
  `Onsarj.xcodeproj/xcshareddata/xcodecloud/manifest.json`

**Yaşanan sorunlar ve çözümleri**
- GitHub hesabında faturalandırma kilidi vardı, işler hiç başlamadı. Ödeme çözülünce
  düzeldi. Free plan ayda 2.000 Linux dakikası veriyor; lint işlerimiz ~1 dakika sürüyor.
- `swift format --strict` ilk çalıştırmada `Packages/Domain/Package.swift` içindeki
  gereksiz virgülü yakaladı. `swift format --in-place` ile düzeltildi.
- **Şema `xcuserdata` içindeydi**, yani depoyu klonlayan kimse göremezdi. Sebep:
  "Autocreate schemes" açık olduğu için Xcode şemayı diske yazmıyordu. Edit Scheme
  açılıp kapatılınca dosya oluştu ve `xcshareddata`'ya alındı.
- `actions/checkout@v4` Node.js 20 uyarısı verdi → `v5`'e yükseltildi.
  `ubuntu-latest` 19 Ekim 2026'da Ubuntu 26'ya taşınacağı için `ubuntu-24.04`'e sabitlendi.

**Bilinen eksikler**
- TestFlight dağıtımı yok. Archive eylemi ve Post-Action, kod imzalama ve CarPlay
  yetkisiyle (K-01) birlikte kurulacak.
- Belge değişikliklerinde (`.md`) derleme atlanmıyor. Xcode Cloud saatlerinden
  tasarruf için "Custom Conditions" ile `.md` hariç tutulabilir.
- Xcode Cloud, Xcode 27 kullanıyor. Yerel sürümle ayrışırsa sabitlemek gerekebilir.

---

## Adım 7 — Kod kalitesi araçları
**Tarih:** 2026-10-04

**Ne yapıldı**
- `.swiftlint.yml`: kural denetimi. Uzunluk sınırları CLAUDE.md'den alındı
  (tip 400, fonksiyon 40 satır). `force_unwrapping`, `force_cast`, `force_try`
  ve `todo` hata seviyesinde.
- Üç özel SwiftLint kuralı CLAUDE.md kurallarını denetliyor: `no_print`,
  `no_mapbox_outside_mapboxkit`, `no_hardcoded_hex_color`.
- `.swift-format`: biçimlendirme. 120 karakter satır, 4 boşluk girinti.
- `CODEOWNERS`: modül sahiplikleri. `Package.swift` dosyaları ayrıca işaretlendi —
  oradaki her değişiklik mimari karardır.
- `Tooling/Scripts/verify-ios.sh`: uygulama şemasını ve beş paketi iOS hedefi için
  `xcodebuild` ile derler. Paket şema adlarını çalışma anında keşfeder.

**Kararlar**
- **İş bölümü:** biçimlendirme swift-format'ın, kurallar SwiftLint'in işi.
  SwiftLint'in biçimlendirme kuralları kapatıldı; ikisi birden açık olsa birbirinin
  çıktısını bozar.
- **SwiftLint derleme aşamasına eklenmedi.** Her derlemeyi yavaşlatır ve açık olan
  User Script Sandboxing ayarıyla çakışır. Betikle ve CI'da çalışıyor.
- swift-format'ta `NeverForceUnwrap` ve benzerleri kapatıldı; SwiftLint zaten
  hata seviyesinde yakalıyor, ikisi birden açık olsa çift uyarı çıkar.

**Doğrulama**
- `swiftlint lint` ve `swift format lint` temiz.
- `verify-ios.sh` tüm paketleri derledi, hepsi geçti.

---

## Adım 6 — Paketlerin Xcode projesine bağlanması
**Tarih:** 2026-10-04

**Ne yapıldı**
- Beş yerel paket Xcode projesine eklendi (File → Add Package Dependencies → **Add Local**).
  Ekleme sırası bağımlılık yönünü izledi: Domain, Core, MapboxKit, Services, Features.
- Uygulama hedefine yalnızca `OnsarjCore` ve `OnsarjDomain` ürünleri bağlandı.
- Şablon artığı `ContentView.swift` silindi, yerine `App/RootView.swift` yazıldı.
  Gömülü "Hello, world!" metni ve `#Preview` bloğu kaldırıldı.
- `App/OnsarjApp.swift` içindeki çağrı `RootView()` olarak güncellendi.

**Dosyalar**
- Eklendi: `App/RootView.swift`
- Silindi: `App/ContentView.swift`
- Değişti: `App/OnsarjApp.swift`, `Onsarj.xcodeproj/project.pbxproj`

**Kurallar ve kararlar**
- **Bağlama kuralı:** Bir paket ürünü uygulama hedefine, ancak `App/` içindeki bir dosya onu
  gerçekten import ettiğinde bağlanır. 30 ürünü birden bağlamak kullanılmayan bağımlılıklar
  yaratır ve derleme grafiğini şişirir.
- **K-18 genişletildi:** Günlük akış VS Code + Xcode önizleme kanvası. Hot reload aracı
  (InjectionNext, HotSwiftUI) kullanılmayacak; her SwiftUI görünümüne geliştirme aracına özel
  satır eklemeyi gerektiriyor ve bu bölüm 2.3 ile çatışıyor.
- **CLAUDE.md bölüm 2.6 eklendi:** Ajanlara iş devretme kuralları. Ajanların ne okuyacağı,
  neye dokunmayacağı, hangi durumlarda durup soracağı ve `PROGRESS.md` kaydının zorunlu alanları.

**Doğrulama**
- Command+B hatasız derledi; Command+R ile simülatörde boş ekran açıldı.
- `git status --short` yalnızca beklenen dosyaları gösterdi; `Packages/` altında
  istenmeyen değişiklik yok.

**Bilinen eksikler**
- SwiftUI önizlemesi "Cannot use previews in this file" uyarısı verdi. İlk gerçek ekranda
  tekrar bakılacak; `SWIFT_COMPILATION_MODE = incremental` ayarıyla ilgili olabilir.
- `verify-ios.sh` henüz yazılmadı.

**Sıradaki adım:** Kod kalitesi araçları — `.swiftlint.yml`, `.swift-format`, `CODEOWNERS`,
`Tooling/Scripts/verify-ios.sh`.

---

## Adım 5 — Git deposu ve GitHub'a ilk yükleme
**Tarih:** 2026-10-03

**Ne yapıldı**
- `git init -b main` ile depo başlatıldı.
- `.gitignore`'un çalıştığı doğrulandı: `DerivedData`, `xcuserdata`, `.build/`,
  `Secrets.xcconfig` ve `.DS_Store` izlenmiyor.
- İlk commit atıldı ve `github.com/MehmetAkan/onsarj-ios` deposuna gönderildi.

**Bilinen eksikler**
- `.swiftlint.yml`, `.swift-format` ve `CODEOWNERS` henüz yok; ikinci commit'te gelecek.
- Kurallar yürürlükte olmadan yazılan kod olmaması için bu adım öne alınmalı.

---

## Adım 4 — Swift Package iskeleti
**Tarih:** 2026-10-03

**Ne yapıldı**
- 5 yerel Swift Package ve 30 modül oluşturuldu: `Core` (9), `Domain` (1),
  `MapboxKit` (4), `Services` (10), `Features` (13).
- Bağımlılık grafiği CLAUDE.md bölüm 5.3'teki kurallara göre kuruldu.
- Her pakette bir test hedefi oluşturuldu (modül başına değil).
- Beş paket de `swift build` ile hatasız derlendi.

**Doğrulanan mimari sınırlar**
- `Features` paketi `Services` paketine bağlı değil — özellikler servisleri yalnızca
  `OnsarjDomain` protokolleri üzerinden tanıyor.
- Hiçbir özellik hedefi başka bir özellik hedefine bağlı değil.
- `Core`, `Domain`'i bilmiyor.
- `LiveActivityModels` sıfır bağımlılıkta; widget eklentisi yalnızca onu çekecek.
- Hiçbir `Package.swift` dosyasında dış bağımlılık yok (Mapbox dahil).

**Alınan kararlar**
- **K-18 düzeltildi:** `swift build` ana makine için derliyor, `.iOS(.v17)` orada sınanmıyor.
  UIKit/CarPlay/ActivityKit/Mapbox kullanan modüllerin doğrulaması `xcodebuild` ile yapılacak,
  komut `Tooling/Scripts/verify-ios.sh` içine sarılacak.
- **K-19:** `Telemetry` yalnızca protokol barındıracak. SDK ayrı bir `TelemetryAdapters`
  hedefine girecek. Telemetry bağımlılığı tüm servislere ve `Networking`'e eklendi;
  özelliklere eklenmedi (ekran olayları `AppRouter`'dan tek noktadan kaydedilecek).
- Boş modül yer tutucuları yalnızca yorum satırı içeriyor. Modül adıyla aynı adda boş tip
  tanımlanmıyor (ad çakışması ve nitelikli ad karışıklığı yaratıyordu).
- `CarPlayFeature`, `NavigationEngine`'e **açıkça** bağlandı. Geçişli (transitive) import'a
  güvenilmiyor; `NavigationFeature` ile tutarlı olması için.

**Bilinen eksikler**
- Paketler Xcode projesine bağlı değil; uygulama hedefi hiçbirini görmüyor.
- `verify-ios.sh` henüz yazılmadı.
- Tüm modüller boş.

---

## Adım 3 — Derleme ayarlarının xcconfig'e taşınması
**Tarih:** 2026-10-03

**Ne yapıldı**
- `Config/` klasörü ve `Base`, `Debug`, `Release` xcconfig dosyaları oluşturuldu.
- Proje düzeyinde Debug ve Release yapılandırmalarına atandı (hedefler `None` kaldı,
  projeden miras alıyorlar).
- Hedef ve proje düzeyindeki ezen değerler temizlendi: `iOS Deployment Target`,
  `Targeted Device Families`, `Swift Language Version`, `Marketing Version`,
  `Current Project Version`.
- Üç hedefin de (`Onsarj`, `OnsarjTests`, `OnsarjUITests`) Resolved değerleri doğrulandı:
  Swift 6.0, iOS 17.0, yalnızca iPhone.
- `Assets.xcassets` `App/Resources/` altına taşındı.
- Şablon artığı `ContentView.swift` → `RootView.swift` oldu, gömülü "Hello, world!" metni kaldırıldı.

**Alınan kararlar**
- **K-20:** `Staging.xcconfig` ertelendi. Backend ortam adresleri belli olmadan (K-10)
  oluşturmak uydurma değer yazmak olurdu.
- `PRODUCT_BUNDLE_IDENTIFIER` bilerek hedef düzeyinde bırakıldı; uygulama, widget ve test
  hedefleri farklı kimlikler taşıyacak.

**Bilinen eksikler**
- Hedefe özel xcconfig dosyaları (`App.xcconfig`, `Tests.xcconfig`) yok. Hedef düzeyi
  ezmeleri tekrar ederse Widgets hedefiyle birlikte kurulacak.
- `RootView` boş ekran gösteriyor; `AppRouter` ve ilk özellikler gelince dolacak.

---

## Adım 2 — Kök dosyaları
**Tarih:** 2026-10-03

**Ne yapıldı**
- `.gitignore`, `.gitattributes`, `README.md` ve `CLAUDE.md` depo köküne eklendi.
- Xcode şeması paylaşıma açıldı (Manage Schemes → Shared). CI'ın şemayı görebilmesi için şart.

**Tasarım notları**
- `Package.resolved` bilerek yok sayılmadı; ekip ve CI aynı bağımlılık sürümlerini derlemeli.
- `project.pbxproj` için otomatik birleştirme (merge=union) kullanılmadı. Sessizce bozulmuş
  proje dosyası yerine görünür çakışma tercih edildi.

---

## Adım 1 — Xcode projesinin oluşturulması
**Tarih:** 2026-10-03

**Ne yapıldı**
- Xcode'da `Onsarj` adıyla iOS App projesi oluşturuldu.
- Bundle identifier: `com.onsarj.Onsarj` — **bir daha değişmeyecek** (CarPlay yetkisi,
  APNs anahtarı ve App Store Connect kaydı buna bağlanacak).
- Test sistemi: Swift Testing + XCTest UI Tests. Storage: None (K-06 açık olduğu için).
- Kaynak klasörü Xcode içinden `App` olarak yeniden adlandırıldı.
- Supported Destinations yalnızca iPhone bırakıldı (K-05).
- Depo kök klasörü `onsarj-ios` olarak adlandırıldı.

**Yaşanan sorun ve çözümü**
- İlk denemede klasörler Finder'dan yeniden adlandırıldı; sonuç: grup yanlış klasöre bağlandı,
  `Location` **Absolute Path** oldu ve "Recovered References" oluştu. Mutlak yol, ekip
  arkadaşlarının ve CI'ın projesini açamaması demekti.
- Proje silinip yeniden oluşturuldu. **Doğru yöntem:** klasör Finder'dan değil, Xcode'un
  Project Navigator'ı içinden yeniden adlandırılır; Xcode diskte de adını değiştirir ve
  referanslar bozulmaz.

---

## Adım 0 — Kararlar ve çalışma kuralları
**Tarih:** 2026-09

**Ne yapıldı**
- `CLAUDE.md` yazıldı: çalışma ilkeleri, sabit kararlar, mimari kurallar, dosya yapısı,
  kod standartları, güvenlik ve karar defteri.
- Modül haritası ve bağımlılık kuralları belirlendi.
- Kesinleşen kararlar: K-01 (CarPlay MVP'de), K-02 (yer verisi Mapbox), K-03 (çevrimdışı
  dayanıklılık), K-04 (ödeme kapsam dışı), K-05 (iOS 17, iPhone), K-07 (Xcode Cloud +
  GitHub Actions), K-08 (MVP ücretsiz), K-09 (doğrudan APNs), K-17 (`.xcodeproj` depoda),
  K-18 (VS Code + Xcode).

---

## Açık kalemler

**Bekleyen kararlar:** K-06 (SwiftData/GRDB), K-10 (OpenAPI sözleşmesi), K-11 (canlı veri
kanalı), K-12/K-13 (çökme takibi ve analitik), K-14 (özellik bayrakları), K-15 (tasarım
token'ları), K-16 (çeviri kaynağı). Ayrıntı: CLAUDE.md bölüm 9.2.

**Acil iş:** Apple CarPlay yetki (entitlement) başvurusu. Yanıt haftalar sürebiliyor ve
yetki olmadan CarPlay simülatörde bile test edilemiyor.

**Yol haritası**
1. Paketlerin Xcode projesine bağlanması
2. Kod kalitesi araçları: `.swiftlint.yml`, `.swift-format`, `CODEOWNERS`, `verify-ios.sh`
3. CI kurulumu: Xcode Cloud akışı + GitHub Actions lint
4. Mapbox entegrasyonu ve `Secrets.xcconfig`
5. İlk sprint doğrulamaları (CLAUDE.md bölüm 10)