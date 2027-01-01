# Yer araması

**Durum:** Bağlı (Adım 65, API-5; K-29 ek notu). Sözleşme: `GET /places/suggest`, `GET /places/retrieve/{id}`, şema
`Place` ([onsarj-api.json](onsarj-api.json)); haritada iğneyle seçilen noktanın adresi için `GET /places/reverse`
(Adım 91). İstemci: `PlaceSearching` (Domain), `RemotePlaceSearch`, `PlaceDTO`,
`PlaceMapper` (`Packages/Services/Sources/PlaceService`). Debug'da `-onsarjBackend fixture` ile `FixturePlaceBackend`.
İstemcinin doğrudan Mapbox Search Box'a bağlandığı kod kaldırıldı; tahmini rota (K-28) değişmedi.

## İstekler

| İstek | Parametreler | Yanıt |
|---|---|---|
| `GET /places/suggest` | `q` (2–200), `session_token` (uuid), konum biliniyorsa `longitude`, `latitude` | `200 { places: [Place] }`, koordinatsız |
| `GET /places/retrieve/{id}` | `session_token` | `200 Place`, koordinatlı |
| `GET /places/reverse` | `longitude`, `latitude` (oturum belirteci yok) | `200 Place`: koordinata en yakın adres |

Dil `Accept-Language` ile gider; ikisi de oturumun token'ıyla.

- **Oturum belirteci** istemcide üretilir (UUID): arama sayfası açılınca yenisi; o sayfadaki bütün öneriler ve seçimi
  bitiren `retrieve` aynı belirteci gönderir; başarılı `retrieve`'den sonra yenilenir.
- **Sorgu:** 300 ms beklenir. 2 karakterden kısa sorguda (boşluklar sayılmaz) istek atılmaz, sayfa başlangıç
  halindedir.
- **Eşleme:** kimliği veya adı boş öneri atlanır; satır "ad, adres" (adres boşsa yalnızca ad); `distance_m` km'ye
  çevrilir. Çözülen yerde koordinat yoksa "bulunamadı" sayılır.
- **Hatalar:** `429` ve `503` listede "Arama şu an kullanılamıyor" ve "Tekrar dene"; `Retry-After` süresince istek
  atılmaz. `422` ve bağlantı yokken liste sessizce boş kalır. Seçimde hata olursa satırdaki gösterge kalkar ve kısa
  bir uyarı ("Yer alınamadı") çıkar.
- **Saklama:** sonuçlar cihazda kalıcı saklanmaz; yerler arama geçmişine yazılmaz (geçmişte yalnızca istasyonlar).
- **Ters geocoding** (`PlaceSearching.address(at:)`): kayıt kipinde "Haritada seç" ekranında harita durunca
  400 ms beklenip istenir. Yanıttan yalnızca ad ve adres alınır; kaydedilen koordinat kullanıcının iğnesidir. Adsız
  yanıt ya da `404` "bulunamadı" sayılır; bulunamazsa veya istek başarısızsa (bağlantı yok dahil) nokta "Seçilen
  konum" adıyla, adressiz kaydedilebilir. Sonuç saklanmaz; kayıtlı yer kullanıcının kendi kaydıdır.
- Kategoriler aşağıda (Adım 134).

## Yakındaki yerler: `GET /places/categories/{category}` (Adım 134)

**Durum:** Bağlı. Ana sayfadaki kategori çipleri (Restoranlar, Kafeler, Camiler, Market, Eczane, ATM, Otel) bu isteği
atar. İstemci: `PlaceCategorySearching` (Domain), `RemotePlaceSearch.places(in:near:)`, `PlaceMapper.nearby`, model
`NearbyPlace`; ekran `CategoryPlacesView` (`PlaceDetailFeature`).

| Sorgu | Değer |
|---|---|
| `longitude`, `latitude` | Kullanıcının konumu; konum yoksa haritanın ortası |
| `limit` | 25 |

- **Eşleme:** kimliği, adı veya geçerli koordinatı olmayan yer atlanır; `distance_m` km'ye çevrilir; liste mesafeye
  göre sıralanır, mesafesizler sonda. Satır: ad, adres, mesafe ("850 m", "1,2 km", "14 km").
- **Durumlar:** boş liste "Yakında bu türde yer bulunamadı."; hata "Yerler yüklenemedi." ve "Tekrar dene"; bağlantı
  yokken ayrı metin.
  `401` oturum katmanına bırakılır.
- Satıra dokununca yer kartı (`/places/details`) açılır.
- **Saklama:** sonuçlar cihazda kalıcı saklanmaz (K-29).
- **1.7.0:** `PlaceCategory`'ye `fuel` eklendi (Mapbox `gas_station`) ve `Place.brand` geldi (öneride hep `null`).
  Adım 159'dan beri Domain'deki `PlaceCategory`'de `fuel` var: arama ekranındaki "Akaryakıt" kutucuğu
  `GET /places/categories/fuel` ile arar (önceden metin aramasıydı). Ana sayfadaki kategori şeridinde akaryakıt yok.
  `Place.brand` henüz okunmuyor.

## Rotada yer araması: `GET /journeys/{id}/places-ahead` (Adım 165)

- Navigasyonda yer türüne dokununca (`RoutePlaceSearch`) önce bu uç sorulur: `category`, aracın konumu
  (`longitude`, `latitude`) ve `limit=25`; `max_distance_km` (100) ve `max_detour_min` (5) varsayılanda bırakılır.
  `q` (marka/ad) gönderilmiyor: navigasyonda yazılan arama yer kartı açar, rotada arama yalnızca türle yapılır.
- Sonuçlar sunucunun sırasıyla (`distance_along_route_m`) haritada gösterilir; `route_offset_m` 300 m'ye kadar olan
  "rotanın üzerinde" sayılır ve öne çıkar, diğerleri soluk. `brand` ve `category` okunur, kullanılmaz.
- `route_basis.plan_id` navigasyonun izlediği plandan (`Journey.activePlanID`) farklıysa bir kez yeniden sorulur;
  yine tutmazsa aşağıdaki yedek aramaya geçilir. `searched_until_m` kullanılmıyor.
- **Yedek:** bağlantı yoksa, `409 off_route`, `409 plan_unavailable`, `404` ya da başka bir hata gelirse eski yol
  kullanılır: aracın 2 km önündeki noktanın çevresinde `GET /places/categories/{category}`, sonuçlar cihazdaki rotaya
  göre süzülür. Konum bilinmiyorsa doğrudan yedeğe geçilir. Kullanıcı farkı görmez.
- Hata eşlemesi (`RemotePlacesAhead`): `409 off_route` → `PlacesAheadError.offRoute`, `409 plan_unavailable` →
  `planUnavailable`, `404` → `journeyEnded`; diğerleri `PlaceSearchError` (yer aramasıyla aynı).
- Fixture (`FixturePlacesAhead`): rotanın çizgisini bilmez; örnek yerler konumun çevresinde, rota mesafesi kuş
  uçuşunun 1,2 katı, rotaya uzaklık 40 / 160 / 900 m; `plan_id` yolculuğun etkin planı. Bilinmeyen yolculuk `404`.
- **Saklama:** sonuçlar cihazda kalıcı saklanmaz (K-29).

## Fixture

`FixturePlaceBackend` sözleşmedeki doğrulamayı uygular (`q` 2–200, `session_token` uuid → aksi `422`), adı veya adresi
sorguyu içeren birkaç örnek yer döner (Gaziantep, Karaman, Ankara, İzmir, Raw Coffe), bilinmeyen kimlikte `404`.
Kategori isteğinde istenen noktanın çevresinde her kategori için üç örnek yer döner (eczane boş liste: boş durum
denemesi için); geçersiz kategori veya koordinatta `422`.
Ters geocoding 25 km içindeki en yakın örnek adresi (Antalya'da üç mahalle ve yukarıdaki yerler) döner; yakında adres
yoksa `404`, koordinat sınır dışıysa `422`.

## Haritada dokunulan yerin ayrıntısı (`GET /places/details`, 1.5.0)

**Durum:** Bağlı (Adım 120). İstemci `RemotePlaceDetails` (`PlaceDetailsProviding`), kart `PlaceDetailsSection`
(`PlaceDetailFeature`). Google Places UI Kit kaldırıldı (ADR-0001 geri alındı).

| İstek | Parametreler | Yanıt |
|---|---|---|
| `GET /places/details` | `longitude`, `latitude`, `name` (en çok 200 karakter); `mapbox_id` gönderilmiyor (harita simgesi vermiyor) | `200 PlaceDetails`; eşleşme yoksa `404`, sağlayıcı yoksa `503` |

- **Eşleştirme sunucudadır ve katıdır:** 100 m içinde aynı adlı **tek** yer. Yoksa `404`; kart kısa kalır.
- **Kart davranışı:** dokununca kısa açılır, adın yanında gösterge döner. Bilgi gelince orta kademeye büyür. `404`,
  hata, bağlantı yok ya da gösterilecek bilgi yoksa kısa kalır; kullanıcıya hata gösterilmez.
- **Gösterilenler:** fotoğraflar (yatay şerit, altında yazar ve lisans), ortalama puan, sunucunun "şu an açık" bilgisi
  ve haftalık saatler (çözümlenemediyse ham metin, altta saatlerin kaynağı), adres, telefon (`tel:`), web sitesi.
  `attributions` her zaman en altta görünür (lisans şartı).
- **Gösterilmeyenler:** yorumlar (`reviews` hep `[]`) ve oy sayısı (`rating.count` hep `null`); `category`.
- **Eşleme** (`PlaceDetailsMapper`): adsız yanıt geçersiz. http/https olmayan web sitesi, https olmayan ya da atıfsız
  fotoğraf, çözümlenemeyen saat aralığı atlanır; bilinmeyen gün varsa haftalık liste kullanılmaz. 0–5 dışı puan yok
  sayılır.
- **Fotoğraf:** `AsyncImage` ile doğrudan yüklenir; yüklenemeyen fotoğraf şeritten sessizce çıkar.
- **Saklama:** yanıt cihazda saklanmaz, önbelleğe alınmaz; yer her açıldığında yeniden istenir.
- **Navigasyondaki yer kartı** (`PlaceActionCard`) değişmedi: orada yalnızca ad ve adres var.

**Fixture** (`FixturePlaceDetails`): "Anıtkabir" (39.9255, 32.8369; fotoğraf, puan, haftalık saat, telefon, web
sitesi) ve "Ankara Bilkent Şehir Hastanesi" (yalnızca OSM, 24 saat). Ad aynı (büyük-küçük harf ve aksan duyarsız) ve
100 m içindeyse döner, aksi halde `404`. Fotoğraf adresi `.invalid` alan adında: yüklenemez ve gizlenir.

