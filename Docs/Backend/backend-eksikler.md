# Backend eksikleri (iOS → backend, sürekli liste)

> **2026-12-22:** Backend ekibine giden güncel liste [backend-talepleri-2026-12-22.md](backend-talepleri-2026-12-22.md)
> (B-27–B-40 yeni maddeler, ileride gerekecekler). Bu belgedeki açık maddeler oraya taşındı; kapananlar tablosu burada
> kalır.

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
| B-22 | "Son planlar" listesi için uç nokta yok | P1 | önerilen `GET /me/recent-plans` |
| B-23 | Profil fotoğrafı ile ayrı ad ve soyad alanları | P3 | `User`, önerilen `PUT /me/avatar` |
| B-24 | Yasal belgelerin güncel sürümü ve adresi | P1 | `AppConfig`, `PUT /me/consents` |
| B-25 | Push bildiriminde uygulamanın kendi sesi | P2 | APNs yükü (`aps.sound`) |
| B-26 | Navigasyon sırasında canlı güncelleme kanalı yok | P1 | önerilen `GET /journeys/{id}/events` (SSE) |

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

### B-22 · "Son planlar" listesi için uç nokta yok (P1)

- **Uç nokta / şema:** önerilen `GET /me/recent-plans?limit=` → `200 { "plans": [RecentPlan] }`, en yeni başta.
  `RecentPlan`: `plan_id` (uuid), `origin`, `destination`, `via` (`Waypoint`), `user_vehicle_id` (nullable),
  `start_soc_fraction`, `distance_m`, `total_duration_s`, `charge_stop_count` (üçü de nullable, uygun plan yoksa
  `null`), `created_at`. Alanlar `SavedPlan` ile aynı adlarda; ad (`name`) yoktur. Liste kullanıcı başına en çok 20
  kayıt tutar; aynı girdiyle (noktalar aynı) tekrarlanan plan listede tek satırdır, en son haliyle başa çıkar.
  Seçilince yeniden hesap: `POST /me/recent-plans/{plan_id}/plans` (`POST /me/saved-plans/{id}/plans` ile aynı gövde
  ve kurallar) ya da iOS aynı girdiyle `POST /plans` atar; backend hangisini tercih ederse sözleşmeye yazsın.
  Kaydırıp silme için `DELETE /me/recent-plans/{plan_id}` → `204`.
- **Mevcut durum:** sözleşmede (1.4.0) kullanıcının geçmiş planlarını listeleyen bir uç yok. Planlar `expires_at`
  sonrasında silindiği için `GET /plans/{id}` ile de sonradan erişilemiyor.
- **Beklenen:** yukarıdaki uçların sözleşmeye eklenmesi. Yalnızca hesaplı kullanıcı (`403 registration_required`);
  misafirin listesi boş. Ürün kararı (2026-12-19): liste cihazda değil backend'de tutulur, böylece cihaz ve hesap
  değişince de aynı kalır.
- **iOS'ta etkilenen ekran:** "Kaydedilenler" → "Son planlar" sekmesi. Backend gelene kadar `#if DEBUG` fixture ile
  çalışır (K-23).
- **Kanıt:** sözleşme incelemesi (`Docs/Backend/onsarj-api.json` 1.4.0, 2026-12-19); istek atılmadı.

---

### B-23 · Profil fotoğrafı ile ayrı ad ve soyad alanları (P3)

- **Uç nokta / şema:**
  - `User`'a `avatar_url` (string, nullable; imzalı ya da CDN adresi) ve `given_name`, `family_name` (string,
    nullable) eklenmesi. `full_name` geriye dönük uyum için kalabilir.
  - Önerilen `PUT /me/avatar`: `multipart/form-data`, tek `image` alanı (JPEG/HEIC/PNG, en çok 5 MB). Sunucu kare
    kırpar, küçültür ve `200 User` döner. `DELETE /me/avatar` → `200 User` (`avatar_url: null`).
  - `PATCH /me` gövdesinde `given_name` ve `family_name` kabul edilmesi; doğrulama ve sınırlar (her biri en az bir
    harf, birleşik en çok 80 karakter) sözleşmeye yazılsın.
- **Mevcut durum:** sözleşmede (1.4.0) `User` yalnızca `full_name` taşıyor; fotoğraf alanı ve yükleme ucu yok. iOS adı
  "Ad Soyad" olarak birleştirip gönderiyor, gösterirken son kelimeyi soyad sayarak ayırıyor (`PersonName`); çok
  kelimeli soyadlarda ("Ayşe Nur Demir Kaya") ayırma tahmindir.
- **Beklenen:** yukarıdaki alanların ve uçların sözleşmeye eklenmesi. Yalnızca hesaplı kullanıcı
  (`403 registration_required`).
- **iOS'ta etkilenen ekran:** Ayarlar → profil kartı ve "Profili düzenle". Fotoğraf gelene kadar rozet baş harfleri
  gösterir; fotoğraf ekleme düğmesi gösterilmez (proje sahibinin kararı, 2026-12-20).
- **Kanıt:** sözleşme incelemesi (`Docs/Backend/onsarj-api.json` 1.4.0, 2026-12-20); istek atılmadı.

### B-24 · Yasal belgelerin güncel sürümü ve adresi (P1)

- **Uç nokta / şema:** `AppConfig`'e `legal_documents` dizisi eklenmesi. Her öğe:
  `{ "kind": "terms" | "privacy" | "marketing", "version": "2026-11", "url": "https://…" }`. `url` metnin dile göre
  sayfasıdır (`Accept-Language`).
- **Mevcut durum:** `PUT /me/consents` `version` alanını zorunlu tutuyor (en çok 32 karakter), ama istemcinin güncel
  sürümü öğrenebileceği bir yer yok. Sürüm uygulamaya gömülürse metin güncellendiğinde eski sürüm onaylanmış olur.
- **Beklenen:** `legal_documents` alanı. İstemci kayıtta ve şartlar güncellenince, kullanıcının `GET /me/consents`'te
  kabul ettiği sürüm `legal_documents`'taki sürümden farklıysa onay ister. Alan yoksa iOS onay ekranlarını göstermez
  (backend gelene kadar Release'te rıza akışı kapalı kalır).
- **iOS'ta etkilenen ekran:** kayıt akışındaki ad adımı (şartlar ve aydınlatma onayı, pazarlama izni), açılıştaki
  "Şartlar güncellendi" onayı, Ayarlar → Gizlilik ve veri (pazarlama izni).
- **Kanıt:** sözleşme incelemesi (`Docs/Backend/onsarj-api.json` 1.4.0, 2026-12-20); istek atılmadı.

---

### B-25 · Push bildiriminde uygulamanın kendi sesi (P2)

- **Uç nokta / şema:** APNs yükünde `aps.sound` = `"yanki.wav"`.
- **Mevcut durum:** ses dosyası uygulama paketinde (`App/Resources/Sounds/yanki.wav`, 16 bit PCM, 0,84 sn). iOS, yükte
  ses adı yoksa sessiz, `"default"` ise sistem sesini çalar.
- **Beklenen:** uygulamanın gönderdiği bütün bildirimlerde `"sound": "yanki.wav"`. Dosya bulunamazsa iOS sistem sesini
  çalar; ayrıca bir şey gerekmez. Android kendi kanal sesini kullanır (aynı ses dosyası Android ekibine verilecek).
- **iOS'ta etkilenen ekran:** push bildirimleri (henüz bağlanmadı, K-09).
- **Kanıt:** proje sahibinin kararı (2026-12-20).

### B-26 · Navigasyon sırasında canlı güncelleme kanalı yok (P1)

- **Uç nokta / şema:** önerilen `GET /journeys/{id}/events` (`text/event-stream`), plan akışıyla
  (`GET /plans/{id}/events`) aynı kurallar: `id:` alanı, `Last-Event-ID` ile devam, belirli aralıkla `: keep-alive`.
- **Mevcut durum:** sözleşmede (1.4.0) yolculuk için yalnızca istek-yanıt uçları var (`/journeys`, `/actions`,
  `/checkpoints`, `/replans`, `/applied-plan`). Sıradaki şarj istasyonunun doluluğu ya da arızası, batarya tahmini ve
  yeni plan önerisi navigasyon sırasında istemciye ulaşamıyor. K-11 kararı: SSE, kopunca yoklama.
- **Beklenen:** akışta en az şu olaylar (adlar öneridir, backend belirler):
  - `journey` — yolculuğun güncel hali (`Journey`; ör. `pending_plan_id` dolunca istemci yeni planı önerir).
  - `station_status` — planın kalan şarj duraklarından birinin durumu değişti (`station_id`, uygun konnektör sayısı,
    arıza).
  - `forecast` — kalan duraklara ve hedefe varıştaki tahmini batarya (son checkpoint'e göre).
  - Yolculuk bitince (`completed`, `cancelled`) son olay ve akışın kapanması.
  Yoklama yedeği için: `GET /journeys/{id}` yanıtına aynı bilgilerin (durak durumları, tahmin) eklenmesi ya da
  önerilen yoklama aralığının belirtilmesi.
- **iOS'ta etkilenen ekran:** navigasyon ekranı (durak kartı, alt şeritteki varış bataryası), CarPlay. Bağlantı
  yokken iOS verinin güncel olmadığını gösterir (CLAUDE.md 5.5); bu madde yalnızca bağlantı varken akan veriyle ilgili.
- **Kanıt:** `onsarj-api.json` 1.4.0 yol listesi (2026-12-21); istek yazılmadı.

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
