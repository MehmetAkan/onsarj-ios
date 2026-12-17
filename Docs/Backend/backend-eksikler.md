# Backend eksikleri (iOS → backend, sürekli liste)

Bu belge, iOS'un backend'de bulduğu ve henüz kapanmamış eksikleri tutar. Yeni bir eksik bulununca bu belgeye eklenir;
backend kapattığında madde canlı ortamda doğrulanır ve "Kapananlar" tablosuna taşınır. Önceki tur
[backend-eksikler-2026-12.md](backend-eksikler-2026-12.md)'de (2026-12-14, B-01–B-19); o belge değişmez, numaralar
buradan devam eder.

**Sözleşme:** [onsarj-api.json](onsarj-api.json), `info.version` **1.4.0** (2026-12-16).
**Test ortamı:** `https://testapi.onsarj.co/v1`.

## Nasıl eklenir

Her madde bir başlık ve şu alanlarla yazılır. **Kanıt** alanında yalnızca yol şablonu, durum kodu ve `X-Request-ID`
bulunur; token, telefon numarası, konum ve gövde yazılmaz.

```markdown
### B-NN · Kısa başlık (P0–P3)

- **Uç nokta / şema:** …
- **Mevcut durum:** sözleşmede ne yazıyor, test ortamında ne oluyor
- **Beklenen:** …
- **iOS'ta etkilenen ekran:** …
- **Kanıt:** `GET /…` → 200 · `<X-Request-ID>` (tarih)
```

| Öncelik | Anlamı |
|---|---|
| **P0** | Çözülmeden ilgili akış doğru kurulamaz |
| **P1** | Akış çalışır ama kullanıcı yanlış veya eksik bir şey görür |
| **P2** | Belge eksiği ya da başka bir ekranı etkileyen hata |
| **P3** | Ürün verisi veya ileriki ekranlar için gereken alan |

---

## Açık maddeler

| # | Başlık | Öncelik | Uç nokta / şema |
|---|---|---|---|
| B-18 | Boş gelen veri alanları (önceki turdan, kısmen kapandı) | P2 | `StationSummary`, `ChargingNetwork`, `VehicleVariant` |
| B-20 | İstasyon özetinde `amenities` hep boş, detayda dolu | P2 | `GET /stations/map`, `GET /stations/nearby` |
| B-21 | İstasyon detayında olanaklar her istasyonda aynı | P2 | `GET /stations/{id}` |

### B-18 · Boş gelen veri alanları (P2, önceki turdan)

- **Uç nokta / şema:** `StationSummary`, `ChargingNetwork.logo_url`, `VehicleVariant.image_url`
- **Mevcut durum (2026-12-16):**
  - Sözleşme 1.3.0 "şarj ağında `logo_url` dolu" diyor. Test ortamında 191 ağın yalnızca 7'sinde logo var. İstasyon
    özetlerinde `network_logo_url` İstanbul'da 50 istasyondan 23'ünde, Ankara'da 14'ünde, Antalya'da 18'inde dolu.
  - Katalogdaki 100 varyantın hiçbirinde `image_url` yok. `make_logo_url` hepsinde dolu,
    `nominal_battery_capacity_kwh` 99'unda dolu.
  - `available_evse_count` ve `rating` hep `null`, `status` hep `unknown`. `live_availability: false` olduğu için
    beklenen davranış; canlı veri ne zaman gelecek, bilgi bekleniyor.
- **Beklenen:** Ağ logolarının tamamlanması ya da logosu olmayan ağların sözleşmede belirtilmesi. Araç görsellerinin
  ne zaman dolacağı (K-24).
- **iOS'ta etkilenen ekran:** Ağ listesi, durak kartı, istasyon pini, araç kartı, garaj. Değer yoksa iOS genel simge
  gösteriyor, ekran bozulmuyor.
- **Kanıt:** `GET /charging-networks` → 200 · `c752ddb5-11b6-4598-a1bf-a6bc8255c5a1`; `GET /vehicle-catalog` → 200 ·
  `495dc8ef-2f88-433c-b230-01ff03b5031a`; `GET /stations/nearby` → 200 · `9801c5e4-2b82-451b-9cbd-b28ccc586f33`,
  `e2334d0f-c3f4-40e7-9e3f-ac8e2fa2c480`, `cc0d342b-b554-458b-881e-5f20f57437a8` (2026-12-16).

### B-20 · İstasyon özetinde `amenities` hep boş, detayda dolu (P2)

- **Uç nokta / şema:** `StationSummary.amenities` (`GET /stations/nearby`, `GET /stations/map`)
- **Mevcut durum:** Sözleşme 1.3.0 "`amenities` artık OpenStreetMap verisiyle dolu" diyor. İstanbul, Ankara ve
  Antalya'da 50'şer istasyonluk yakındakiler yanıtında hiçbir özette olanak yok. Aynı istasyonların detayında
  `amenities` dolu.
- **Beklenen:** Özetteki `amenities`, detaydakiyle aynı değeri taşısın. `amenities=` süzgeci de bu veriye göre
  çalışsın.
- **iOS'ta etkilenen ekran:** Yakındaki istasyonlar kartı, olanak süzgeçleri, plan durak kartı.
- **Kanıt:** `GET /stations/nearby` → 200 · `9801c5e4-2b82-451b-9cbd-b28ccc586f33` (özetler boş);
  `GET /stations/{id}` → 200 · `d541966d-f72e-4d17-bfcf-abd8efd9a1ce` (aynı listenin ilk istasyonu, detayda dolu)
  (2026-12-16).

### B-21 · İstasyon detayında olanaklar her istasyonda aynı (P2)

- **Uç nokta / şema:** `StationDetail.amenities`, `StationDetail.nearby_amenities`
- **Mevcut durum:** İstanbul, Ankara ve Antalya'dan birer istasyonun detayında `amenities` üçünde de
  `["cafe", "food"]`, `nearby_amenities` üçünde de 6 kayıt. Üç farklı şehirde birebir aynı sonuç gerçek veriye
  benzemiyor.
- **Beklenen:** Verinin gerçek OSM eşleşmesinden geldiğinin doğrulanması. Test verisiyse yayından önce
  değiştirileceğinin belirtilmesi.
- **iOS'ta etkilenen ekran:** İstasyon detayı "Olanaklar" (bağlanınca).
- **Kanıt:** `GET /stations/{id}` → 200 · `d541966d-f72e-4d17-bfcf-abd8efd9a1ce`,
  `32b21913-e587-4db4-bafd-2f47cd14fd71`, `d66c88fe-a0b7-426b-8682-47ac5aef4dd5` (2026-12-16).

---

## Doğrulanmayı bekleyenler

Sözleşmede kapandı, ama iOS test ortamında henüz sınamadı. Backend'den bir şey beklenmiyor.

| Konu | Sözleşme 1.4.0 | Neden sınanmadı |
|---|---|---|
| B-01 `Plan.failure` ve SSE `failure_reason` | Tanımlı | Başarısız biten plan oluşturulamadı |
| B-05 `too_many_active_plans` / `rate_limited` (30 istek/dk) | Tanımlı | Sınırı bilerek zorlamadık |
| B-07 SMS ve kayıtlı numarayla giren misafirin kayıtlarının taşınması | Tanımlı | Bilerek SMS gönderilmedi |
| `POST /journeys` ve kayıtlı plan uçlarında misafir `403` | Tanımlı | Yazma yapılmadı (API-6 kapsamı) |

---

## Kapananlar

| # | Konu | Sözleşme | Test ortamı (2026-12-16) |
|---|---|---|---|
| B-02 | Yolu olmayan hedef | 1.4.0 | `<1 sn`, `no_feasible_plan_found` + `no_road_route` · `877a7401-1373-47d7-9602-83cbd5298e86` |
| B-03 | Alternatifin kendi kimliği | 1.4.0 (`plan_id`, `parent_plan_id`) | `GET /plans/{alt}` ve durak alternatifleri çalışıyor · `9d77518b-7a3f-4484-a4ea-65bc888e1151`, `110e0507-4a1b-4477-8e1b-15e701e4416a` |
| B-04 | SSE'de uç olaydan sonra olay | 1.4.0 | İptalde `cancelled` son olay · `ba4a2ef6-301e-4e0d-8915-216e514ac385` |
| B-06 | Misafirin planı | 1.4.0 (`guest_plan_limit` 3) | 3 plandan sonra `403 registration_required` · `3ff72f43-b3a8-407b-950a-ac346204a000`. iOS'ta K-30 geçerli |
| B-08 | Plan yanıtının boyutu | 1.4.0 (`?geometry=`) | 396 KB → 122 KB (gzip 39 KB), `none` 31 KB · `b9282b87-f942-478b-bb99-9b899a571af3` |
| B-09 | Bilinmeyen yer kimliği | — | `404 not_found` · `7f97c858-c388-4b44-8b12-4f71db5a8930` |
| B-10 | `X-Request-ID` tanımı | 1.2.0 | — |
| B-11 | `422` `fields` anahtarları | 1.4.0 | `fields.avoided_station_ids` · `346678cf-2bc7-4483-8c91-6031198f9922` |
| B-12 | `info.version` | 1.4.0, sürüm geçmişi belgenin başında | — |
| B-13 | `features` ve `limits` anahtarları | 1.2.0 | — |
| B-14 | Nokta adında `""` | 1.4.0 (`nullable`) | Ad yoksa `null` · `b9282b87-f942-478b-bb99-9b899a571af3` |
| B-15 | Deniz ve aynı nokta | 1.4.0 | Deniz `no_road_route` · `3f97e2df-ccd3-4bfd-b1cf-a26af71d26b4`; aynı nokta `422` · `01b3af41-c4dd-4e78-8373-7d9cc8720e0b` |
| B-16 | Öneride `limit` ve ülke önceliği | 1.4.0 | `limit` çalışıyor, konumsuz "Ankara" önce Türkiye · `e720b476-1d24-4dc5-a669-fc5062a4eebc` |
| B-17 | Kümede `expansion_zoom` ve `bbox` | 1.2.0 | Var · `f05c3af9-52b2-4fd8-b998-821f43031e85`. iOS `expansion_zoom` kullanıyor |
| B-19 | Ürün alanları | 1.2.0–1.3.0 | Çalışma saatleri, fiyat, son şarj, istasyon araması, e-posta, `support_code`, marka logosu, nominal kapasite, konnektör düzenleme eklendi. Bağlanmadı; her biri kendi ekran işinde |
