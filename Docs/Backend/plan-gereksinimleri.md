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
