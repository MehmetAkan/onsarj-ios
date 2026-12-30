# Rotalar: ön rota (tahmini rota) ve plan

İstemci: `RouteEstimating` (Domain), `RouteEstimateRequestDTO`, `RouteEstimateDTO` ve `RouteEstimateMapper`
(`Packages/Services/Sources/RoutePlanningService`). Fixture: `FixtureRouteEstimator` ve `FixtureRouteBackend`
(yalnızca Debug).

Hedefler ekranında kullanıcı noktaları (başlangıç, ara duraklar, hedef) her değiştirdiğinde istemci ≈300 ms
bekler ve sıralı noktalar arasındaki **ön rotayı** ister; önceki istek iptal edilir. Ön rota haritada "Tahmini
rota" olarak çizilir. **Şarj hesabı içermez:** şarj durakları, batarya tahmini ve alternatifler plan isteğinin
(R2) işidir.

> **Karar verildi — K-28 (2026-12-07): ön rota istemciden doğrudan Mapbox Directions API'den gelir.**
> Kod yalnızca `MapboxKit`'te durur; K-26'ya tek istisnadır. Şarj duraklı EV planı (R2 ve sonrası) backend'den
> gelir.
>
> **Uygulandı (2026-12-09):** `MapEngine/Directions/MapboxRouteEstimator`, Debug ve Release'de ön rotanın
> kaynağıdır. İstek: `GET https://api.mapbox.com/directions/v5/mapbox/driving/{boylam,enlem;…}` ve
> `geometries=geojson&overview=full&alternatives=true&steps=false&access_token=<pk.>`
> (https://docs.mapbox.com/api/navigation/directions/). 2–25 nokta; zaman aşımı 10 sn; aynı nokta dizisinin
> son 20 sonucu bellekte. Hatalar: bağlantı yok `offline`, zaman aşımı `timedOut`, 401/403 `unauthorized`,
> 429 `rateLimited`, 422/`InvalidInput` `invalidRequest`, `NoRoute`/`NoSegment` `noRoute`, diğerleri
> `unavailable`. Hiçbiri ekranda hata göstermez: çizgi çizilmez, Plan düğmesi çalışır. Debug'da
> `-onsarjRouteEstimator fixture` başlatma argümanı aşağıdaki fixture'ı seçer (UI testleri).
>
> **Alternatif rotalar (2026-12-10):** `alternatives=true`. Belgeye göre (aynı adres, "Optional parameters" →
> `alternatives`): "Up to two alternatives may be returned", alternatif "does not exist in all circumstances";
> `driving-traffic`, `driving` ve `cycling` profillerinde var. Yanıtta `routes` "ordered by descending
> recommendation rank": ilki birincil. Belgede nokta sayısına bağlı bir kısıt yok; 2026-12-10'da ölçüldü:
> Antalya → Gaziantep 2 rota (676 dk / 831 km ve 774 dk / 758 km), Antalya → Karaman → Gaziantep (ara noktalı)
> 2 rota. Fiyat istek başınadır (https://www.mapbox.com/pricing, "Directions API": "A single request …", ilk
> 100.000 istek/ay ücretsiz); alternatif ek istek sayılmaz, fiyatlandırmada alternatiften söz edilmez.
> İstemci: birincil geçersizse yanıt geçersiz, geçersiz alternatif atlanır; alternatif gelmezse yalnızca birincil
> gösterilir, hata sayılmaz. Domain: `RouteEstimateSet` (birincil + en çok 2 alternatif).
>
> **Açık nokta:** Hedefler haritasında seçilen tahmini rota plana **aktarılmaz**; Plan, backend'e yine yalnızca
> noktaları gönderir. Seçilen yolun plana taşınması (ör. ara `waypoints` veya rota kimliği) backend sözleşmesiyle
> ayrıca kararlaştırılacak.
>
> **Backend için sonucu:** aşağıdaki `POST /routes/estimate` önerisi **backend'den istenmez.** İstek ve yanıt
> biçimi, fixture'ın şeklini anlatmak için burada kalır.
>
> Değerlendirilen seçenekler: (1) backend uç noktası (K-26 ile uyumlu; backend'e bir uç nokta ve yönlendirme
> sağlayıcısı entegrasyonu gerektirir) ve (2) doğrudan Mapbox Directions (seçilen; backend işi yok, gecikme daha
> düşük; Directions isteği Mapbox'ta ayrı ücretlendirilir, rota geometrisi R2'deki planla aynı motordan gelmezse
> çizgiler farklı çıkabilir).

## Uç nokta (öneri)

| Yöntem | Yol | Gövde | Yanıt |
|---|---|---|---|
| `POST` | `/routes/estimate` | Sıralı koordinatlar | `200` Ön rota |

`GET` yerine `POST`: nokta sayısı artınca sorgu dizgesi uzar; gövde sınırsızdır.

### İstek

```json
{
  "coordinates": [
    { "latitude": 36.8849, "longitude": 30.7046 },
    { "latitude": 37.1811, "longitude": 33.2150 },
    { "latitude": 37.0662, "longitude": 37.3833 }
  ]
}
```

- Sıra: başlangıç, duraklar, hedef. En az 2 nokta.
- "Benim konumum" istemcide o anki konumla çözülür; backend yalnızca koordinat görür.
- Derece cinsinden (WGS 84), `latitude` -90…90, `longitude` -180…180.

### Yanıt

```json
{
  "geometry": {
    "type": "LineString",
    "coordinates": [[30.7046, 36.8849], [30.8460, 36.9420], [33.2150, 37.1811], [37.3833, 37.0662]]
  },
  "distanceKm": 742.6,
  "durationMinutes": 557,
  "alternatives": [
    {
      "geometry": { "type": "LineString", "coordinates": [[30.7046, 36.8849], [34.1, 37.9], [37.3833, 37.0662]] },
      "distanceKm": 781.2,
      "durationMinutes": 612
    }
  ]
}
```

| Alan | Tür | Açıklama |
|---|---|---|
| `geometry` | GeoJSON `LineString` | Rotanın çizgisi; koordinatlar **`[boylam, enlem]`** sırasıyla (GeoJSON). Üçüncü değer (yükseklik) varsa istemci yok sayar. En az 2 nokta. |
| `distanceKm` | sayı | Toplam yol uzunluğu, km. |
| `durationMinutes` | sayı | Trafiksiz tahmini sürüş süresi, dakika. Şarj süresi içermez. |
| `alternatives` | dizi \| yok | Birincil dışındaki rotalar, öneri sırasıyla; her öğe `geometry`, `distanceKm`, `durationMinutes` taşır. En çok 2 kullanılır. Yoksa veya boşsa yalnızca birincil rota. |

- Çizgi istenen ilk noktada başlamalı ve son noktada bitmelidir (istemci uçları birleştirmez).
- Haritada çizilecek ayrıntı yeterlidir; istemci çizgiyi sadeleştirmez. Ülke ölçeğinde birkaç bin nokta beklenir;
  çok büyük yanıtlar için ileride kodlanmış polyline (`polyline6`) konuşulabilir.

### İstemcinin doğrulaması

Eksik alan, `type` değeri `LineString` olmayan geometri, 2'den az nokta, aralık dışı koordinat veya negatif
mesafe/süre yanıtı geçersiz sayar (`RouteEstimateError.invalidResponse`); çizgi çizilmez, ekran hata göstermez.
Aynı kurallara uymayan bir alternatif yalnızca atlanır.

## Hatalar

| HTTP | `code` | Durum |
|---|---|---|
| 422 | `invalid_value` | 2'den az nokta veya aralık dışı koordinat (`field`: `coordinates`) |
| 422 | `no_route` | Noktalar arasında karayolu rotası yok (ör. ada) |

Gövde [README](README.md#hata-yanıtı)'deki biçimdedir.

## Fixture (Debug)

`FixtureRouteBackend` bu uç noktayı bellekte taklit eder; istemci gerçek yanıttaki gibi istek DTO'sunu JSON'a
kodlar, yanıt JSON'unu `RouteEstimateDTO`'ya çözer ve eşler.

- **Hazır rotalar** (`FixtureRouteGeometryJSON`, gerçek yolların kaba taslağı): Antalya → Gaziantep (kıyı yolu,
  D400), Antalya → Karaman → Gaziantep, Antalya → Ankara. İstenen noktalar duraklarla sırasıyla veya ters sırayla
  25 km içinde örtüşürse o geometri döner.
- **Diğer noktalar:** ardışık noktalar arasında ara noktalı (parça başına 32), hafif kavisli çizgi.
- **Mesafe** çizginin uzunluğu, **süre** 80 km/sa sabit ortalama hızla hesaplanır.
- **Alternatifler:** her isteğe iki tane (`alternativeShapes`): aynı noktalardan geçen, üretilen çizgiyle aynı yana
  daha çok bükülen kavisler (oran 0,15 ve 0,55; ortalama hız 95 ve 75 km/sa). Deterministiktir; biri daha kısa,
  biri daha uzun sürebilir.
- Değerler örnektir; gerçek rota değildir.

Release derlemesinde ön rota kaynağı hata fırlatır (`RouteEstimateError.unavailable`); Hedefler çizgisiz çalışır.

---

# Plan: `POST /plans` (R2)

Sözleşme: [onsarj-api.json](onsarj-api.json) 1.4.0, şemalar `PlanCreate`, `Plan`, `PlanResult`, `ChargeStop`,
`PlanConstraints`, `ChargeStopAlternative`. Bu bölüm sözleşmeyi tekrar etmez; iOS'un hangi alanı nasıl kullandığını
ve fixture'ın neyi taklit ettiğini yazar.

İstemci: `RoutePlanning` (Domain); `PlanCreateDTO`, `PlanConstraintsDTO`, `PlanDTO` / `PlanResultDTO`,
`RoutePlanMapper` ve `RoutePlanStopMapper` (`Packages/Services/Sources/RoutePlanningService/DTO`). İstasyon özeti
istasyon ekranlarıyla ortak: `StationSummaryDTO` ve `StationSummaryMapper` (`StationDTO` hedefi). Fixture:
`FixtureRoutePlanServer` ve `FixtureRoutePlanBackend` (yalnızca Debug).

Hedefler'de "Plan"a dokunulunca istemci planı ister. Planlama ve batarya tahmini **backend'dedir** (CLAUDE.md 3);
istemci yalnızca isteği taşır ve sonucu çizer. Plan seçenekleri veya durak kısıtları değişince plan yeniden istenir.

| Yöntem | Yol | iOS'ta |
|---|---|---|
| `POST` | `/plans` | Plan işini başlatır (`PlanCreate`). |
| `POST` | `/plans/{id}/cancel` | Beklenmeyen hesabı iptal eder. |
| `GET` | `/plans/{id}/events` | İşin ilerlemesi (SSE, `Last-Event-ID` ile devam; okuyucu `Networking`'de, API-6a). |
| `GET` | `/plans/{id}` | Bitmiş plan (`Plan`). |
| `GET` | `/plans/{id}/charge-stops/{waypoint_index}/alternatives` | Durağın alternatifleri ([aşağıda](#durak-alternatifleri)). |

**İstemci (API-6d-1):** `RemoteRoutePlanner` (`PlanRequests`, `PlanEventDTO`):

1. `POST /plans?geometry=none`, her yeni planda yeni `Idempotency-Key`. Yanıtı kaybolan istek (bağlantı koptu)
   **aynı anahtarla** bir kez yeniden gönderilir. `429 too_many_active_plans` sonrası `Retry-After` kadar (en çok
   5 sn) beklenip bir kez yeniden denenir.
2. `GET /plans/{id}/events`: `queued` ve `stage` olayları sırayla ekrana aşama olarak verilir (`routing`,
   `optimizing`, `verifying`; tanınmayan aşama ve olay atlanır, geri giden aşama yok sayılır). `completed` → 3.
   `failed` / `cancelled` → `GET /plans/{id}?geometry=none` ile `failure.retryable` okunur.
3. `GET /plans/{id}` (varsayılan `simplified` çizgi) ve eşleme (aşağıda).
4. Akış 3 yeniden bağlanmadan sonra uç olaysız biterse ya da koparsa durum 2 sn arayla
   `GET /plans/{id}?geometry=none` ile yoklanır. Toplam bekleme 90 sn'yi aşarsa hesap iptal edilir.
5. Kullanıcı beklemeyi bırakınca (ekrandan çıkış, yeni istek) `POST /plans/{id}/cancel?geometry=none`; sonucu
   beklenmez.

| Durum | iOS hatası (`RoutePlanError`) |
|---|---|
| Bağlantı yok, zaman aşımı | `offline` |
| `429` (`rate_limited`; ya da ikinci kez `too_many_active_plans`) | `rateLimited(retryAfter:)` |
| `503 planner_busy`, `status: failed` | `failed(retryable:)` (`failure.retryable`; yoksa `true`) |
| 90 sn içinde bitmedi | `failed(retryable: true)` |
| `410 plan_expired`; plan uçlarında `404` | `expired` |
| `403 registration_required` | `unavailable`; misafir modalı istemcinin genel sinyaliyle açılır (K-30) |
| Diğerleri, çözülemeyen yanıt | `unavailable` |

**Bağlantı (API-6d-2):** uygulama her kipte `RemoteRoutePlanner` kullanır. Release'de ve Debug'ın gerçek backend
kipinde istemci oturumun istemcisidir; Debug'ın fixture kipinde (`-onsarjBackend fixture`, UI testleri) aynı istemci
ağa çıkmayan taşımayla `FixtureRoutePlanServer`'a bağlanır. Böylece fixture da yukarıdaki iş akışının tamamından
geçer ([aşağıda](#fixture-debug-1)).

## İstek (`PlanCreate`)

| Alan | iOS'ta |
|---|---|
| `origin`, `via`, `destination` | Noktalar sırasıyla. "Benim konumum" o anki konumla gönderilir; konum yoksa istek gönderilmez. `name` noktanın görünen adı (konumda yok). |
| `user_vehicle_id` | Garajdaki etkin araç. |
| `driving_profile_id` | Aracın etkin sürüş profili (1.5.0, B-29); her istekte açıkça gider, plan sürücünün o an gördüğü profille yapılır. Yalnızca `user_vehicle_id` ile; araçta olmayan profil `422` (iOS: "Rota planlanamadı", `unavailable`). Yolda yeniden planlar yolculuğun planındaki profili korur; kayıtlı ve son plandan hesap gövdesi profil taşımaz (sözleşme), sunucu etkin profili kullanır. |
| `start_soc_fraction` | Başlangıç yüzdesi / 100. |
| `departure_time` | UTC, ISO 8601, saniye hassasiyeti (`2026-12-09T12:00:00Z`). |
| `preferences` | Plan tercihleri; `avoided_station_ids` (kalıcı kaçınılan istasyonlar) **yalnızca bu istekte** gönderilir, kayıtlı tercihlere yazılmaz. |
| `constraints` | Durak kısıtları; kısıt yoksa da gönderilir (boş listeler, `same_side_only: false`). |

Rezerv, varış ve şarj tavanı gönderilmez; backend'in varsayılanları geçerlidir.

### Durak kısıtları (`constraints`)

İstemci kısıtları yalnızca taşır; planlayıcı (backend) hepsine uyar ve **sonraki durakları, yüzdeleri ve süreleri
yeniden hesaplar**. Listeler kimliğe göre sıralı gönderilir.

| Alan | iOS modelinden | Planlayıcı ne yapar |
|---|---|---|
| `replace_stations` | `replacedStops` | Özgün istasyon yerine yenisini kullanır. Zincir ("A yerine B", sonra "B yerine C") istemcide tek kayda iner ("A yerine C"). |
| `avoid_station_ids` | `avoidedStationIDs` | Bu yolculukta bu istasyonlarda durmaz. |
| `pinned_station_ids` | `pinnedStationIDs` | Bu istasyonlarda mutlaka durur. |
| `min_stop_duration_s` | `minimumStopMinutes` × 60 | O istasyonda mola en az bu kadar sürer. |
| `depart_soc_fraction` | `departureTargetPercent` / 100 | O istasyondan bu seviyeyle çıkar. |
| `same_side_only` | `sameSideOnly` | Yolun karşı yönündeki istasyonlar kullanılmaz; değiştirilen ve sabitlenenler hariç. |

## Yanıt (`Plan`)

İstemci yalnızca `status: succeeded` işi kullanır. `feasibility: feasible` ise `result` önerilen plan, kimliği
`Plan.id`'dir; `alternatives` en çok **iki** tanesi alınır, her biri kendi `plan_id`'siyle gelir (backend 1.4.0,
B-03 kapandı) ve durak alternatifleri ve navigasyon o kimlikle çalışır.

| Sözleşme | Domain (`RoutePlan`) |
|---|---|
| `summary.total_duration_s`, `drive_duration_s`, `charge_duration_s` | dakika (yuvarlanır) |
| `summary.distance_m`, `drive_energy_wh` | km, kWh |
| `label`, `comparison.delta_duration_s`, `comparison.advantage` | etiket, dakika farkı, avantaj; tanınmayan değer `nil` |
| `geometry` | çizgi; `?geometry=none` ile `null` gelirse boş |
| `warnings[].code` | `RoutePlan.warnings` (`RoutePlanWarning`, 12 kod); tanınmayan kod atlanır |
| `waypoints` + `legs` + `charge_stops` | duraklar (aşağıda) |

**Duraklar:** `waypoints` ile birebirdir; durak kimliği `"{plan_id}_{sıra}"`. `kind`: `origin` ilk, `destination`
son nokta; `via` sırayla istekteki ara noktalara bağlanır; `charge_stop`'un ayrıntısı aynı sıradaki
(`waypoint_index`) `charge_stops` öğesindedir. Varış yüzdesi önceki bacağın `end_soc_fraction`'ından, ayrılış
sonraki bacağın `start_soc_fraction`'ından; şarj durağında durağın `arrive_soc_fraction` / `depart_soc_fraction`
değerlerinden. Zamanlar `eta` / `etd`. Şarj durağının istasyonu `station` (`StationSummary`) özetinden, istasyon
ekranlarıyla aynı eşlemeyle; özet yoksa durağın kendi alanlarından kurulur, ünite sayısı bilinmez (0).

### İstemcinin doğrulaması

Plan yarım kullanılmaz; şunlardan biri "Rota planlanamadı" gösterir: zorunlu özet alanı yok veya eksi, kesir 0…1
dışında, `legs` sayısı `waypoints − 1` değil ya da `from_index`/`to_index` sırası bozuk, `charge_stop` noktasının
`charge_stops` karşılığı yok (veya tersi), ara nokta sayısı istekle tutmuyor, zaman çözülemiyor, istasyon
eşlenemiyor, alternatifin `plan_id`'si boş.

## Plan çıkmayan iş

| `feasibility` | Uyarı | İstemcide |
|---|---|---|
| `no_feasible_plan_found` | `no_road_route` var | `noRoute(NoRoadRoute)` + "Hedefleri düzenle". 1.6.0'dan beri uyarıdaki `reason` (`too_far_from_road`, `outside_service_area`, `no_road_connection`) ve `waypoint_index` okunur (Adım 159): mesaj nedeni ve noktayı söyler ("Hedef yola bağlanamıyor…", "Başlangıç noktası hizmet bölgemizin dışında…", "2. ara nokta ile sonraki nokta arasında karayolu yok…"). Neden yoksa ya da tanınmıyorsa genel "Bu rota için plan bulunamadı"; sıra bilinmiyorsa "Bir nokta". Fixture'ın `noRoute` senaryosu `too_far_from_road` ve hedefin sırasını döner |
| `no_feasible_plan_found` | diğer | `unreachable`: "Bu hedefe mevcut şarj durumuyla ulaşılamıyor" + "Plan seçenekleri" |
| `search_budget_exhausted` | | `failed(retryable: true)`: "Rota planlanamadı" + "Tekrar dene" (sözleşmeye göre yeniden denenebilir) |
| diğer | | `unavailable`: "Rota planlanamadı" + "Tekrar dene" |

Plan çıkmayan her iş günlüğe `routePlanning` kategorisinde tek satırla yazılır: planın kimliği, `feasibility` ve
uyarı kodları (`Plan çıkmadı: <id> · <feasibility> · uyarılar: <kodlar>`). Konum, nokta adı ve uyarı metni yazılmaz.

`status: failed` ve HTTP hataları yukarıdaki tabloya göre eşlenir. Etkin araç yoksa istek atılmaz; ekran "Rota planlamak için bir
araç ekleyin" + "Araç ekle" gösterir.

## Fixture (Debug)

`FixtureRoutePlanServer` plan uç noktalarını bellekte taklit eder; `RemoteRoutePlanner` ona `FixtureTransport`
üzerinden bağlanır, yani istek, olay akışı, hata eşlemesi ve `Plan` eşlemesi gerçek koddur. `POST /plans` gövdeyi
çözer, planı hemen hesaplar (`FixtureRoutePlanBackend`), saklar ve `202 queued` döner; olay akışı `queued`, üç
`stage` ve `completed`'ı bir seferde verir; `GET /plans/{id}` saklanan planı döner (`geometry` yok sayılır);
`cancel` işi iptal edilmiş sayar. Araç ve etkin profil araç deposundan okunur. İş kimlikleri `plan_1`, `plan_2`…;
önerilen plan işin kimliğini, alternatifler `plan_1_2`, `plan_1_3`… kimliklerini taşır. Ulaşılamayan istekte `feasibility: no_feasible_plan_found` ve
`no_reachable_charger` (karayolu yoksa `no_road_route`) uyarısıyla döner. Fixture `request`'in yalnızca iOS'un
okuduğu `user_vehicle_id`, `preferences` ve `constraints` alanlarını istekten aynen yazar; `request`'in kalanını, `soc_profile`,
`resolved_inputs` gibi iOS'un kullanmadığı alanları doldurmaz; uyarı da üretmez.

**`Plan.request` (iOS'un okuduğu kısmı, 2026-12-22):** `user_vehicle_id`, `preferences` ve
`constraints.avoid_station_ids` → Domain `RoutePlan.basis` (`RoutePlanBasis`). Navigasyonda "Buraya" yeni hedefin
planını bu araç, tercihler (kalıcı kaçınılan istasyonlar dahil) ve bu yolculukta kaçınılan istasyonlarla ister
(`journeys.md`). Diğer kısıtlar (değiştirilen, sabitlenen duraklar, durak süreleri) eski rotaya bağlı olduğu için
taşınmaz. Sürüş profili `request`'te yok; yeni planda backend aracın o anki etkin profilini kullanır. İkisinden biri yoksa (ör. katalog aracıyla yapılmış plan) `basis` yoktur ve "Buraya" sunulmaz.
Backend'den beklenen: `request` her `Plan` yanıtında (`GET /plans/{id}`, replans dahil) dolu gelsin.

- **Hazır rotalar:** Antalya → Karaman → Gaziantep (iç yol) ve Antalya → Gaziantep (kıyı yolu; iç yol alternatif
  rota olarak denenir, iki alternatif). Şarj adayları istasyon fixture'ındaki `st_050`–`st_062` kayıtlarıdır
  (`FixtureRoutePlanChargersJSON`); kimlik, ad, koordinat, müsaitlik, güç, soket sayısı, olanak ve puan aynıdır
  (birim testiyle korunur). Hiç boş soketi olmayan (`availableCount: 0`) aday seçilmez.
- **Diğer noktalar:** ön rotanın çizgisi; her 70 km'de koordinatlardan türetilen tohumla aday üretilir.
- **Hesap:** yol = çizgi uzunluğu × rota katsayısı; tüketim = profilin kWh/100 km × rota enerji katsayısı;
  kullanılabilir enerji = kapasite × sağlık. Açgözlü: hedefe yedekle varılamıyorsa yedekle varılabilen en uzak
  müsait adayda şarj; şarj hedefi seçeneğin hedef yüzdesi veya hedefe yetecek kadarı. Güç = min(istasyon, aracın
  DC'si) × 0,85; %80 üstü × 0,4. Başlangıç yüzdesi ve profil tüketimi tüm yüzdeleri değiştirir; çok düşük
  başlangıçta `unreachable`.
- **Alternatifler:** `optimal` → önerilen (%80 hedef, %10 yedek) + hızlı (%70, %5) + dolu (%100, %10);
  `fewer` → önerilen %90; `fewest` → önerilen dolu + bir alternatif (iki plan). Aynı duraklı sonuçlar tekilleşir;
  etiketler `fastest` / `fewest_stops`, avantaj önceliği: daha az durak > enerji > daha hızlı.
- **Senaryo** (`-onsarjRouteScenario`): `unreachable` (her istek ulaşılamıyor), `slow` (olay akışı ve alternatifler
  4 sn gecikir; yükleniyor hali), `failed` (`routing` aşamasından sonra `failed`, `retryable: true`), `rateLimited`
  (`POST /plans` → `429 rate_limited`, `Retry-After: 30`), `evening` (kalkış istekteki günün 18:00'ine alınır; uzun plan gece yarısını geçer, durak
  listesinde "Gün 2" ayracı testin saatinden bağımsız görünür). Varsayılan hesaplanan plan.
- **Gerçek bacaklar (yalnızca Debug görselliği):** duraklar seçildikten sonra her bacak (kalkış → şarj durakları
  → ara durak → hedef) ön rota kaynağından istenir (`FixtureRoutePlanReplay`); Debug'da bu Mapbox Directions'tır.
  Plan aynı duraklar ve aynı şarj hedefleriyle bacakların gerçek mesafe ve süresinden yeniden hesaplanır, çizgisi
  bacakların çizgisidir. Bir bacak alınamazsa o plan hazır çizgiyle kalır. **Gerçek backend'de çizgi, mesafe ve
  süreler backend yanıtından gelir; istemci bacak istemez.**
- **Kısıtlar:** her rotanın adayları kısıtlarla daraltılır: kaçınılanlar (bu yolculuk ve tercihlerdeki kalıcı
  liste) ve yerine başkası seçilen duraklar çıkar; `sameSideOnly` açıksa karşı yöndekiler çıkar; değiştirilen ve
  sabitlenen istasyonlar zorunlu durak olur (rotanın adayı değilse yakın istasyonlardan eklenir). Açgözlü hesap
  zorunlu durağa yedekle varabiliyorsa oraya gider, varamıyorsa ondan önceki bir adayda şarj eder. Çıkış yüzdesi
  verilen istasyonda o yüzdeye kadar şarj edilir; en az mola süresi şarj süresinden uzunsa bekleme eklenir (gerçek
  bacaklarla yeniden hesapta da).
- Değerler örnektir; gerçek rota veya gerçek şarj süresi değildir.

Release derlemesinde plan gerçek backend'den gelir (`RemoteRoutePlanner`); fixture Release'e girmez.

# Durak alternatifleri

`GET /plans/{id}/charge-stops/{waypoint_index}/alternatives` (sözleşme: `ChargeStopAlternative`)

İstemci: `RoutePlanning.alternatives(for:in:request:)` (Domain), `ChargeStopAlternativesDTO`,
`ChargeStopAlternativeDTO` ve `StopAlternativeMapper` (`Packages/Services/Sources/RoutePlanningService/DTO`).
Fixture: `FixtureRoutePlanServer` ve `FixtureRoutePlanBackend+Alternatives` (yalnızca Debug).

Plandaki bir şarj durağının ⋮ menüsü (veya haritada durağa uzun basma) "Durağı düzenle"yi açar. Sayfa bu uç
noktadan durağın yerine geçebilecek istasyonları ister; kullanıcı birini seçince istemci `replace_stations`'a yazar
ve planı yeniden ister. `{id}` durağın ait olduğu planın kimliğidir (önerilen ya da alternatifin `plan_id`'si),
`{waypoint_index}` durağın `waypoints` sırasıdır.

| Sözleşme | Domain (`StopAlternative`) |
|---|---|
| `station` (`StationSummary`) | istasyon, güç, ünite sayıları, olanaklar, puan (plan durağıyla aynı eşleme) |
| `trip_delta_s`, `detour_s` | dakika; sapma ≥ 0 |
| `road_side` | `same_side` / `opposite_side` / `unknown`; tanınmayan değer `unknown` |
| `position` | `earlier` / `same` / `later`; tanınmayan değer `same` |
| `arrive_soc_fraction` | varış yüzdesi |
| `power_kw` | durakta kullanılacak güç |

Bir öğe geçersizse istemci yanıtın tamamını kullanmaz ("Alternatifler yüklenemedi" + "Tekrar dene"). Süzgeçler
(Yemek, Kafe, WC, Hızlı ≥ 150 kW, Yol yönünde) istemcide yereldir; backend süzmez.

## Fixture (Debug)

Fixture sunucusu yalnızca planın isteğini ve şarj duraklarını saklar; planı bunlardan yeniden bulur. Sıra en küçük süre farkından, en çok 8. Hesap örnektir:

- **Adaylar:** rotanın yakın istasyonları — hazır rotada çizgiye en çok 30 km uzaktaki fixture istasyonları
  (`st_050`–`st_089`), üretilen rotada rotanın adayları ve aralarındaki "Dinlenme Tesisi" adayları; önceki şarj
  durağı (yoksa kalkış) ile sonraki şarj durağı (yoksa hedef) arasında olanlar.
- **Ulaşılabilirlik:** her aday, durak onunla değiştirilerek aynı seçenekle yeniden planlanır; plan çıkmazsa dönmez.
  İlk durak kalkışa yakınsa ve batarya düşükse aday sayısı azdır (ör. %20 ile Antalya → Aksu: 3–4).
- **Sapma** = 2 dk (yoldan çıkış ve dönüş) + çizgiye uzaklığın gidiş-dönüşü 50 km/sa ile.
- **Süre farkı** = (yeni planın süresi + adayın sapması) − (mevcut planın süresi + durağın sapması); fixture çizgisi
  üzerinden hesaplanır (gerçek bacaklarla yeniden hesap yapılmaz).
- **Konum ipucu:** adayın rotadaki yeri duraktan 2 km'den çok önceyse `earlier`, sonraysa `later`.
- **Yön:** yol yönü fixture'da bilinmez; istasyon kimliğinden türetilen sabit tohumla (dörtte ikisi `same_side`, biri
  `opposite_side`, biri `unknown`).

Release derlemesinde alternatifler gerçek backend'den gelir; fixture Release'e girmez.

# Kayıtlı planlar (API-7b)

Domain: `SavedPlans`, `SavedPlan`, `SavedPlanError`. İstemci: `RemoteSavedPlans`, `SavedPlanRequests`,
`SavedPlanDTOs`, `SavedPlanMapper` (`Packages/Services/Sources/RoutePlanningService`). Yalnızca hesaplı kullanıcıya
açıktır; misafir ana sayfadan listeye ulaşamaz (K-30).

| Yöntem | Yol | iOS'ta |
|---|---|---|
| `GET` | `/me/saved-plans` | Liste, en yeni başta. Geçersiz kayıt (kimlik, ad, noktalar ya da `created_at` eksik) atlanır |
| `POST` | `/me/saved-plans` | `{ "name", "plan_id" }`; önerilen plan ya da alternatif. Ad kırpılır, 1–80 karakter dışıysa istek gönderilmez |
| `PATCH` | `/me/saved-plans/{id}` | `{ "name" }`; yeniden adlandırma |
| `DELETE` | `/me/saved-plans/{id}` | Silme; kullanıcı onay sorusundan sonra kendisi siler |
| `POST` | `/me/saved-plans/{id}/plans` | Kayda dokununca plan kendiliğinden hesaplanır: `{ "user_vehicle_id", "start_soc_fraction" }` etkin araç ve kartın yüzdesiyle, `Idempotency-Key` ile; sonrası `POST /plans` gibi izlenir (`RemoteRoutePlanner`, `RoutePlanRequest.savedPlanID`). Başlangıç kayıtta adsızsa ("Benim konumum") bu uç kullanılmaz, plan o anki konumdan `POST /plans` ile istenir. Durak kısıtı eklenince de `POST /plans` |

**Eşleme:** `start_soc_fraction` yüzdeye yuvarlanır; `distance_m` km'ye, `total_duration_s` dakikaya çevrilir; özet
alanları `null` olabilir (kayıt anında uygun plan yoktu). `user_vehicle_id` boşsa araç yoktur.

**Hata eşlemesi:** `409 saved_plans_full` → `listFull`; kaydederken `404`/`410` → `planExpired`, diğer işlemlerde
`404` → `notFound`; `422` → `invalidName`; `403 registration_required` → `registrationRequired` (istemcinin genel
kayıt sinyali modalı açar); bağlantı sorunu → `offline`; diğerleri `unavailable`.

**Fixture (Debug):** `FixtureSavedPlanBackend`, bellekte; kayıtlı plandan hesap plan sunucusunun `start`'ına
gider (gövdedeki araç ve yüzde öncelikli, tercih ve kısıt gönderilmez); planları `FixtureRoutePlanServer`'dan okur (önerilen ya da
alternatif `plan_id`, iptal edilmiş plan `404`). Backend gibi doğrular: ad 1–80 karakter (`422`), en çok 50 kayıt
(`409 saved_plans_full`), bilinmeyen kayıt `404`. Misafirin `403`'ü taklit edilmez. Kaydın özeti planın `summary`
alanından ve şarj durağı sayısından doldurulur.

# Son planlar (1.5.0, B-22)

Domain: `RecentPlans`, `RecentPlan` (hatalar `SavedPlanError`). İstemci: `RemoteRecentPlans`, `RecentPlanRequests`,
`RecentPlanDTOs`, `RecentPlanMapper` (`Packages/Services/Sources/RoutePlanningService`). Ekran: Kaydedilenler'in en
altındaki "Son planlar" bölümü (`SavedPlacesFeature/RecentPlansSection`).

| Yöntem | Yol | iOS'ta |
|---|---|---|
| `GET` | `/me/recent-plans?limit=20` | Liste, en yeni başta; en çok 20 (sözleşmenin üst sınırı). Kimliği, noktaları ya da `created_at`'i olmayan satır atlanır. Kartta başlık hedefin adı, tarih "Planlandı: …" |
| `DELETE` | `/me/recent-plans/{plan_id}` | Üç nokta menüsünde "Listeden kaldır"; onay sorulmaz (plan silinmez, yalnızca satır kalkar). Silme iyimser; `404` kaldırılmış sayılır, diğer hatada satır yerine döner ve kırmızı bildirim çıkar |
| `POST` | `/me/recent-plans/{id}/plans` | **Kullanılmıyor.** Karta dokunmak Hedefler'i satırın noktalarıyla açar ve plan `POST /plans` ile (yeni `Idempotency-Key`, güncel araç, batarya ve tercihlerle) kendiliğinden hesaplanır. Adsız başlangıç "Benim konumum"dur, plan o anki konumdan istenir. Böylece silinmiş araç (`422 user_vehicle_id`) durumu doğmaz |

**Misafir:** Kaydedilenler misafire kapalıdır (K-30), liste istenmez; sunucu da misafire boş liste döner.

**Bağlantı yokken:** liste cihazda tutulmaz. İlk yükleme başarısızsa "Son planlar yüklenemedi" ve "Tekrar dene";
liste daha önce yüklendiyse eski liste kalır ve kırmızı bildirim çıkar (kayıtlı planlarla aynı davranış). Bu sürümden
önce cihazda son plan saklanmıyordu; geçiş ya da silme gerekmedi.

**Eşleme:** kayıtlı planlarla aynı: `start_soc_fraction` yüzdeye, `distance_m` km'ye, `total_duration_s` dakikaya;
özet alanları `null` olabilir. `driving_profile_id` okunur ama kullanılmaz.

**Fixture (Debug):** `FixtureRecentPlanBackend`; satırlar `FixtureRoutePlanServer`'ın başlattığı hesaplardan gelir
(`FixtureRoutePlanServer+Recent`). Backend gibi: aynı noktalarla yapılan plan tek satırdır ve başa çıkar (başlangıç
100 m, diğer noktalar 10 m içinde aynı sayılır), yolda yeniden planlar (`/journeys/{id}/replans`) girmez, en çok 20
satır, `limit` 1–20 dışında `422`, bilinmeyen satırın silinmesi `404`.
