# ADR-0001 — Haritada dokunulan yerin ayrıntıları: Google Places UI Kit

- **Tarih:** 2026-12-22
- **Durum:** Yerini başka karara bıraktı (2026-12-23). Kabul edildi (proje sahibi, 2026-12-22), commit edilmeden
  geri alındı: ayrıntı artık backend'den gelir (`GET /places/details`, sözleşme 1.5.0; PROGRESS Adım 120). Kod
  `git stash` içinde (`google-ayrim-gecici`) yedekte.
- **İlgili kararlar:** K-02 (yer verisi Mapbox; Google Places UI Kit kapsam dışıydı), K-26, K-29

## Neden geri alındı

Ürün sahibi uygulamanın Google'a ya da başka bir yer sağlayıcısına doğrudan bağlanmasını istemedi (B-32). Backend
1.5.0'da `GET /places/details` ucunu verdi: veri Mapbox'tan, eksikler OpenStreetMap'ten, fotoğraf yoksa Wikimedia
Commons'tan gelir. Google Places içeriği Mapbox haritasıyla birlikte kullanılamadığı için backend Google'ı seçmedi.
Aşağıdaki metin kararın o günkü halidir.

## Bağlam

Proje sahibi haritada bir yere (hastane, müze, AVM…) dokununca o yerin fotoğraflarını, puanını, yorumlarını ve
bilgilerini görmek istedi. Mapbox bu içeriği vermez. K-02, Google Places UI Kit'i kapsam dışı sayıyordu.

## Karar

1. Yer ayrıntıları istemcide **Google Places UI Kit** ile gösterilir (iOS SDK `ios-places-sdk` 11.4.1,
   `GooglePlacesSwift`). Backend'den geçmez.
2. SDK yalnızca `Packages/GooglePlacesKit` paketinin `PlaceDetailsKit` hedefinde import edilir (SwiftLint
   `no_googleplaces_outside_adapter`). Özellikler Google'ı bilmez: `PlaceDetailFeature` ayrıntı bölümünü
   uygulama katmanından bir görünüm olarak alır.
3. **Eşleşme doğrulanmadan Google içeriği gösterilmez** (proje sahibinin kararı). Arama Mapbox'taki yerin adıyla
   yapılır (UI Kit `PlaceSearchView`, en çok 3 aday). Dokunulan noktaya 100 m içinde **tek** aday varsa kart
   gösterilir. Aksi halde Google içeriği de düğmesi de görünmez; kart yalnızca adı ve "Yol tarifi al"ı gösterir.
4. Kota dolması, ağ hatası ve diğer Google hataları bölümü sessizce gizler; kullanıcıya hata gösterilmez.
5. Google içeriği saklanmaz, yalnızca o an gösterilir. Kaynak gösterimi Google'ın bileşenindedir ve değiştirilmez.
6. Google bölümü CarPlay'de gösterilmez ve sesli okunmaz.

## Gerekçe

- **Şartlar:** Google Maps Platform Service Specific Terms 16.1, Places UI Kit'in Google dışı bir haritayla
  kullanılmasına izin verir ve bu madde "Google dışı haritayla kullanılamaz" kuralının önüne geçer. Ham Places API
  içeriği ise Google dışı haritayla kullanılamaz (15.2). Bu yüzden ad ve tür karşılaştırması yapılamaz: UI Kit
  arama sonucu geri çağrıya yalnızca yer kimliği ve konum verir.
- **Deneme (Türkiye'den 26 nokta):** Yalnızca koordinatla eşleştirme zayıf çıktı (7 noktada 1 doğru); en yakın
  otobüs durağı, dükkân ya da adres geliyordu. Ad ve konumla arama yaklaşık 20/26 doğru buldu. Yanlış adaylar
  (muayenehane, fizik tedavi, otel) 100 m kuralıyla eleniyor.
- **Alternatifler:** Apple yer kartı (fotoğraf/yorum ve Mapbox ile kullanım doğrulanamadı), Mapbox'ın yer
  ayrıntıları (önizlemede, yorum yok), Foursquare (ücretsiz kota yok, Türkiye içeriği denenmedi), "Google Maps'te
  aç" düğmesi (proje sahibi istemedi).

## Sonuçlar

- **Maliyet:** UI Kit bileşen her oluşturulduğunda ücretlenir. Dokunuş başına bir arama ve eşleşme varsa bir ayrıntı
  kartı açılır. "Places UI Kit Query": ayda 10.000 ücretsiz, sonra 1.000 sorgu 1 $. Bileşenin yeniden
  oluşturulmaması için istek `@State`'te tutulur ve arama bileşeni ilk sonuçta kaldırılır (testli).
- **Kota:** Google Cloud'da günlük sorgu sınırı konur (proje sahibi).
- **Anahtar:** `GOOGLE_PLACES_API_KEY` (`Secrets.xcconfig`, Info.plist). Anahtar iOS uygulaması
  (`com.onsarj.Onsarj`) ve yalnızca Places API (New) ile kısıtlıdır. Boşsa Google bölümü hiç kurulmaz. CI'da
  isteğe bağlıdır.
- **Uygulama boyutu:** SDK ikili çerçeve olarak gelir; Release boyutuna etkisi ilk TestFlight derlemesinde ölçülür.

## Açık noktalar

- Sürüş sırasında Google içeriğinin gösterilmesinin Google şartlarına uygunluğu (3.2.3) yazılı olarak sorulacak.
- Mapbox şartlarının POI adı ve koordinatının Google'a gönderilmesine izin verdiği doğrulanacak.
- 100 m eşiği gerçek Mapbox POI koordinatlarıyla ayarlanacak.
- K-02'nin güncel metni proje sahibince karar defterine yazılacak.
