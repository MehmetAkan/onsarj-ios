# Backend eksikleri ve soruları (iOS → backend, 2026-12-14)

**Kapsam:** iOS plan bağlantısına (API-6: `POST /plans` → `202`, `GET /plans/{id}/events` SSE, `GET /plans/{id}`,
alternatifler, `eta`/`etd`, `ChargeStop.station`, `constraints`, `avoided_station_ids`, durak alternatifleri,
`Amenity`) başlamadan önce sözleşmede ve test ortamında kalan eksikler. iOS API-6'yı bağlarken backend'in bu listeyi
yukarıdan aşağı kapatması beklenir.

**Kaynaklar:** `onsarj-api.json` (OpenAPI 3.0.3, `info.version` `1.0.0`; v2 içeriği), `api-inceleme.md` (bölüm 11),
`plan-gereksinimleri.md`, iOS Domain modelleri ve ekranları.

**Test ortamı:** `https://testapi.onsarj.co/v1`, 2026-12-14 08:30–08:45 UTC. Yeni bir misafir oturumu ve katalog
aracı (BYD Atto 3, `vehicle_variant_id`) kullanıldı. Hesap, araç ve tercih kaydı yazılmadı, SMS gönderilmedi.
Açılan bütün planlar test sonunda iptal edildi. **Kanıt** sütunlarında yalnızca yol şablonu, durum kodu ve
`X-Request-ID` var; token, telefon numarası, konum ve gövde yok.

**Öncelik:**

| Öncelik | Anlamı |
|---|---|
| **P0 · API-6 blokluyor** | Çözülmeden iOS'ta plan akışı doğru kurulamaz ya da yanlış kurulur |
| **P1 · Yüksek** | API-6 çalışır ama kullanıcı yanlış veya eksik bir şey görür |
| **P2 · Orta** | Belge eksiği ya da başka bir ekranı etkileyen hata |
| **P3 · Düşük** | Ürün verisi veya ileriki ekranlar için gereken alan |

---

## 1. Yönetici özeti

| # | Başlık | Öncelik | Uç nokta / şema | Tür |
|---|---|---|---|---|
| B-01 | `expired` iş durumu sözleşmede yok; başarısız planda sebep yok | P0 | `PlanStatus`, `Plan`, SSE `failed` | Sözleşme + davranış |
| B-02 | Yol ağı olmayan hedef `no_feasible_plan_found` yerine ~35 sn sonra `failed` oluyor | P0 | `POST /plans`, `Feasibility` | Davranış |
| B-03 | Alternatif planla yolculuk başlatılamıyor, durakları düzenlenemiyor | P0 | `Plan.alternatives`, `POST /journeys`, `/charge-stops/{waypoint_index}/alternatives` | Sözleşme (soru) |
| B-04 | SSE'de son olaydan sonra olay geliyor | P0 | `GET /plans/{id}/events` | Davranış |
| B-05 | `POST /plans` için belgelenmemiş istek sınırı var; `429` iki farklı durumu aynı kodla bildiriyor | P0 | `POST /plans` `429` | Sözleşme + davranış |
| B-06 | Misafir plan yapabiliyor (`guest_planning: true`). K-30'la çelişiyor mu? | P0 | `POST /plans`, `app-config.features` | Soru |
| B-07 | SMS (OTP) çalışmıyor; K-30 gereği kayıtlı kullanıcıyla plan sınanamıyor | P0 | `POST /auth/otp/start` | Davranış (bilinen) |
| B-08 | Plan yanıtı çok büyük (396 KB, gzip ile 121 KB) | P1 | `GET /plans/{id}` `geometry` | Sözleşme önerisi |
| B-09 | Bilinmeyen yer kimliği `404` yerine `500` dönüyor | P1 | `GET /places/retrieve/{id}` | Davranış |
| B-10 | `X-Request-ID` başlığı sözleşmede tanımlı değil | P2 | Tüm yanıtlar, SSE | Sözleşme |
| B-11 | `422` `fields` anahtarları tutarsız | P2 | `PUT /me/route-preferences` | Davranış |
| B-12 | `info.version` hâlâ `1.0.0` | P2 | Belge | Sözleşme |
| B-13 | `features` ve `limits` anahtar listesi belgede yok | P2 | `GET /app-config` | Sözleşme |
| B-14 | Plan noktalarında ad `""` dönüyor (`null` olmalı) | P2 | `RoutePoint.name` | Davranış |
| B-15 | Denizdeki hedefte uyarı `no_reachable_charger`; başlangıç ile hedef aynıysa plan kabul ediliyor | P2 | `POST /plans` | Davranış |
| B-16 | `suggest`'te `limit` yok; konum verilmeyince ülke önceliği yok | P2 | `GET /places/suggest` | Sözleşme |
| B-17 | Sunucu kümesinde `expansion_zoom` ve `bbox` yok | P2 | `StationCluster` | Sözleşme |
| B-18 | Olanak, müsaitlik, puan, ağ logosu ve araç görseli verisi boş | P2 | `StationSummary`, `ChargingNetwork`, `VehicleVariant` | Veri |
| B-19 | Ürün alanları: çalışma saatleri, tarife, son şarj, fotoğraf, istasyonu adıyla arama ve diğerleri | P3 | Çeşitli | Sözleşme |

Ayrıca: **bölüm 4**'te test ortamında doğrulanan davranışlar, **bölüm 5**'te dışarıdan sınanamayanlar, **bölüm 6**'da
iOS'un kendi işleri var. Bölüm 6 backend'den bir şey beklemez.

---

## 2. P0: API-6'yı bloklayanlar

### B-01 · `expired` iş durumu sözleşmede yok; başarısız planda sebep yok

- **Uç nokta / şema:** `PlanStatus`, `Plan`, `GET /plans/{id}/events` (`failed` olayı)
- **Mevcut durum:**
  - SSE açıklaması `failed` olayında `{"job_status":"failed" | "expired"}` yazıyor. Ancak `PlanStatus` enum'u yalnızca
    `queued`, `running`, `succeeded`, `failed` ve `cancelled` değerlerini içeriyor.
  - Test ortamında akış `{"job_status": "expired"}` gönderdi. Aynı planda `GET /plans/{id}` `status: "failed"`,
    `feasibility: null`, `result: null` döndü. Ne `warnings`'te ne başka bir alanda sebep var.
  - İstemci "yeniden dene" mi göstermeli, "bu rota planlanamaz" mı, ayırt edemiyor.
- **Beklenen:** İki seçenek var; tercih backend'in.
  1. SSE'deki `job_status` her zaman `PlanStatus` değerlerinden biri olsun. Sebep ayrı bir alanda gelsin:

     ```json
     // event: failed
     {"job_status": "failed", "failure_reason": "timeout"}
     ```

     ```json
     // GET /plans/{id}
     {"status": "failed", "feasibility": null, "failure": {"reason": "timeout", "retryable": true}, "result": null}
     ```

     `failure.reason` için öneri: `timeout`, `internal_error`, `provider_unavailable`. `failure` alanı yalnızca
     `status: failed` olduğunda dolu olur, diğer durumlarda `null`.
  2. Ya da `expired` değeri `PlanStatus` enum'una eklensin ve anlamı yazılsın: kuyrukta mı bekledi, hesap süresini mi
     aştı, yeniden denenebilir mi?
- **iOS'ta etkilenen ekran:** Plan sonucu (yükleniyor ve hata durumu, "Tekrar dene" düğmesi).
- **Kanıt:** `POST /plans` → 202 · `8a573a73-d1e4-4e2c-9df1-e7b3ae98bd6c`; `GET /plans/{id}/events` → 200 ·
  `ad36d19c-7e13-46f4-9b95-0fa493263a1a` (olay 4: `failed` / `expired`); `GET /plans/{id}` → 200 ·
  `c8ddddb5-4e4d-4b96-8bef-bc5b2c55e77a`. İlk denemede de aynı sonuç: `3997bd90-d62a-436a-825c-187fb43f43d5`.

### B-02 · Yol ağı olmayan hedef `failed` oluyor

- **Uç nokta / şema:** `POST /plans`, `Feasibility`, `PlanWarning`
- **Mevcut durum:** Karayoluyla ulaşılamayan bir hedefe (Antalya → Reykjavik) yapılan istekte iş ~35 saniye
  `optimizing` aşamasında kaldı, iki `: ping` geldi, sonra `failed` / `expired` (B-01) oldu. `feasibility` `null`,
  uyarı yok.
- **Beklenen:** Sözleşmede bu durum için uyarı tanımlı (`no_road_route`). İş başarıyla bitmeli ve sonuç hızlı gelmeli:

  ```json
  {"status": "succeeded", "feasibility": "no_feasible_plan_found",
   "result": {"warnings": [{"code": "no_road_route", "message": "…"}], "…": "…"}}
  ```

- **iOS'ta etkilenen ekran:** Plan sonucu ("Bu rota için plan bulunamadı" ile "Bir sorun oldu, tekrar dene"
  ayrımı). Kullanıcı yarım dakika bekleyip hata görüyor.
- **Kanıt:** B-01 ile aynı istekler.

### B-03 · Alternatif planla yolculuk başlatma ve durak düzenleme (soru)

- **Uç nokta / şema:** `Plan.alternatives[]` (`PlanResult`), `POST /journeys`,
  `GET /plans/{id}/charge-stops/{waypoint_index}/alternatives`
- **Mevcut durum:**
  - Plan sonucunda en çok 3 kart var: önerilen plan ve alternatifler. Kullanıcı kaydırıp istediğini seçiyor ve
    "Sürüş"e basıyor.
  - Alternatiflerin kendi kimliği yok. `POST /journeys` yalnızca `plan_id` alıyor, bu da önerilen planı başlatıyor.
  - Sözleşme şöyle diyor: alternatif seçilirse istemci onun duraklarını `constraints.pinned_station_ids` ile yeni plan
    olarak istesin. Bu da şunlara yol açıyor:
    - Kullanıcı gördüğü planı değil, yeniden hesaplanmış bir planı sürüyor. Süre ve saatler değişebilir.
    - Seçimden sonra bir hesap süresi daha bekleniyor (test ortamında ~9 sn).
    - Durak alternatifleri uç noktası "yalnızca önerilen plan için" çalışıyor. Alternatif kartta "Durağı düzenle"
      yapılamıyor.
- **Beklenen (öneri):** Her alternatifin kendine ait, kalıcı bir plan kimliği olsun ve önerilen planla aynı şekilde
  kullanılabilsin:

  ```json
  {"id": "…", "result": {"label": "recommended", "…": "…"},
   "alternatives": [{"plan_id": "9f2c…", "label": "fewest_stops", "comparison": {"…": "…"}, "…": "…"}]}
  ```

  Bu kimlik `GET /plans/{plan_id}`, `POST /journeys {"plan_id": …}` ve
  `/plans/{plan_id}/charge-stops/{waypoint_index}/alternatives` uçlarında kabul edilsin. Başka bir çözüm de olabilir:
  `POST /journeys`'e `{"plan_id": …, "label": "fewest_stops"}` gönderilir, durak alternatiflerine `?label=` eklenir.
  **Soru:** Hangi yolu seçiyorsunuz? Bu karar iOS'taki "Sürüş" ve "Durağı düzenle" akışını belirliyor.
- **iOS'ta etkilenen ekran:** Plan sonucu kartları, Sürüş, Durağı düzenle.
- **Kanıt:** Sözleşme (`Plan.alternatives` açıklaması, `POST /journeys` istek gövdesi, durak alternatiflerinin
  açıklaması). Test ortamında alternatifte `plan_id` alanı yok: `GET /plans/{id}` → 200 ·
  `88043f1a-7622-44a4-a400-baf064bf7689` (1 alternatif, `fewest_stops`).

### B-04 · SSE'de son olaydan sonra olay geliyor

- **Uç nokta / şema:** `GET /plans/{id}/events`
- **Mevcut durum:**
  - Çalışan bir plan iptal edildi. Kaydedilen akışta olay 3 `cancelled`, ardından olay 4 `stage` (`optimizing`,
    `job_status: running`) geldi. Uç olaydan sonra iş yine "çalışıyor" görünüyor.
  - Başka bir planda `stage: verifying` olayı arka arkaya iki kez geldi (olay 4 ve 5). Bu zararsız ama gereksiz.
- **Beklenen:**
  - `completed`, `failed` ve `cancelled` uç olaylardır. Her akışta en fazla bir kez gelirler, her zaman en son
    gelirler ve akış hemen ardından kapanır.
  - Uç olaydan sonra kaydedilen olay yeniden oynatmada da gönderilmez.
  - Aynı aşama arka arkaya tekrarlanmaz.
- **iOS'ta etkilenen ekran:** Plan yükleniyor durumu. İptal edilen plan "hesaplanıyor" durumuna geri dönebilir.
- **Kanıt:** `POST /plans/{id}/cancel` → 200 · `2ca0c705-4614-4d2f-85bd-3897bbca0e89`; `GET /plans/{id}/events` →
  200 · `cc249274-f7ff-4585-ab23-0d847c2d7cd8`. Tekrarlanan aşama: `c08d357d-caae-4a9f-b069-9cb2240cec74`.

### B-05 · `POST /plans` için belgelenmemiş istek sınırı; `429` iki durumu aynı kodla bildiriyor

- **Uç nokta / şema:** `POST /plans`, `RateLimited`
- **Mevcut durum:**
  - Sözleşmede yalnızca "kullanıcı başına aynı anda en çok 3 hesap" kuralı (`429`) yazıyor.
  - Test ortamında, çalışan hiçbir hesap yokken ~1 dakika içindeki 13. `POST /plans` isteği `429 rate_limited` döndü,
    `Retry-After: 6`. Bu sayıya `422` ve `404` ile reddedilen istekler de dahil.
  - Aynı anda gönderilen 3 istek kabul edildi (`202`). Eşzamanlılık sınırı sözleşmede yazıldığı gibi; 4. isteğin
    sonucu gözlenmedi (bölüm 5).
  - "Durağı düzenle"de her değişiklik yeni bir plan isteği demek, "Geri al" da önceki isteği yeniden gönderiyor.
    Hızlı düzenleme yapan bir kullanıcı bu sınıra takılabilir.
- **Beklenen:**
  - İstek hızı sınırı sözleşmeye yazılsın: kaç istek, hangi pencere, `4xx` yanıtlar sayılıyor mu?
  - İki durum ayrı kodla bildirilsin, çünkü istemci ikisinde farklı davranır:

    ```json
    {"error": {"code": "too_many_active_plans", "message": "…", "request_id": "…"}}
    ```

    ```json
    {"error": {"code": "rate_limited", "message": "…", "request_id": "…"}}
    ```

    `too_many_active_plans` gelince istemci eski hesapları iptal edip yeniden dener. `rate_limited` gelince
    `Retry-After` kadar bekler.
  - **Soru:** Bu sınır misafir ve kayıtlı kullanıcı için aynı mı?
- **iOS'ta etkilenen ekran:** Plan sonucu, Durağı düzenle, Geri al.
- **Kanıt:** `POST /plans` → 429 · `f6311f09-b8b8-4bbb-a72d-b0d899ec3cba`, `31cf71fa-25ac-44cd-b38f-7e2118eb0ab7`
  (`Retry-After: 6`). 3 eşzamanlı istek → 202 · `0836b971-d3e9-4461-87e0-b198b26982d6`,
  `58e1daa1-cf3e-499d-b329-abe0730cbbf0`, `4ea36e72-d271-4cee-9049-7700e006e77c`.

### B-06 · Misafirin plan yapabilmesi (K-30 ile ilgili soru)

- **Uç nokta / şema:** `POST /plans`, `GET /app-config` (`features.guest_planning`)
- **Mevcut durum:**
  - iOS ürün kararına (K-30) göre rota planı yalnızca kayıtlı kullanıcıya açık. Misafir "Plan"a basınca kayıt
    modalı açılıyor.
  - Backend misafirin planını kabul ediyor (`202`, plan `feasible`). `app-config` de
    `features.guest_planning: true` döndürüyor.
  - Sözleşmenin genel kuralı da şöyle diyor: istasyon keşfi ve planlama hesapsız çalışır.
- **Soru:** Plan için hangi kural geçerli?
  - (a) Backend misafire açık kalır, iOS kendi kuralıyla engeller. Bu durumda `guest_planning` bayrağının iOS için
    anlamı ne olacak? Android aynı kuralı uygulayacak mı?
  - (b) Backend de misafirin plan isteğini `403 registration_required` ile reddeder.

  iOS her iki durumda da `403 registration_required` gelince kayıt modalını açıyor. Ürün kararı proje sahibinde.
  Backend'den beklenen, iki platformun aynı kuralı uygulamasını sağlamak.
- **Bağlı soru:** `POST /journeys`, `/me/saved-plans` ve `/journeys/{id}/replans` misafire açık mı? Sözleşmede bu uçlar
  için `403` tanımlı değil.
- **iOS'ta etkilenen ekran:** Hedefler'deki "Plan", kayıt modalı.
- **Kanıt:** `POST /plans` (misafir) → 202 · `a5acc839-c9e4-4180-a759-1eb4b4e8bb96`; `GET /app-config` → 200 ·
  `72b80933-ae7d-45ac-93f6-f1f2bfa649f2` (`guest_planning: true`).

### B-07 · SMS (OTP) test ortamında çalışmıyor

- **Uç nokta / şema:** `POST /auth/otp/start`, `POST /auth/otp/verify`
- **Mevcut durum:** Proje ekibinin bildirdiğine göre test ortamında SMS gönderilemiyor. Bu turda SMS gönderen istek
  bilerek atılmadı, yani **doğrulanmadı**. K-30 gereği iOS'ta plan yalnızca kayıtlı kullanıcıya açık. SMS çalışmadığı
  sürece plan akışı uçtan uca (giriş → plan → yolculuk) gerçek bir hesapla sınanamaz. Bağlı açık sorular:
  - var olan numarayla girişte misafir kayıtlarının taşınması (`api-inceleme.md` 7.1.1);
  - OTP `429` yanıtında `Retry-After` (7.1.2).
- **Beklenen:** Test ortamında SMS çalışsın. Ya da yalnızca test ortamında geçerli, sabit kod kabul eden bir test
  numarası tanımlansın ve belgesi verilsin. Numara depoya ve belgelere yazılmaz; ekibe ayrıca iletilir.
- **iOS'ta etkilenen ekran:** Telefon, SMS kodu, kayıt modalı. Plan akışının tamamı.
- **Kanıt:** Doğrulanmadı (bilerek istek atılmadı).

---

## 3. P1–P3: diğer eksikler

### B-08 · Plan yanıtı çok büyük (P1)

- **Uç nokta / şema:** `GET /plans/{id}`, `PlanResult.geometry` (`LineString`)
- **Mevcut durum:**
  - Antalya → Karaman → Gaziantep planının yanıtı 396 KB (gzip ile 121 KB).
  - Bunun ~200 KB'ı önerilen planın `geometry` alanı: 8.493 nokta, 6 ondalık hassasiyet. Alternatifin çizgisi de
    ~198 KB.
  - Sözleşmeye göre `geometry` yalnızca önizleme çizimi için kullanılıyor; navigasyon rotasını Mapbox SDK hesaplıyor.
  - Bağlantı koptuğunda istemci `GET /plans/{id}` ile yokluyor ve her yoklamada bu yanıtın tamamı yeniden geliyor.
    Araçta mobil veri kullanılıyor.
- **Beklenen (öneri, biri yeterli):**
  - `geometry` yerine ya da yanında kodlanmış çizgi verilsin: `"geometry_polyline6": "…"` (Google polyline,
    hassasiyet 6). Bu biçimi Mapbox da kullanıyor.
  - Ya da çizgi önizleme için sadeleştirilsin (ör. ~10 m tolerans) ya da bir sorgu parametresiyle seçilsin:
    `GET /plans/{id}?geometry=full|simplified|none`.
  - İş `succeeded` olmadan `result` boşken yanıt zaten küçük; bu yüzden yalnızca sonuç yanıtı etkileniyor.
- **iOS'ta etkilenen ekran:** Plan sonucu (yükleme süresi ve veri kullanımı).
- **Kanıt:** `GET /plans/{id}` → 200 · `d188bac3-0a55-4650-afb7-6c24a4932890` (gzip'siz),
  `cd106d5f-5622-4e2b-a143-ad8cc8108c53` (gzip).

### B-09 · Bilinmeyen yer kimliği `500` dönüyor (P1)

- **Uç nokta / şema:** `GET /places/retrieve/{id}`
- **Mevcut durum:** Sözleşme `404` diyor, test ortamı `500 internal_error` döndürüyor. Bu madde `api-inceleme.md`
  10.5'ten beri açık.
- **Beklenen:**

  ```json
  // 404
  {"error": {"code": "not_found", "message": "…", "request_id": "…"}}
  ```

- **iOS'ta etkilenen ekran:** Arama → Hedefler. Hedefler, plan isteğinin başlangıç noktası.
- **Kanıt:** `GET /places/retrieve/{id}` → 500 · `50982886-fc3c-4f94-a0a6-46a93ca3ea49` (önceki tur:
  `464081b9-c982-42d4-bf5a-63386bc4e54b`).

### B-10 · `X-Request-ID` başlığı sözleşmede tanımlı değil (P2)

- **Uç nokta / şema:** Tüm yanıtlar ve SSE akışı
- **Mevcut durum:** Genel kurallar her yanıtın `X-Request-ID` taşıdığını söylüyor. Test ortamında da her yanıtta var,
  SSE dahil. Ancak `components.headers` boş ve hiçbir yanıtta bu başlık tanımlı değil. iOS bu değeri günlüğe yazıyor ve
  destek kaydında kullanıyor.
- **Beklenen:** `components.headers.XRequestId` tanımlansın (`string`, örnek UUID) ve her yanıtta (SSE `200` dahil)
  `$ref` ile kullanılsın. `Error.request_id` ile aynı değer olduğu yazılsın.
- **Kanıt:** Sözleşme (0 başvuru). Test ortamında başlık var: `GET /plans/{id}/events` → 200 ·
  `c08d357d-caae-4a9f-b069-9cb2240cec74`.

### B-11 · `422` `fields` anahtarları tutarsız (P2)

- **Uç nokta / şema:** `PUT /me/route-preferences`, `Error.fields`
- **Mevcut durum:** Aynı gövdede hata, alanın adına göre farklı anahtarla dönüyor: `fields.avoided_station_ids`,
  `fields.preferences`, `fields.preferences.avoided_station_ids`. `POST /plans` ise tutarlı (`fields.start_soc_fraction`,
  `fields.via`, `fields.departure_time`, `fields.vehicle`). Bu turda tercih kaydı yazılmadı; kanıt önceki turdan.
- **Beklenen:** Anahtar her zaman gövdedeki alanın yolu olsun:

  ```json
  {"error": {"code": "validation_failed", "fields": {"avoided_station_ids": "en çok 50 istasyon"}, "…": "…"}}
  ```

- **iOS'ta etkilenen ekran:** Plan seçenekleri, Şarj ağları. API-6'da `avoided_station_ids` buraya taşınıyor.
- **Kanıt (önceki tur):** `c1b218d7-4540-4c84-89b2-ae07d079b9a1`, `6e2f16f4-4b72-4edb-b71c-0e9db4d8bb12`,
  `4303e2c9-1568-4b63-81e0-ef3dc6566c77`.

### B-12 · `info.version` hâlâ `1.0.0` (P2)

- **Mevcut durum:** Sözleşme v2 içeriğine geçti ama `info.version` değişmedi. `app-config.api_version` `v1` dönüyor.
- **Beklenen:** Her sözleşme teslimatında `info.version` artırılsın (ör. bu sürüm `1.1.0`). Dosya her zaman aynı adla
  (`onsarj-api.json`) gelsin. Kırıcı değişiklikler belgenin başına kısa bir değişiklik notu olarak yazılsın.
- **Kanıt:** Sözleşme; `GET /app-config` → 200 · `72b80933-ae7d-45ac-93f6-f1f2bfa649f2`.

### B-13 · `features` ve `limits` anahtar listesi belgede yok (P2)

- **Uç nokta / şema:** `AppConfig.features` (`additionalProperties: boolean`), `AppConfig.limits`
- **Mevcut durum:** Test ortamı 8 özellik döndürüyor: `driving_profiles`, `elevation_aware_energy`,
  `guest_planning`, `live_availability`, `pricing`, `push_notifications`, `saved_plans`, `station_ratings`. Sınırlar
  4 tane: `max_profiles` 10, `max_saved_places` 50, `max_saved_plans` 50, `max_vehicles` 10. Hiçbiri sözleşmede
  tanımlı değil. iOS, yanıtta olmayan bir özellik anahtarını kapalı sayıyor.
- **Beklenen:** İki alan da adlandırılmış özelliklerle tanımlansın, her anahtarın anlamı ve hangi ekranı açıp
  kapattığı yazılsın. Yeni anahtar eklenebilir kuralı korunsun.
- **Kanıt:** `GET /app-config` → 200 · `72b80933-ae7d-45ac-93f6-f1f2bfa649f2`.

### B-14 · Plan noktalarında ad `""` dönüyor (P2)

- **Uç nokta / şema:** `PlanResult.waypoints[].name` (`RoutePoint.name`, zorunlu `string`)
- **Mevcut durum:** İstekte `Waypoint.name` verilmezse başlangıç, ara nokta ve hedefin adı `""` dönüyor. Genel kural
  "bilinmeyen değer `null` döner" diyor.
- **Beklenen:** `RoutePoint.name` `nullable` olsun ve bilinmeyende `null` dönsün. İstekte verilen ad olduğu gibi geri
  dönsün. (iOS adı her zaman gönderecek; bkz. bölüm 6.)
- **Kanıt:** `GET /plans/{id}` → 200 · `88043f1a-7622-44a4-a400-baf064bf7689`.

### B-15 · Uç durumlarda plan sonucu (P2)

- **Uç nokta / şema:** `POST /plans`, `PlanWarning`
- **Mevcut durum:**
  - Hedef denizdeyse sonuç `no_feasible_plan_found` ve uyarı `no_reachable_charger`. Asıl sebep yolun olmaması
    (`no_road_route`).
  - Başlangıç ile hedef aynıysa istek kabul ediliyor ve 0 duraklı, `feasible` bir plan dönüyor.
- **Beklenen:**
  - Karayoluna bağlanamayan noktada `no_road_route` dönsün.
  - Başlangıç ile hedef aynıysa (ör. < 50 m) `422`, `fields.destination` ile reddedilsin. Ya da bu davranış sözleşmeye
    yazılsın.
- **Kanıt:** Deniz: `POST /plans` → 202 · `c100aae8-9aeb-4601-8f06-04cfa5e0dc0f`. Aynı nokta: `POST /plans` → 202 ·
  `c4e4cd8a-d03b-4117-a8b7-76ecc6bf05ff`.

### B-16 · Yer önerileri: `limit` yok, ülke önceliği yok (P2)

- **Uç nokta / şema:** `GET /places/suggest`
- **Mevcut durum:**
  - `limit` parametresi sözleşmede yok. `limit=3` yok sayılıyor ve 8 sonuç dönüyor.
  - Konum gönderilmeyince "Ankara" aramasında ilk sonuç Londra'da bir işletme; 8 sonuçtan yalnızca biri Türkiye'de.
    iOS konum izni varsa koordinat gönderiyor, ama izin yoksa ya da konum alınamazsa kullanıcı bu listeyi görüyor.
  - `api-inceleme.md` 10.5'teki "öneride ad tekrarı" bu turda gözlenmedi. Düzeldiyse lütfen doğrulayın.
- **Beklenen:**
  - `limit` (1–10, varsayılan 8) eklensin.
  - Konum yokken `app-config.country_codes` ya da `Accept-Language` bölgesine göre ülke önceliği uygulansın. Ya da bunun
    için bir `country` parametresi eklensin.
- **Kanıt:** `GET /places/suggest` → 200 · `7af7ee74-7926-42db-a4c0-2682bc5a3eae` (konumsuz, `limit=3`, 8 sonuç);
  `b6ef3e57-5c13-45b1-87fd-9d11629dfdeb` (ad tekrarı yok).

### B-17 · Sunucu kümesinde `expansion_zoom` ve `bbox` yok (P2)

- **Uç nokta / şema:** `GET /stations/map`, `StationCluster` (`count`, `longitude`, `latitude`)
- **Mevcut durum:** Kümeye dokunulunca haritanın hangi yakınlaştırmaya ya da alana gideceği bilinmiyor; istemci
  tahmin ediyor (`api-inceleme.md` 9.4).
- **Beklenen:**

  ```json
  {"count": 42, "longitude": 30.71, "latitude": 36.89, "expansion_zoom": 11,
   "bbox": [30.60, 36.80, 30.82, 36.97]}
  ```

- **Kanıt:** `GET /stations/map` → 200 · `88de93f6-3888-41d5-be78-5d19ad7d126e`.

### B-18 · Boş gelen veri alanları (P2)

Alanlar sözleşmede ve yanıtta var, ama değerleri boş. Bağlanınca ekranlarda bir şey değişmiyor.

| Alan | Test ortamında | Etkilenen ekran | Kanıt |
|---|---|---|---|
| `StationSummary.amenities`, `StationDetail.amenities` | Hep `[]`; `amenities=cafe` süzgeci 0 sonuç | Durak kartı, detay "Olanaklar", süzgeçler | `GET /stations/nearby` → 200 · `ce0065ae-7563-49da-a72c-e5282871341c` |
| `available_evse_count` | Hep `null` (`live_availability: false`) | Liste "2/4", pin "kısmen dolu", durak kartı | Aynı |
| `rating` | Hep `null` | Durak kartı, detay | Aynı |
| `status` | Hep `unknown` | Pin rengi | Aynı |
| `ChargingNetwork.logo_url`, `network_logo_url` | 177 ağın hiçbirinde yok | Ağ listesi, durak kartı | `GET /charging-networks` → 200 · `5c371cad-fc64-4651-a01b-5ec32b10ede7` |
| `VehicleVariant.image_url` | `null` (BYD Atto 3) | Araç kartı, garaj | `GET /vehicle-catalog/{id}` → 200 · `e5c8e1f0-db8e-4c56-a25b-3171465cbeb9` |

**Soru:** Bu alanlar hangi kaynaktan ve ne zaman dolacak? Olanaklar için sözleşme, EPDK ve OCM kaynaklarının olanak
vermediğini yazıyor. Yayına kadar boş kalacaksa iOS ilgili bölümleri gizleyecek.

### B-19 · Ürün alanları (P3)

Sözleşmede yok. Ekranlarda yer ayrıldı ya da tasarımda var. Ayrıntı `api-inceleme.md` 11.6'da.

| Konu | Beklenen alan (öneri) | Ekran |
|---|---|---|
| Çalışma saatleri | `StationDetail.opening_hours` (gün → aralıklar, `time_zone` ile), `is_24_7` | İstasyon detayı |
| Tarifeler ve fiyat | `StationDetail.tariffs[]` (`connector_type`, `price_per_kwh`, `currency`) — `features.pricing` ile | İstasyon detayı |
| Son başarılı şarj | `StationDetail.last_successful_charge_at` | İstasyon detayı |
| İstasyon fotoğrafı | `StationDetail.photos[]` (`url`, `attribution`) | İstasyon detayı |
| İstasyonu adıyla arama | `GET /stations/search?q=` ya da `places/suggest` yanıtına istasyonlar | Arama |
| Marka logosu | `VehicleBrand.logo_url` | Araç kataloğu |
| E-posta | `User.email` (`PATCH /me` ile) | Hesap |
| Kısa destek kimliği | `User.support_code` (ör. 8 karakter) | Hesap, destek |
| Nominal batarya kapasitesi | `VehicleVariant.nominal_capacity_kwh` (`battery_capacity_kwh` kullanılabilir kapasite mi?) | Garaj, araç adı |
| Konnektör düzenleme | `UserVehicleUpdate.connectors` | Araç düzenle |
| `consumption_multiplier` | Açıklama: aralık ve anlam | Sürüş profilleri |
| Standart profilin kimliği | Belgede tanım | Sürüş profilleri |
| Telefon doğrulama kuralı | `otp/start` `422` kuralları | Telefon ekranı |
| Adı boş kayıtlı hesap | `full_name` `null` iken akış | Ad ekranı |

---

## 4. Test ortamında doğrulananlar (backend'den bir şey beklenmiyor)

Plan bağlantısı için sağlam görünen davranışlar. Değişirse iOS'a haber verin.

| Davranış | Sonuç | Kanıt |
|---|---|---|
| `POST /plans` | `202`, `Location` başlığı, `status: queued` | `a5acc839-c9e4-4180-a759-1eb4b4e8bb96` |
| SSE olay sırası | `queued` → `stage` (`routing`, `optimizing`, `verifying`) → `completed` (`plan_id`, `feasibility`); her olayda `id`; `Content-Type: text/event-stream`; uç olaydan sonra akış kapanıyor | `c08d357d-caae-4a9f-b069-9cb2240cec74` |
| `: ping` | Uzun hesapta geliyor | `ad36d19c-7e13-46f4-9b95-0fa493263a1a` |
| Bitmiş planda akış | Tüm olaylar baştan oynatılıyor | `d7a3bb6f-cdf8-4114-8e2c-e687d5a8b8c0` |
| `Last-Event-ID: 3` | Yalnızca 4–6 geliyor; `99` → boş akış, `200` | `f39b68bc-b883-43ed-80f6-e10e1bc7e5ab`, `5dbce20a-b0dd-4c5c-b5a7-d68cddf13a70` |
| Bilinmeyen planda akış | `404 not_found` | `66682c3a-8ede-4346-b301-2fe7455a9bcf` |
| Hesap süresi | Antalya → Karaman → Gaziantep ~9 sn | `c08d357d-…` |
| `GET /plans/{id}` | `feasible`; 5 durak, her durakta `station`; 1 alternatif (`fewest_stops`, `fewer_stops`); `expires_at` = oluşturma + 24 saat | `88043f1a-7622-44a4-a400-baf064bf7689` |
| İptal (çalışırken) | `200`, `status: cancelled`, `result: null` | `2ca0c705-4614-4d2f-85bd-3897bbca0e89`, `3de7dccb-c457-4ebd-b715-0b62c632ed0a` |
| İptal (bitmiş) | `200`, durum değişmiyor (`succeeded`) | `951e63e8-7fab-458c-97c2-ab44179b1575` |
| Doğrulama hataları | `start_soc_fraction: 0`, iki araç kimliği, araç kimliği yok, 6 ara nokta, koordinat dışı, rezerv altı varış, geçmiş `departure_time` → hepsi `422` ve doğru `fields` | `e339f18d-…`, `00fe6247-…`, `2b74bc50-…`, `86da04d2-…`, `184df9ae-…`, `d551e133-…`, `b2d8ce3e-…` |
| Bilinmeyen alan | `400 invalid_json` (sözleşmeyle uyumlu) | `30bb0649-cae5-438f-8f8a-43fcb740777f` |
| Bilinmeyen araç | `vehicle_variant_id` ve `user_vehicle_id` → `404` | `80145b72-…`, `804d49f1-…` |
| Token yok | `401 unauthenticated` | `386a1d1c-0863-4d76-9b8d-7e4412ebc5a1` |
| Düşük başlangıç seviyesi | `no_feasible_plan_found` + `start_below_reserve` | `dd7ea945-3355-4786-a3c1-0e37939bec95` |
| `Idempotency-Key` | Aynı anahtar ve gövde → aynı plan; farklı gövde → `409 idempotency_key_reused` | `816df114-…`, `9a17f3ca-…`, `dadab41e-9c01-4f56-83b1-68dfd1884735` |
| Durak alternatifleri | 6 sonuç; `limit=2` → 2; `min_power_kw=150` süzüyor; `limit` 0 ya da 21 → `422`; bilinmeyen olanak → `422`; başlangıç, ara nokta ya da olmayan indeks → `404` | `89537c98-…`, `70f25f3c-…`, `fa845dae-…`, `b0272cb5-…`, `ddf499c3-…`, `8666e5cd-…`, `50c946b8-…`, `b527455c-…`, `317111b3-…` |

Plan ekleri 1–6'nın (`eta`/`etd`, `label`/`comparison`, `ChargeStop.station`, `constraints`, `avoided_station_ids`,
`Amenity`) önceki doğrulaması `plan-gereksinimleri.md`'de; bu turda yeniden yazılmadı.

---

## 5. Doğrulanmadı (dışarıdan sınanamadı ya da bilerek sınanmadı)

| Konu | Neden | Backend'den istek |
|---|---|---|
| `410 plan_expired` | Plan 24 saat saklanıyor | Örnek bir süresi dolmuş plan kimliği ya da kısa saklama süreli test ayarı |
| Durak alternatiflerinde "ulaşılamayan dönmez" | Dışarıdan ayırt edilemiyor | Doğrulandığına dair not |
| Akışın 2 dakikada kapanması ve yeniden bağlanma | Hesaplar 2 dakikadan kısa sürdü | — |
| Çalışan akışta `Last-Event-ID` ile devam | Yalnızca bitmiş planda sınandı | — |
| Aynı anda 4. hesap → `429` | Test ortamını yormamak için en çok 3 eşzamanlı istek gönderildi; sınır gözlenmedi | B-05'teki kod ayrımı |
| `503 planner_busy` | Oluşturulamadı | — |
| `/journeys/*` uçları | API-6 kapsamı dışında, yazma yapılmadı | B-03 ve B-06'daki sorular |
| OTP / SMS | Bilerek SMS gönderilmedi | B-07 |

---

## 6. iOS tarafı notları (backend'den bir şey beklenmiyor)

Bunlar API-6 sırasında iOS'un kendi yapacağı işler. Backend listesine dahil değil.

- **`avoided_station_ids` gönderimi:** `PUT /me/route-preferences` nesnenin tamamını değiştiriyor. iOS şu an
  `avoided_station_ids` göndermiyor, bu yüzden başka bir istemcinin kaydettiği istasyonları silebilir
  (`api-inceleme.md` 11.4/2). Kalıcı kaçınılan istasyonlar cihazdan backend'e taşınınca alan her istekte
  gönderilecek.
- **Nokta adları:** `POST /plans`'ta başlangıç, ara nokta ve hedef için `Waypoint.name` her zaman gönderilecek
  (B-14'ten bağımsız).
- **`Idempotency-Key`:** Her plan isteği yeni bir UUID ile gönderilecek, ağ hatasında aynı anahtarla yeniden
  denenecek.
- **SSE:** Tanınmayan `event` adı ve `stage` değeri yok sayılacak. Bağlantı koparsa `Last-Event-ID` ile yeniden
  bağlanılacak; uygulama öne dönünce `GET /plans/{id}` çağrılacak.
- **`429` ve `Retry-After`:** `Retry-After` kadar beklenecek; kullanıcıya "biraz sonra tekrar deneyin" gösterilecek.
- **Uyarılar:** `vehicle_data_estimated`, `weather_not_modeled` ve `live_availability_unknown` neredeyse her planda
  geliyor; hangilerinin kullanıcıya gösterileceği ayrıca kararlaştırılacak.
- **K-30:** B-06'nın cevabı ne olursa olsun, iOS'ta plan kayıtlı kullanıcıya açık kalır; `403 registration_required`
  gelince kayıt modalı açılır.
