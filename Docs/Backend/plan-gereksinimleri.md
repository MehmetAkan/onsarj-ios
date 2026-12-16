# Plan API gereksinimleri (iOS → backend, 2026-12-13)

Backend'e iletilen plan ekleri. Adlar öneridir; backend farklı adlandırdıysa sözleşmedeki ad esastır.

| # | Ek | Bekleyen ekran |
|---|---|---|
| 1 | `PlanCreate.departure_time`; `RoutePoint.eta` / `etd` | Durak listesi, "Gün 2" |
| 2 | `alternatives` (en çok 3); `PlanResult.label` (`recommended`/`fastest`/`fewest_stops`), `comparison` (`delta_duration_s`, `delta_distance_m`, `advantage`: `energy_saving`/`fewer_stops`/`faster`) | Plan sonucu kartları |
| 3 | `ChargeStop.station` (`StationSummary`); `StationSummary.available_evse_count` (nullable), `amenities`, `rating` (`average`, `count`) | Durak kartları, harita "2/4" |
| 4 | `PlanCreate.constraints`: `replace_stations` [{`original_station_id`, `replacement_station_id`}], `avoid_station_ids`, `pinned_station_ids`, `min_stop_duration_s` {station_id: s}, `depart_soc_fraction` {station_id: f}, `same_side_only`; hepsi sert kısıt; `PlanRequest`'te çözülmüş hali | Durağı düzenle |
| 4b | `RoutePreferences.avoided_station_ids` (≤50, sert); `GET /me/route-preferences` yanıtında `updated_at` (kayıt yoksa null) | Plan seçenekleri |
| 5 | `GET /plans/{id}/charge-stops/{waypoint_index}/alternatives` (`limit`, `amenities`, `min_power_kw`, `same_side_only`) → `station`, `trip_delta_s`, `detour_s`, `road_side` (`same_side`/`opposite_side`/`unknown`), `position` (`earlier`/`same`/`later`), `arrive_soc_fraction`; ulaşılamayan dönmez, `trip_delta_s` sıralı, süresi dolmuş plan 410 | Durağı düzenle |
| 6 | `Amenity` enum: `food`, `cafe`, `restroom`, `wifi`, `shopping`, `parking`, `hotel`, `playground`; özet ve detayda `amenities`; `nearby` ve durak alternatiflerinde `amenities` süzgeci | Detay, süzgeçler |

Kabul: OpenAPI doğrulayıcıdan hatasız; Antalya → Karaman → Gaziantep planında her durakta eta/etd; en az bir alternatif label + comparison ile; ChargeStop.station dolu; constraints yeni planda görünüyor, sağlanamazsa `no_feasible_plan_found`; alternatifler ulaşılamayanı döndürmüyor; avoided_station_ids kaydediliyor ve planda kullanılmıyor.

## Durum (2026-12-14)

Kaynak: backend'in teslim ettiği sözleşme (`onsarj-api-v2.json` olarak geldi, esas belge `onsarj-api.json`'a yazıldı) ve test ortamı (`testapi.onsarj.co`, misafir
oturumu, `vehicle_variant_id` ile BYD Atto 3, Antalya → Karaman → Gaziantep, başlangıç %80). Ayrıntı ve tüm
`X-Request-ID`'ler: `api-inceleme.md` bölüm 11.

| # | Belgede | Test ortamında | Durum |
|---|---|---|---|
| 1 | Var: `PlanCreate.departure_time`, `PlanRequest.departure_time` (çözülmüş), `RoutePoint.eta` / `etd` | Doğrulandı: başlangıçta yalnızca `etd` (= `departure_time`), hedefte yalnızca `eta`, ara ve şarj noktalarında ikisi; şarj durağında `etd = eta + stop_duration_s` (`14d1214e-f5dd-4bd2-ab75-429142f4d71c`) | Çözüldü |
| 2 | Var: `Plan.alternatives` (en çok 2; önerilenle birlikte 3), `PlanResult.label`, `comparison` (`delta_duration_s`, `delta_distance_m`, ek olarak `delta_charge_stop_count`, `advantage`) | Doğrulandı: önerilen `label: recommended`, `comparison: null`; bir alternatif `fewest_stops` + `advantage: fewer_stops` (`14d1214e-…`) | Çözüldü |
| 3 | Var: `ChargeStop.station` (`StationSummary`, nullable), `available_evse_count` (nullable), `amenities`, `rating` (`RatingBrief`: `average`, `count`; oy yoksa `null`) | Doğrulandı: 5 durağın hepsinde `station` dolu; `available_evse_count` hep `null` (canlı veri yok), `amenities` hep boş, `rating` hep `null` (`14d1214e-…`) | Çözüldü (veri boş) |
| 4 | Var: `PlanCreate.constraints` (`PlanConstraints`, altı alanın hepsi; sert kısıt), `PlanRequest.constraints` | Doğrulandı: `replace_stations` (`66a6238c-d90c-4103-a586-4b09a3eff657`), `avoid_station_ids` (`5ad5a782-1c76-4c02-a9bb-43861d0766a1`), `pinned_station_ids` (`c3d98380-0e37-4453-bd18-61eee9a54f1d`), `min_stop_duration_s` (`5525ae49-ced8-48aa-a53c-79eb19e03056`), `depart_soc_fraction` (`3578255f-4108-4721-a167-f18e2ecc2c59`), `same_side_only` (`b6582369-1bd7-48fe-8302-b6aed6fd4752`); bilinmeyen sabit istasyon → `no_feasible_plan_found` + `constraint_station_unavailable` (`ae5d21e2-2a70-41c2-96a9-46af93091a26`); aynı istasyon hem kaçın hem sabit → `422` (`f6ad4f78-a1fc-4f6a-b2ba-0ec9c0e0c50e`) | Çözüldü |
| 4b | Var: `RoutePreferences.avoided_station_ids` (≤50), `GET`/`PUT` yanıtı `StoredRoutePreferences` (`updated_at`, kayıt yoksa `null`) | Doğrulandı: kayıt yokken `updated_at: null` (`19a7a9ea-44a8-40f2-91ff-82a6a77e0734`); kaydedilip okunuyor, tekrar atılıyor (`cc42e670-47f9-4798-8674-d1a957fbeeb0`, `8918731d-d97c-4c92-9de6-db8abd00e256`); 51 → `422` (`4303e2c9-1568-4b63-81e0-ef3dc6566c77`); kayıtlı istasyon planda kullanılmıyor (`c7ded83d-9312-4296-ab73-041dd5cf4f86`) | Çözüldü |
| 5 | Var: `GET /plans/{id}/charge-stops/{waypoint_index}/alternatives` (`limit`, `amenities`, `min_power_kw`, `same_side_only`); `ChargeStopAlternative` istenen alanlar + `depart_soc_fraction`, `charge_duration_s`, `power_kw`; `410` | Doğrulandı: 6 alternatif, `trip_delta_s` sıralı, mevcut duraklar yok, `same_side_only` yalnızca `same_side` döndürüyor (`5f999b2a-1982-4190-bd0b-0e32e19ece05`, `1ff8cea7-1da6-4234-bfc1-5fff137d2902`); şarj durağı olmayan indeks `404` (`13d59e28-ea83-43df-b078-0ec5af848c6a`). "Ulaşılamayan dönmez" ve `410` doğrudan sınanamadı | Çözüldü |
| 6 | Var: `Amenity` (istenen sekiz değer), özet ve detayda `amenities`, `nearby` ve durak alternatiflerinde `amenities` süzgeci | Doğrulandı: alan her yanıtta var, değer boş; `amenities=cafe` → 0 sonuç (`ea0f04ad-3dc8-4d2f-9335-42e7ff1d9045`); bilinmeyen değer → `422` (`25472726-1763-4543-8dd2-8e9c8c2bbe4c`). Belge, kaynakların (EPDK, OCM) olanak vermediğini yazıyor | Çözüldü (veri boş) |

**Kabul ölçütleri:**
- OpenAPI doğrulaması hatasız. Yerel betikle denetlendi (bölüm 11.1): JSON, anahtarlar, `$ref`, yol parametreleri, `required`.
- Her durakta `eta` ve `etd` var.
- Bir alternatif `label` ve `comparison` taşıyor.
- `ChargeStop.station` dolu.
- `constraints` yeni planda görünüyor; sağlanamayan kısıtta `no_feasible_plan_found` dönüyor.
- Alternatiflerde mevcut duraklar yok.
- `avoided_station_ids` kaydediliyor ve planda kullanılmıyor.

Hepsi sağlandı. Tek istisna: "ulaşılamayan istasyon dönmez" kuralını dışarıdan sınamak mümkün olmadı.
