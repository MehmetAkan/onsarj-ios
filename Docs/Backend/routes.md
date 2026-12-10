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
| `POST` | `/routes/plan` | Noktalar, araç, profil, başlangıç yüzdesi, kalkış, tercihler | `200` Alternatifler |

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
  "preferences": { "chargeStops": "optimal", "avoid": ["tolls"], "preferredNetworks": ["net_zes"], "avoidedNetworks": [] }
}
```

| Alan | Tür | Not |
|---|---|---|
| `points` | dizi, ≥ 2 | Sıralı: başlangıç, ara duraklar, hedef. "Benim konumum" isteğin anındaki koordinatla gider. |
| `points[].type` | `currentLocation` \| `place` \| `station` | `station` ise `stationId` dolu. |
| `vehicleId`, `drivingProfileId` | dizge | Etkin araç ve etkin sürüş profili ([vehicles.md](vehicles.md)). |
| `startBatteryPercent` | tamsayı 0–100 | Ana sayfadaki araç kartının yüzdesi. |
| `departureTime` | ISO 8601, saat dilimi farkıyla | Cihazın saat dilimi; yanıttaki saatler buna göre hesaplanır. |
| `preferences` | nesne | [route-preferences.md](route-preferences.md) ile aynı biçim. `chargeStops`: `optimal` \| `fewer` \| `fewest`. |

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
                       "network": { "id": "net_zes", "name": "ZES", "logoUrl": "https://…/zes.png" },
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
| `station` | nesne \| `null` | Yalnızca `charge`; [stations.md](stations.md)'deki liste öğesiyle aynı biçim, aynı kimlikler. İstemci aynı DTO ve eşlemeyle çözer (`StationDTO` hedefi: `StationDTO`, `StationMapper`); eşlenemeyen istasyon planı geçersiz kılar. |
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
- Değerler örnektir; gerçek rota veya gerçek şarj süresi değildir.

Release derlemesinde plan kaynağı `RoutePlanError.unavailable` fırlatır; plan sonucu "Rota planlanamadı" gösterir.

