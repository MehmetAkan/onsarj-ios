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

# Plan: `POST /routes/plan` (R2)

İstemci: `RoutePlanning` (Domain), `RoutePlanRequestDTO`, `RoutePlanResponseDTO` ve `RoutePlanMapper`
(`Packages/Services/Sources/RoutePlanningService/DTO`). Fixture: `FixtureRoutePlanner` ve `FixtureRoutePlanBackend`
(yalnızca Debug).

Hedefler'de "Plan"a dokunulunca istemci planı ister. Planlama ve batarya tahmini **backend'dedir** (CLAUDE.md 3);
istemci yalnızca isteği taşır ve sonucu çizer. Yanıt en çok **üç alternatif** taşır; ilki önerilen (seçili gelen)
plandır. Plan seçenekleri değişince plan bir kez yeniden istenir.

| Yöntem | Yol | Gövde | Yanıt |
|---|---|---|---|
| `POST` | `/routes/plan` | Noktalar, araç, profil, başlangıç yüzdesi, kalkış, tercihler, durak kısıtları | `200` Alternatifler |
| `GET` | `/routes/plans/{planId}/stops/{stopIndex}/alternatives` | — | `200` Durağın alternatifleri ([aşağıda](#durak-alternatifleri)) |

## İstek

```json
{
  "points": [
    { "type": "currentLocation", "name": null, "stationId": null, "latitude": 36.8849, "longitude": 30.7046 },
    { "type": "place", "name": "Karaman", "stationId": null, "latitude": 37.1811, "longitude": 33.2150 },
    { "type": "station", "name": "ZES Gaziantep", "stationId": "st_070", "latitude": 37.0662, "longitude": 37.3833 }
  ],
  "vehicleId": "veh_fixture_01",
  "drivingProfileId": "prof_fixture_standard",
  "startBatteryPercent": 80,
  "departureTime": "2026-12-09T15:00:00+03:00",
  "preferences": { "chargeStops": "optimal", "avoid": ["tolls"], "preferredNetworks": ["4e0c7a10-0000-4000-8000-000000000001"], "avoidedNetworks": [],
                   "avoidedStationIds": ["st_053"] },
  "constraints": {
    "replacedStops": [ { "originalStationId": "st_050", "replacementStationId": "st_063" } ],
    "avoidedStationIds": ["st_051"],
    "pinnedStationIds": [],
    "minimumStopMinutes": { "st_063": 30 },
    "departureTargetPercent": { "st_063": 90 },
    "sameSideOnly": false
  }
}
```

| Alan | Tür | Not |
|---|---|---|
| `points` | dizi, ≥ 2 | Sıralı: başlangıç, ara duraklar, hedef. "Benim konumum" isteğin anındaki koordinatla gider. |
| `points[].type` | `currentLocation` \| `place` \| `station` | `station` ise `stationId` dolu. |
| `vehicleId`, `drivingProfileId` | dizge | Etkin araç ve etkin sürüş profili ([vehicles.md](vehicles.md)). |
| `startBatteryPercent` | tamsayı 0–100 | Ana sayfadaki araç kartının yüzdesi. |
| `departureTime` | ISO 8601, saat dilimi farkıyla | Cihazın saat dilimi; yanıttaki saatler buna göre hesaplanır. |
| `preferences` | nesne | [route-preferences.md](route-preferences.md) ile aynı biçim. `chargeStops`: `optimal` \| `fewer` \| `fewest`. `avoidedStationIds` her yolculukta kaçınılan istasyonlardır; plan bunlarda durmaz. |
| `constraints` | nesne | Bu yolculuğun durak kısıtları ("Durağı düzenle"); kısıt yoksa boş listelerle gönderilir. Aşağıda. |

### Durak kısıtları (`constraints`)

İstemci kısıtları yalnızca taşır; planlayıcı (backend) hepsine uyar ve **sonraki durakları, yüzdeleri ve süreleri
yeniden hesaplar**. Kümeler ve sözlükler kimliğe göre sıralı gönderilir.

| Alan | Tür | Planlayıcı ne yapar |
|---|---|---|
| `replacedStops` | `[{originalStationId, replacementStationId}]` | Özgün istasyon yerine yenisini kullanır; özgün istasyon bu planda seçilmez. Zincir ("A yerine B", sonra "B yerine C") istemcide tek kayda iner ("A yerine C"). |
| `avoidedStationIds` | string[] | Bu yolculukta bu istasyonlarda durmaz (`preferences.avoidedStationIds` ile birleşir). |
| `pinnedStationIds` | string[] | Bu istasyonlarda mutlaka durur. |
| `minimumStopMinutes` | `{stationId: dk}` | O istasyonda mola en az bu kadar sürer (şarj daha kısa sürse de). Değer ≥ 0. |
| `departureTargetPercent` | `{stationId: 0–100}` | O istasyondan bu yüzdeyle çıkar; planın şarj hedefinin yerine geçer. |
| `sameSideOnly` | bool | Açıksa yolun karşı yönündeki (U dönüşü gerektiren) istasyonlar kullanılmaz; değiştirilen ve sabitlenen istasyonlar bunun dışındadır. |

Aralık dışı değer `422 invalid_value` (`field` ile). Değiştirilen veya sabitlenen istasyonla hedefe varılamıyorsa
`422 unreachable`; istemci önceki planı korur ve "Bu değişiklikle rota planlanamadı" gösterir. `pinnedStationIds`,
`minimumStopMinutes`, `departureTargetPercent` ve `sameSideOnly` istemcide modelde ve istekte vardır; ekranları
"Durağı düzenle" 2. adımdadır.

## Yanıt

```json
{
  "plans": [
    {
      "id": "plan_1",
      "label": "recommended",
      "totalDurationMinutes": 861,
      "drivingMinutes": 716,
      "chargingMinutes": 126,
      "distanceKm": 968.2,
      "energyKwh": 171.3,
      "deltaMinutes": null,
      "advantage": null,
      "geometry": { "type": "LineString", "coordinates": [[30.7046, 36.8849], [33.2150, 37.1811], [37.3833, 37.0662]] },
      "stops": [
        { "id": "plan_1_s0", "type": "origin", "pointIndex": 0,
          "coordinate": { "latitude": 36.8849, "longitude": 30.7046 },
          "arrivalTime": null, "departureTime": "2026-12-09T15:00:00+03:00",
          "arrivalBatteryPercent": null, "departureBatteryPercent": 80, "charge": null,
          "legToNext": { "durationMinutes": 76, "distanceKm": 103.4 } },
        { "id": "plan_1_s1", "type": "charge",
          "station": { "id": "st_050", "name": "ZES Manavgat Otogar", "availability": "available",
                       "network": { "id": "4e0c7a10-0000-4000-8000-000000000001", "name": "ZES", "logo_url": "https://…/zes.png" },
                       "coordinate": { "latitude": 36.7870, "longitude": 31.4430 } },
          "coordinate": { "latitude": 36.7870, "longitude": 31.4430 },
          "arrivalTime": "2026-12-09T16:16:00+03:00", "departureTime": "2026-12-09T16:37:00+03:00",
          "arrivalBatteryPercent": 52, "departureBatteryPercent": 80,
          "charge": { "chargeMinutes": 21, "chargerPowerKw": 180, "availableCount": 3, "totalCount": 4,
                      "amenities": ["food", "restroom"], "rating": { "average": 4.4, "count": 37 } },
          "legToNext": { "durationMinutes": 118, "distanceKm": 161.0 } },
        { "id": "plan_1_s2", "type": "waypoint", "pointIndex": 1, "coordinate": { "latitude": 37.1811, "longitude": 33.2150 },
          "arrivalTime": "2026-12-09T18:35:00+03:00", "departureTime": "2026-12-09T18:35:00+03:00",
          "arrivalBatteryPercent": 41, "departureBatteryPercent": 41, "charge": null,
          "legToNext": { "durationMinutes": 95, "distanceKm": 130.2 } },
        { "id": "plan_1_s9", "type": "destination", "pointIndex": 2,
          "coordinate": { "latitude": 37.0662, "longitude": 37.3833 },
          "arrivalTime": "2026-12-10T05:21:00+03:00", "departureTime": null,
          "arrivalBatteryPercent": 13, "departureBatteryPercent": null, "charge": null, "legToNext": null }
      ]
    },
    { "id": "plan_2", "label": "fastest", "deltaMinutes": -14, "advantage": "fewer_stops", "…": "…" }
  ]
}
```

### Plan

| Alan | Tür | Not |
|---|---|---|
| `label` | `recommended` \| `fastest` \| `fewest_stops` \| `null` | Kartın rozeti. Tanınmayan değer rozetsiz gösterilir. |
| `totalDurationMinutes` | tamsayı | Kalkıştan varışa (sürüş + şarj + bekleme). |
| `drivingMinutes`, `chargingMinutes` | tamsayı | |
| `distanceKm`, `energyKwh` | ondalık | |
| `deltaMinutes` | tamsayı \| `null` | Önerilen plana göre fark (negatif: daha kısa). Önerilen planda `null`. |
| `advantage` | `energy_saving` \| `fewer_stops` \| `faster` \| `null` | Haritadaki karşılaştırma balonu. Metni ("−14 dk · Enerji tasarrufu") istemci yerelleştirir; backend metin göndermez. Tanınmayan değer yok sayılır. |
| `geometry` | GeoJSON `LineString` | Ön rotayla aynı biçim; boylam, enlem sırası. |
| `stops` | dizi | Başlangıç ve hedef dahil sıralı. Şarj durağı sayısı istemcide `type == "charge"` sayılarak bulunur. |

### Durak

| Alan | Tür | Not |
|---|---|---|
| `type` | `origin` \| `waypoint` \| `charge` \| `destination` | |
| `pointIndex` | tamsayı \| `null` | `origin`, `waypoint`, `destination` için istekteki `points` sırası. |
| `station` | nesne \| `null` | Yalnızca `charge`; `{id, name, availability, network: {id, name, logo_url}, coordinate}`. Kimlikler istasyon fixture'ıyla aynı. İstemci `StationDTO` hedefindeki `StationDTO` ve `StationMapper` ile çözer (plan backend'e bağlanınca, API-6'da silinir); eşlenemeyen istasyon planı geçersiz kılar. |
| `arrivalTime`, `departureTime` | ISO 8601, saat dilimi farkıyla \| `null` | Başlangıçta varış, hedefte ayrılış yok. Gün değişimi (gece yarısı) istemcide saat diliminden hesaplanır. |
| `arrivalBatteryPercent`, `departureBatteryPercent` | tamsayı 0–100 \| `null` | |
| `charge` | nesne \| `null` | Yalnızca `charge` durağında zorunlu: `chargeMinutes`, `chargerPowerKw`, `availableCount` (canlı veri yoksa `null`), `totalCount`, `amenities`, `rating` (`null` olabilir). |
| `legToNext` | `{durationMinutes, distanceKm}` \| `null` | Bir sonraki durağa bacak; hedefte `null`. |

### İstemcinin doğrulaması

Plan veya durak alanlarından biri geçersizse (yüzde aralık dışı, `charge` durağında `charge` yok, `pointIndex`
istekte yok, çizgi 2 noktadan az, plan listesi boş) yanıt **kullanılmaz** ve "Rota planlanamadı" gösterilir.
Tanınmayan `label`, `advantage`, olanak ve müsaitlik değerleri hata değildir (yok sayılır / `unknown`). Üçten
fazla plan gelirse ilk üçü kullanılır.

## Hatalar

| HTTP | `code` | İstemcide |
|---|---|---|
| 422 | `unreachable` | "Bu hedefe mevcut şarj durumuyla ulaşılamıyor" + "Plan seçenekleri" |
| 422 | `no_route` | "Rota planlanamadı" + "Tekrar dene" |
| 422 | `invalid_value` | Aynı (`field` ile) |
| 404 | `vehicle_not_found` | Aynı |
| 5xx, ağ | — | Aynı |

Etkin araç yoksa istek atılmaz; ekran "Rota planlamak için bir araç ekleyin" + "Araç ekle" gösterir.

## Fixture (Debug)

`FixtureRoutePlanBackend` bu uç noktayı bellekte taklit eder: istek DTO'su JSON'a kodlanır, yanıt JSON'u
`RoutePlanResponseDTO`'ya çözülür ve gerçek eşleme kodundan geçer. Araç ve profil araç deposundan okunur.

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
- **Senaryo** (`-onsarjRouteScenario`): `unreachable` (her istek ulaşılamıyor), `slow` (yanıt 4 sn gecikir;
  yükleniyor hali), `evening` (kalkış istekteki günün 18:00'ine alınır; uzun plan gece yarısını geçer, durak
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

Release derlemesinde plan kaynağı `RoutePlanError.unavailable` fırlatır; plan sonucu "Rota planlanamadı" gösterir.

# Durak alternatifleri

`GET /routes/plans/{planId}/stops/{stopIndex}/alternatives`

İstemci: `RoutePlanning.alternatives(for:in:request:)` (Domain), `StopAlternativesResponseDTO` ve
`StopAlternativeMapper` (`Packages/Services/Sources/RoutePlanningService/DTO`). Fixture:
`FixtureRoutePlanBackend+Alternatives` (yalnızca Debug).

Plandaki bir şarj durağının ⋮ menüsü (veya haritada durağa uzun basma) "Durağı düzenle"yi açar. Sayfa bu uç
noktadan durağın yerine geçebilecek istasyonları ister; kullanıcı birini seçince istemci `constraints.replacedStops`'a
yazar ve planı `POST /routes/plan` ile yeniden ister.

**Biçim gerekçesi:** alternatif hesabı, planın kendisini (rota, seçenek, diğer duraklar) ve onu üreten isteği
(araç, başlangıç yüzdesi, kısıtlar) gerektirir. Backend ürettiği planı kimliğiyle kısa süre saklar; istemci isteği
yeniden göndermez ve GET önbelleklenebilir kalır. Bunun için **`planId` yanıt içinde değil, küresel olarak tekil
olmalıdır** (bugünkü örnekteki `plan_1` yalnızca yanıt içinde tekildir). Saklama süresi dolmuşsa `404
plan_not_found` döner; istemci planı yeniden ister. Plan saklanmayacaksa yedek biçim `POST /routes/plan/alternatives`
(`{ "request": …, "planId": …, "stopIndex": … }`) olur; Domain sözleşmesi (`request` parametresi) ikisini de taşır.

`stopIndex` plandaki `stops` dizisinin sırasıdır ve bir `charge` durağını göstermelidir; değilse `422 invalid_value`.

## Yanıt

```json
{
  "alternatives": [
    {
      "station": { "id": "st_063", "name": "Trugo Aksu Kundu Kavşağı", "availability": "available",
                   "network": { "id": "4e0c7a10-0000-4000-8000-000000000002", "name": "Trugo", "logo_url": "https://…/trugo.png" },
                   "coordinate": { "latitude": 36.9350, "longitude": 30.8800 } },
      "chargerPowerKw": 160, "availableCount": 4, "totalCount": 4,
      "amenities": ["food", "cafe", "restroom"], "rating": { "average": 4.3, "count": 28 },
      "tripDeltaMinutes": 3, "detourMinutes": 4, "roadSide": "unknown", "position": "earlier",
      "arrivalBatteryPercent": 23
    }
  ]
}
```

| Alan | Tür | Not |
|---|---|---|
| `station` | nesne | Durak istasyonuyla aynı biçim ve kimlikler (`StationDTO`). |
| `chargerPowerKw`, `availableCount`, `totalCount`, `amenities`, `rating` | | Plan durağındaki `charge` ile aynı anlam ve kurallar; istasyon detayıyla tutarlı. |
| `tripDeltaMinutes` | tamsayı | Durak bu istasyonla değiştirilirse yolculuğun toplam süresindeki fark (negatif: kısalır). **Backend hesaplar**: durak değiştirilmiş planı yeniden hesaplar (sapma dahil). |
| `detourMinutes` | tamsayı ≥ 0 | Rotadan çıkıp istasyona gidip dönmenin süresi. |
| `roadSide` | `same_side` \| `opposite_side` \| `unknown` | İstasyonun gidiş yönüne göre yanı; `opposite_side` U dönüşü gerektirir. **Backend hesaplar** (yol ağı ve sürüş yönü); tanınmayan değer `unknown`. |
| `position` | `earlier` \| `same` \| `later` | Mevcut durağa göre rotadaki yeri; tanınmayan değer `same`. |
| `arrivalBatteryPercent` | tamsayı 0–100 | Durak değiştirilmiş planda bu istasyona varıştaki yüzde. |

**Kurallar:** ulaşılamayan istasyon (durak onunla değiştirilince plan çıkmıyor) **asla dönmez**. Plandaki diğer şarj
istasyonları, kaçınılanlar (`constraints` ve `preferences`) ve boş soketi olmayanlar dönmez. Sıra en küçük
`tripDeltaMinutes`'tan; en çok 8. Bir öğe geçersizse istemci yanıtın tamamını kullanmaz ("Alternatifler yüklenemedi").
Süzgeçler (Yemek, Kafe, WC, Hızlı ≥ 150 kW, Yol yönünde) istemcide yereldir; backend süzmez.

## Hatalar

| HTTP | `code` | İstemcide |
|---|---|---|
| 404 | `plan_not_found` | Plan yeniden istenir |
| 422 | `invalid_value` | "Alternatifler yüklenemedi" + "Tekrar dene" |
| 5xx, ağ | — | Aynı |

## Fixture (Debug)

Fixture planı saklamaz; planı isteğinden ve şarj duraklarından yeniden bulur. Hesap örnektir:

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

Release derlemesinde alternatif kaynağı `RoutePlanError.unavailable` fırlatır; sayfa "Alternatifler yüklenemedi" gösterir.
