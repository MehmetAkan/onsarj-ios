# Şarj istasyonları (harita, yakındakiler, detay)

Yetkili kaynak sözleşmedir: `Docs/Backend/onsarj-api.json` (K-10). Bu belge iOS'un sözleşmeyi nasıl kullandığını
anlatır. API-4'ten (2026-12-13) önceki öneri biçimi (`GET /stations?bbox=`, camelCase alanlar, `availability`,
`network` nesnesi, çalışma saatleri, tarifeler, olanaklar, fotoğraf, istasyon adıyla arama) kaldırıldı.

İstemci:
- Domain: `StationRepository`, `Station`, `StationMapContent`, `StationCluster`, `StationListItem`, `StationQuery`,
  `StationDetail`, `StationUnit`, `StationAccess`, `ConnectorGroup`.
- `Packages/Services/Sources/StationService`: `RemoteStationRepository`, `StationRequests`, DTO'lar
  (`StationSummaryDTO`, `StationMapDTO`, `StationDetailDTO`, `EvseDTO`, `ConnectorDTO`, `RatingSummaryDTO`) ve
  eşleyiciler (`StationSummaryMapper`, `StationDetailMapper`).
- Ekranlar: ana harita (`HomeMapFeature/StationFeed`, `MapEngine/StationLayer`), yakındaki istasyonlar ve istasyon
  detayı (`StationDetailFeature`), aramadaki istasyon geçmişi (`SearchFeature`).
- Plan yanıtındaki durak istasyonu hâlâ eski önerinin biçimindedir (`StationDTO` hedefi, `RoutePlanningService`);
  plan backend'e bağlanınca (API-6) silinir.

## Uç noktalar

| Yöntem | Yol | Token | Yanıt | iOS |
|---|---|---|---|---|
| `GET` | `/stations/map` | yok | `200 StationMap` | Ana harita: pinler ve kümeler |
| `GET` | `/stations/nearby` | yok | `200 {stations: [StationSummary]}` | Yakındaki istasyonlar listesi |
| `GET` | `/stations/{id}` | var | `200 StationDetail`, `404` | İstasyon detayı; aramadaki geçmiş kaydının çözülmesi |

İstasyon adıyla arama uç noktası yok: arama sayfası yazarken yalnızca yer önerisi gösterir (`api-inceleme.md` 2.2).

### Harita: `GET /stations/map`

| Sorgu | Değer |
|---|---|
| `bbox` | `batı,güney,doğu,kuzey` (WGS 84); görünen bölgenin 1,5 katı |
| `zoom` | Kameranın yakınlaşması; 0–22 arasına sıkıştırılır, en çok iki ondalık |

- Kamera durduktan 300 ms sonra istenir; yeni durma önceki isteği iptal eder.
- Yakınlaşma 5'in altındaysa istek atılmaz, eldeki görünüm kalır (Türkiye ekrana ~5,5'te sığar; daha uzakta kümeler
  tek lekeye döner; proje sahibinin kararı).
- `clustered: false`: `stations` gelir, istemci Mapbox kaynak düzeyinde kümeler. Kaynak kümeleme yarıçapı 28 pt, kümeleme
  en çok 11 yakınlaşmasına kadar sürer; 12 ve üstünde her istasyon tek pin olarak çizilir (Adım 134, ABRP'ye yakın
  küçük pinler: 30 pt daire, yakınlaşmayla 0,73–1,0 ölçek). Alınan bölge yakınlaşmadan bağımsız
  hatırlanır (son 8 bölge), içinde kalan görünüm için yeniden istenmez.
- `clustered: true`: `clusters` (`count`, `longitude`, `latitude`, `expansion_zoom`) çizilir. Bölge aynı tam sayı
  yakınlaşmada hatırlanır. Kümeye dokununca harita kümenin üzerine, backend'in verdiği `expansion_zoom`'a yumuşakça
  gider (sözleşme 1.2.0). `expansion_zoom` eksik ya da 1–20 dışındaysa yanıt geçersiz sayılır. `bbox` okunmaz:
  sözleşme kutuya sığdırmayı öneriyor, ama alttaki sayfa haritanın bir kısmını kapattığı için iOS kümenin
  ortasına yakınlaşmayı sürdürüyor (sözleşmenin `expansion_zoom` için verdiği seçenek).
- Hata kullanıcıya gösterilmez; bölge alınmamış sayılır, kamera yeniden durunca tekrar denenir.

### Yakındakiler: `GET /stations/nearby`

| Sorgu | iOS |
|---|---|
| `longitude`, `latitude` | Kullanıcının konumu; yoksa haritanın merkezi |
| `radius_m` | 25 000 (100–100 000 arasına sıkıştırılır) |
| `limit` | 50 (1–100) |
| `sort` | `distance`, `power`, `availability` |
| `min_power_kw` | Hız süzgeci: hızlı ve üstü 50, yalnızca çok hızlı 150; "Tümü" gönderilmez |
| `min_evse_count` | Ünite süzgeci: 2, 4, 6; "Tümü" gönderilmez |
| `network_ids` | Seçili ağlar, virgülle; boşsa gönderilmez |
| `connector_types` | "Aracımla uyumlu" açıkken etkin aracın konnektörleri; boşsa gönderilmez |
| `available_only` | "Yalnızca müsait olanlar" açıkken `true`; kapalıyken gönderilmez |

Canlı durum verisi olmadığı için `available_only=true` boş liste döner; ekran "Bu filtrelerle istasyon bulunamadı"
gösterir.

### Detay: `GET /stations/{id}`

`404` → `StationRepositoryError.stationNotFound`. Detay sayfası hata ve "Tekrar dene" gösterir; aramadaki geçmiş
kaydı ise sessizce silinir (satır kalkar, uyarı yok).

## Eşleme

### Özet (`StationSummary` → `Station`, `StationListItem`)

| Alan | iOS |
|---|---|
| `id`, `name`, `longitude`, `latitude` | Zorunlu; biri eksik ya da koordinat geçersizse yanıtın tamamı geçersiz sayılır |
| `network_id` + `network_name` | İkisi de varsa ağ; yoksa ağ yok ve başlıkta yalnızca istasyon adı durur |
| `network_logo_url` | Pin logosu; yoksa şimşek. Pin görseli ağ kimliği + logo adresiyle önbelleğe alınır |
| `status` | `available` yeşil; `occupied`, `reserved`, `out_of_service` kırmızı; `unknown` ve diğerleri gri |
| `max_power_kw` | Güç; 0 ya da eksikse gösterilmez |
| `evse_count` | Listede "N ünite"; zorunlu, negatifse yanıt geçersiz |
| `distance_m` | Listede uzaklık; negatifse yanıt geçersiz |

### Detay (`StationDetail` → `StationDetail`)

| Alan | iOS |
|---|---|
| `address`, `city` | "Adres, Şehir"; adres şehri zaten içeriyorsa şehir tekrarlanmaz; ikisi de yoksa satır gizli |
| `access_type` | `public` → "Tüm EV'lere açık", `restricted` → "Kısıtlı erişim", `unknown` → satır gizli |
| `evses[].status` | Ünite durumu, özetteki renk kuralıyla |
| `evses[].connectors[]` | Konnektör türü + güce göre gruplanır: toplam ünite ve müsait ünite ("2/4"). Grubun hiçbir ünitesinin durumu bilinmiyorsa gri rozet ve yalnızca toplam. Tanınmayan konnektör türü atlanır |
| `rating` | Ortalama ve sayı; `count` 0 ya da ortalama 1–5 dışındaysa "Değerlendirme yok" |
| `green_energy` | `true` ise "Yenilenebilir enerji" satırı |
| `attribution`, `operator_name`, `last_verified_at` | Sayfanın altında küçük metin: atıf, "İşletmeci: …", "Kaynak listesinde son görülme: 12 Ara 2026". **1.7.0:** alan cihazın çalıştığını doğrulamaz; metin sözleşmenin önerisine göre değişti (Adım 159). EPDK 6 saatte, OCM günde bir taranır |
| `is_favorite`, `my_rating` | Domain'e eşlenir (puan 1–5 dışındaysa yok); arayüz yok ([Favoriler ve oylar](#favoriler-ve-oylar-api-7a)) |

Özet satırındaki müsaitlik detayda ünitelerden sayılır (backend'in verdiği veriden hesap). Sözleşmede olmayan
bölümler (çalışma saatleri, tarifeler, olanaklar, fotoğraf) çizilmez; Domain'de alanları isteğe bağlıdır.

**1.6.0 ve 1.7.0'da gelen alanlar** (Adım 164'te bağlananlar işaretli) ([api-1.7.0-uyum.md](api-1.7.0-uyum.md)):

| Alan / uç | Anlam |
|---|---|
| `last_charged_at` | Bu uygulamayla son tamamlanan şarjın saati; saat başına yuvarlı, 2 dakikadan kısa şarj sayılmaz. **Adım 164:** bilgi kartında "Son şarj: son 1 saatte / bugün / dün / 12 Ara"; yalnızca son başarılı şarjdan yeniyse (ya da o yoksa) gösterilir. Dakika yazılmaz |
| `last_successful_charge_at` | Sürücünün `charge-feedback` ile `ok` dediği son şarj; aynı yuvarlama. **Adım 164:** "Son başarılı şarj: …" (önceden alan okunmuyordu) |
| `recent_reports` | Son 7 gündeki sorun bildirimlerinin özeti; en az iki farklı kullanıcı bildirmedikçe `null`. **Adım 164:** bilgi kartında, çözülmemişse uyarı renginde "Son 7 günde 3 kişi sorun bildirdi" + türler + "Son bildirim: bugün"; çözüldüyse "Bildirilen sorunlar giderildi: …". Tanınmayan tür atlanır, türü kalmayan özet gösterilmez. Fixture: `st_002` |
| `POST /stations/{id}/charge-feedback` | "Cihaz sorunsuz çalıştı mı?" yanıtı; yolculuk ve istasyon başına tek, bitişten sonra 48 saat. **Adım 164:** telefonda şarj bitince (düğmeyle, araçtan ya da şarj sürerken duraktan ayrılınca) bir kez sorulur, `features.charge_feedback` kapalıysa sorulmaz. "Evet" → `ok`; "Sorun vardı" → tür (`out_of_service`, `access_problem`, `wrong_info`, `wrong_location`, `other`) → `problem`; kart kapatılırsa istek yok. `comment` gönderilmez. Tek deneme; başarısızsa yalnızca günlük. Fixture `204`/`422`/`404` döner, durak denetimi yapmaz |
| `POST /stations/{id}/reports` | Sorun bildirimi; saatte 10 istek. iOS'ta bağlı değil |
| `Evse.status_observed_at` | 15 dakikadan eskiyse `status` `unknown` gelir; istemci griyle "durum bilinmiyor" gösteriyor (doğru) |

## Favoriler ve oylar (API-7a)

Domain: `FavoriteStations`, `StationRating`, `RatingDistribution`. İstemci: `RemoteFavoriteStations`,
`RemoteStationRating`, `StationUserRequests`, `StationRatingDTO`, `RatingDistributionMapper`
(`Packages/Services/Sources/StationService`). Hata eşlemesi istasyon uçlarıyla ortak (`StationRequestSender`): `404`
`StationRepositoryError.stationNotFound`, diğerleri olduğu gibi.

| Yöntem | Yol | iOS'ta |
|---|---|---|
| `GET` | `/me/favorites` | Favori listesi (`StationListItem`, uzaklıksız), en yeni başta |
| `PUT` / `DELETE` | `/me/favorites/{id}` | Ekle / çıkar; tekrarı etkisiz. Misafire açık |
| `GET` | `/stations/{id}/rating` | Özet ve 1–5 dağılımı (token'sız). Oyu olmayan istasyonda `nil` |
| `PUT` | `/stations/{id}/rating` | `{ "score": 1…5 }`; aralık dışı puan istemcide gönderilmez. Misafir `403 registration_required` → kayıt modalı (K-30) |
| `DELETE` | `/stations/{id}/rating` | Kullanıcının oyunu siler |

Dağılımda "1"…"5" dışındaki anahtar ve negatif sayı atılır, eksik puan 0 sayılır; dağılım hiç gelmezse özet yine
gösterilir. Ekranlar (favori düğmesi, "Oyları göster" sayfası) henüz yok; uygulamaya ekranlarla birlikte bağlanır.

**Fixture:** `FixtureStationBackend+User` ve `FixtureStationUserState` (yalnızca Debug, bellekte). Kullanıcının oyu
kaydın topluluk dağılımına bir oy olarak eklenir, ortalama bir ondalıkla yeniden hesaplanır; detaydaki `is_favorite`,
`my_rating` ve özet bu hale göre dolar. Misafirin oy yazması (`403`) taklit edilmez.

## Fixture

Debug'da `-onsarjBackend fixture` kipinde `FixtureStationBackend`, `FixtureTransport` üzerinden üç uç noktayı
sözleşme biçiminde yanıtlar (`bbox`/`zoom` ve yakındakiler sorgu doğrulaması dahil, `422 validation_failed`).
Kayıtlar `FixtureStationPart1JSON`–`FixtureStationPart5JSON` (`st_001`–`st_089`, sözleşmedeki `StationDetail`
biçiminde); `-onsarjStationScenario dense` ile `DenseStationGenerator` (2400 istasyon). Eşleşme 1500'ü aşarsa harita
yanıtı ızgara kümeleriyle döner. Ağ kimlikleri sabit UUID'lerdir (`FixtureChargingNetworks`). Plan fixture'ının
istasyonları bu kimliklerle aynıdır; gerçek backend'de bu istasyonlar yoktur ve plandan açılan detay `404` alır
(API-6'ya kadar).
