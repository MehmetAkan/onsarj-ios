# onsarj backend talepleri (mobil → backend, 2026-12-22)

Bu belge, mobil uygulamanın backend'den beklediği her şeyi tek yerde toplar: açık hatalar, eksik uçlar, cevap bekleyen
sorular ve ileride gerekecek özellikler. Önceki listelerin (`backend-eksikler-2026-12.md`, `backend-eksikler.md`) yerine
geçer. Madde numaraları önceki listelerden devam eder; yeni maddeler B-27'den başlar.

**Dayanak:** sözleşme `onsarj-api.json`, `info.version` **1.4.0** (2026-12-16; o tarihten beri yeni sürüm gelmedi) ve
test ortamı `https://testapi.onsarj.co/v1`.

**Kanıt sütunları** yalnızca yol şablonu, durum kodu ve `X-Request-ID` içerir. Token, telefon numarası, konum ve
gövde yazılmaz. Her maddede kanıtın tarihi var. 2026-12-22 tarihli olanlar bugün misafir oturumuyla, yalnızca okuma
isteğiyle yeniden sınandı. Daha eski tarihli olanlar bugün **yeniden sınanmadı**.

**Öncelik:**

| Öncelik | Anlamı |
|---|---|
| **P0** | Yayını ya da ana akışı engelliyor |
| **P1** | Akış çalışıyor ama kullanıcı yanlış veya eksik bir şey görüyor; ya da şu an yazılan özellik bekliyor |
| **P2** | Veri kalitesi, belge eksiği ya da yan ekran |
| **P3** | Ürün verisi, küçük iyileştirme |
| **İleride** | Bugün gerekmiyor, ama tasarım şimdiden konuşulursa iki taraf da yeniden iş yapmaz |

---

## 1. Özet

| # | Başlık | Öncelik | Uç nokta / şema | Tür |
|---|---|---|---|---|
| B-24 | Yasal belgelerin güncel sürümü ve adresi (KVKK onayı) | P0 | `AppConfig`, `PUT /me/consents` | Eksik alan |
| B-07 | SMS (OTP) test ortamında çalışıyor mu? | P0 | `POST /auth/otp/*` | Soru, doğrulanmadı |
| B-32 | Haritada dokunulan yerin ayrıntısı (fotoğraf, puan, yorum, saatler) | P1 | önerilen `GET /places/details` | Yeni uç |
| B-26 | Navigasyon sırasında canlı güncelleme kanalı | P1 | önerilen `GET /journeys/{id}/events` | Yeni uç |
| B-27 | Aynı kullanıcıda iki bitmemiş yolculuk (yolda hedef değiştirme) | P1 | `POST /journeys` | Soru |
| B-28 | Yolda yeniden planda yeni hedef | P1 | `POST /journeys/{id}/replans` | Eksik alan |
| B-29 | Planda sürüş profili | P1 | `PlanCreate`, `PlanRequest` | Eksik alan |
| B-30 | Bağlantı koparken açık kalan eski yolculuk | P1 | `POST /journeys`, `Journey` | Davranış |
| B-22 | "Son planlar" listesi | P1 | önerilen `GET /me/recent-plans` | Yeni uç |
| B-31 | Navigasyonda batarya tahmini sunucuda | P2 | `Checkpoint`, `/replans` | Davranış |
| B-41 | `no_road_route` uyarısında hangi nokta ve neden | P2 | `PlanWarning` | Eksik alan |
| B-20 | İstasyon özetinde `amenities` hep boş | P2 | `StationSummary` | Veri |
| B-21 | İstasyon detayında olanaklar her istasyonda aynı | P2 | `StationDetail` | Veri |
| B-18 | Ağ logosu, araç görseli, canlı doluluk boş | P2 | `ChargingNetwork`, `VehicleVariant`, `StationSummary` | Veri |
| B-25 | Push bildiriminde uygulamanın kendi sesi | P2 | APNs yükü | Eksik alan |
| B-33 | Kaydedilen yer ve planlarda sağlayıcı şartları | P2 | `/me/saved-places`, `/me/saved-plans` | Soru |
| B-23 | Profil fotoğrafı, ayrı ad ve soyad | P3 | `User`, önerilen `PUT /me/avatar` | Yeni alan |
| B-34 | İstasyon fotoğrafı (`station_photos` bayrağı var, alan yok) | P3 | `StationDetail` | Eksik alan |
| B-35 | Push bildirim türleri ve yük biçimi | İleride | `PUT /me/push-device`, APNs | Tasarım |
| B-36 | Yolculuk paylaşma (konum ve varış saati) | İleride | önerilen `POST /journeys/{id}/share` | Yeni uç |
| B-37 | Toprak yoldan kaçınma | İleride | `RouteAvoidance` | Yeni değer |
| B-38 | Haritada seçilen tahmini yolun plana aktarılması | İleride | `PlanCreate` | Yeni alan |
| B-39 | Türkiye dışında yer araması | İleride | `/places/*`, `AppConfig.country_codes` | Davranış |
| B-40 | Abonelik (Faz 2) | İleride | önerilen `GET /me/entitlements` | Tasarım |

Bölüm 6'da sözleşmede kapanmış ama mobil tarafın henüz canlıda sınamadığı maddeler, bölüm 7'de kapananlar var.

---

## 2. P0: yayını engelleyenler

### B-24 · Yasal belgelerin güncel sürümü ve adresi (P0)

- **Uç nokta / şema:** `AppConfig`'e `legal_documents` dizisi.
- **Mevcut durum:** `PUT /me/consents` `version` alanını zorunlu tutuyor (en çok 32 karakter). Ancak uygulamanın güncel
  sürümü öğrenebileceği bir yer yok. Sürüm uygulamaya gömülürse metin değiştiğinde kullanıcı eski sürümü onaylamış
  sayılır.
  - Bu alan gelmeden yayın derlemesinde kayıttaki onay kutuları ve "Şartlar güncellendi" ekranı kapalı.
  - KVKK aydınlatma metni ve açık rıza onayı kayıt akışında olmak zorunda. Bu yüzden yayını engelliyor.
- **Beklenen:**

  ```json
  "legal_documents": [
    {"kind": "terms", "version": "2026-11", "url": "https://…"},
    {"kind": "privacy", "version": "2026-11", "url": "https://…"},
    {"kind": "marketing", "version": "2026-11", "url": "https://…"}
  ]
  ```

  `url`, `Accept-Language`'e göre metnin o dildeki sayfasıdır. Mobil uygulama kayıtta ve açılışta, kullanıcının
  `GET /me/consents`'te kabul ettiği sürümü buradaki sürümle karşılaştırır. Farklıysa onay ister.
- **Uygulamada etkilenen ekran:** kayıttaki ad adımı (şartlar, aydınlatma, pazarlama izni), açılıştaki "Şartlar
  güncellendi" onayı, Ayarlar → Gizlilik ve veri.
- **Kanıt:** sözleşme 1.4.0 incelemesi; `GET /app-config` → 200 · `e7842113-7f10-42db-9f95-ade2cd1908e5`, alan yok
  (2026-12-22).

### B-07 · SMS (OTP) test ortamında çalışıyor mu? (P0, soru)

- **Uç nokta / şema:** `POST /auth/otp/start`, `POST /auth/otp/verify`
- **Mevcut durum:** 14 Aralık'ta test ortamında SMS gitmiyordu. Rota planı yalnızca kayıtlı kullanıcıya açık
  (ürün kararı). Kayıt SMS istediği için plan, navigasyon, yolculuk ve kayıtlı planlar uçtan uca gerçek bir hesapla
  sınanamıyor. Sözleşme 1.4.0, kayıtlı numarayla giren misafirin kayıtlarının hesaba taşındığını yazıyor; bu da
  sınanmadı. Mobil taraf bugün de SMS göndermedi, yani **doğrulanmadı**.
- **Beklenen:** test ortamında SMS'in çalıştığının teyidi. Ya da yalnızca test ortamında geçerli, sabit kod kabul eden
  bir test numarası. Numara belgeye ya da depoya yazılmaz; ekibe ayrıca iletilir.
- **Uygulamada etkilenen ekran:** telefon, SMS kodu ve kayıt. Dolaylı olarak plandan sonraki bütün akışlar.
- **Kanıt:** istek atılmadı (bilerek).

---

## 3. P1: şu an yazılan özelliklerin beklediği

### B-32 · Haritada dokunulan yerin ayrıntısı (P1, yeni uç)

**Neden:** kullanıcı haritada bir yere (hastane, müze, AVM, restoran) dokununca o yerin fotoğraflarını, puanını,
yorumlarını, çalışma saatlerini, telefonunu ve web sitesini görmek istiyor. Harita ve yer verisi Mapbox'tan geliyor ve
Mapbox bu içeriği vermiyor.

**Bugünkü geçici durum:** uygulama bu içeriği Google Places UI Kit ile doğrudan Google'dan alıyor (yalnızca ana
haritada, eşleşmesi doğrulanan yerlerde). Ürün sahibi uygulamanın Google'a ya da başka bir yer sağlayıcısına doğrudan
bağlanmasını istemiyor. Bu içerik de diğer veriler gibi backend sözleşmesi üzerinden gelmeli. Uç gelince uygulamadaki
Google bağlantısı kaldırılacak.

- **Önerilen uç (sağlayıcıdan bağımsız):**

  ```
  GET /places/details?longitude=32.8369&latitude=39.9255&name=Anıtkabir&mapbox_id=…
  Accept-Language: tr
  ```

  Haritada dokunulan yerin elimizde yalnızca adı, koordinatı ve varsa Mapbox kimliği var. Eşleştirme backend'de
  yapılmalı: aynı ada sahip, koordinata yakın **tek** bir aday yoksa yanlış yerin yorumunu göstermektense `404`
  dönülmeli. Mobil tarafın denemesinde "100 m içinde tek aday" kuralı yanlış eşleşmeleri eledi.

  ```json
  {
    "id": "…",
    "name": "Anıtkabir",
    "category": "museum",
    "address": "…",
    "longitude": 32.8369,
    "latitude": 39.9255,
    "phone": "+90…",
    "website": "https://…",
    "opening_hours": {"…": "StationDetail.opening_hours ile aynı biçim"},
    "rating": {"average": 4.9, "count": 147289},
    "reviews": [{"author_name": "…", "rating": 5, "text": "…", "published_at": "…", "language": "tr"}],
    "photos": [{"url": "https://…", "width": 1200, "height": 800, "attribution": "…"}],
    "attributions": [{"text": "…", "url": "https://…"}],
    "provider": "…"
  }
  ```

  Bilinmeyen alanlar `null`, boş listeler `[]` döner (sözleşmenin genel kuralı). Eşleşme yoksa `404 not_found`.
  Sağlayıcı yanıt vermezse `503`, fotoğraf adresleri süreli olabilir (yanıtta geçerlilik süresi yazılsın).

- **Lisans uyarısı (önemli):** Google Maps Platform şartları, Places verisinin bu şekilde sunulmasına izin vermiyor
  olabilir:
  - Places API içeriği Google dışı bir haritayla kullanılamaz. Bizim haritamız Mapbox. Bkz. Service Specific Terms,
    bölüm B 15.2 ve Terms of Service 3.2.3(e) "No Use With Non-Google Maps".
  - Places içeriği önbelleğe alınamaz. Yer kimliği saklanabilir (A 3). Enlem ve boylam en çok 30 gün saklanabilir
    (B 15.3). Ad, adres ve yorumların kopyalanıp saklanması yasak (ToS 3.2.3(a) ve (b)).
  - Google içeriği "hizmetin dışında saklanamaz, yeniden paylaşılamaz, yeniden barındırılamaz" (ToS 3.2.3(a)) ve
    yeniden dağıtılamaz (ToS 3.2.1(b), 3.2.3(d)(i)). Backend'in Google'dan alıp kendi API'si üzerinden sunmasının bu
    kurala takılıp takılmadığı hukuki bir sorudur; şart metni doğrudan cevap vermiyor.
  - Google dışı haritayla kullanılmasına izin verilen tek yol **Places UI Kit**. UI Kit, uygulamanın içinde çalışan
    hazır bir karttır (B 16.1); bugünkü geçici çözüm bu yüzden onu kullanıyor. UI Kit backend üzerinden kullanılamaz.

  Kaynaklar (okunma tarihi 2026-12-22):
  - Service Specific Terms, son değişiklik 16 Aralık 2026: https://cloud.google.com/maps-platform/terms/maps-service-terms
  - Terms of Service: https://cloud.google.com/maps-platform/terms

- **Backend'e açık sorular:**
  1. Hangi sağlayıcı kullanılacak (Google, Foursquare, Mapbox'ın yer ayrıntıları, başka)? Seçilen sağlayıcının
     şartları, Mapbox haritasıyla birlikte gösterime ve backend üzerinden sunuma izin veriyor mu?
  2. Önbellek ve saklama: hangi alanlar, ne kadar süre saklanabilir?
  3. Kaynak gösterimi (attribution) nasıl ve nerede gösterilmeli? Logo zorunlu mu?
  4. Maliyet: dokunuş başına bir istek. Önbellek ve kota nasıl düşünülüyor?
  5. Sürüş sırasında gösterim şartlara uygun mu? (Bugün navigasyondaki yer kartında bu içerik gösterilmiyor.)
- **Uygulamada etkilenen ekran:** ana haritada yer kartı. Navigasyondaki yer kartı ("Uğra", "Buraya") bilerek yalnızca
  ad ve adres gösteriyor.
- **Kanıt:** yok (yeni uç).

### B-26 · Navigasyon sırasında canlı güncelleme kanalı (P1, yeni uç)

- **Önerilen uç:** `GET /journeys/{id}/events` (`text/event-stream`). Kurallar plan akışıyla (`GET /plans/{id}/events`)
  aynı olsun: `id:` alanı, `Last-Event-ID` ile devam, belirli aralıkla `: ping`.
- **Mevcut durum:** yolculuk için yalnızca istek-yanıt uçları var (`/journeys`, `/actions`, `/checkpoints`, `/replans`,
  `/applied-plan`). Sıradaki şarj istasyonunun dolması ya da arızalanması, varıştaki batarya tahmini ve yeni plan
  önerisi navigasyon sırasında uygulamaya ulaşamıyor. Mobil ekibin kararı (K-11): akış (SSE), koparsa yoklama.
- **Beklenen olaylar** (adlar öneridir):
  - `journey`: yolculuğun güncel hali (`Journey`). Örneğin `pending_plan_id` dolunca uygulama yeni planı sürücüye
    önerir.
  - `station_status`: planın kalan şarj duraklarından birinin durumu değişti (`station_id`, uygun konnektör sayısı,
    arıza).
  - `forecast`: kalan duraklara ve hedefe varıştaki tahmini batarya (son konuma göre).
  - Yolculuk bitince (`completed`, `cancelled`) son olay gelir ve akış kapanır.

  Yoklama için `GET /journeys/{id}` yanıtında da aynı bilgiler (durak durumları, tahmin) olsun ya da önerilen yoklama
  aralığı yazılsın.
- **Uygulamada etkilenen ekran:** navigasyon ekranı (durak kartı, alt şeritte varış bataryası), CarPlay.
- **Kanıt:** sözleşme 1.4.0 yol listesi (2026-12-21).

### B-27 · Aynı kullanıcıda iki bitmemiş yolculuk (P1, soru)

- **Uç nokta / şema:** `POST /journeys`, `GET /journeys?status=active`
- **Bağlam:** navigasyon sırasında sürücü haritadan bir yer seçip "Buraya" diyerek hedefi değiştirebiliyor. Uygulama
  şunu yapıyor:
  1. Bulunulan konumdan yeni hedefe `POST /plans` atıyor.
  2. Sürücü onaylayınca önce yeni plandan `POST /journeys` ile yeni yolculuk açıyor.
  3. Bu başarılı olursa eski yolculuğa `POST /journeys/{id}/actions` `{"action": "cancel"}` gönderiyor.

  Bu sırayla, yeni yolculuk açılamazsa eski navigasyon bozulmadan sürüyor. Ancak kısa bir süre aynı kullanıcının iki
  bitmemiş yolculuğu oluyor.
- **Mevcut durum:** sözleşme bunu yasaklamıyor. `POST /journeys`'in belgelenen tek çakışması `409 plan_not_feasible`,
  `GET /journeys?status=active` de liste dönüyor. Test ortamında sınanmadı (yolculuk kayıtlı hesap istiyor, B-07).
- **Soru:** kısa süreli iki bitmemiş yolculuğa izin var mı? "Kullanıcı başına tek etkin yolculuk" kuralı varsa ya da
  ileride gelecekse hangi kodla dönecek? Daha temiz çözüm için B-28 ve B-30'a bakın.
- **Uygulamada etkilenen ekran:** navigasyon, "Buraya".
- **Kanıt:** sözleşme 1.4.0 (`createJourney`).

### B-28 · Yolda yeniden planda yeni hedef (P1, eksik alan)

- **Uç nokta / şema:** `POST /journeys/{id}/replans` gövdesi. Bugün `longitude`, `latitude`, `soc_fraction` ve `via`
  alanlarını alıyor.
- **Mevcut durum:** yeniden plan hedefi her zaman korunuyor. Bu yüzden hedef değiştirmede uygulama yeni plan ve yeni
  yolculuk açmak zorunda kalıyor (B-27). Yolculuğun geçmişi ikiye bölünüyor; durak, checkpoint ve ileride canlı akış
  (B-26) iki yolculuğa dağılıyor.
- **Beklenen:** isteğe bağlı bir `destination` alanı:

  ```json
  {"longitude": 32.49, "latitude": 37.87, "soc_fraction": 0.42,
   "destination": {"longitude": 33.215, "latitude": 37.181, "name": "Karaman"}}
  ```

  Gelirse yeni plan bu hedefe hesaplanır, yolculuk aynı kalır. Yeni plan `POST /journeys/{id}/applied-plan` ile
  uygulanır. Bu alan gelince uygulama "Buraya"yı tek yolculuk içinde yapar; B-27 ve B-30'daki ara durum ortadan kalkar.
- **Uygulamada etkilenen ekran:** navigasyon, "Buraya".
- **Kanıt:** sözleşme 1.4.0 (`/journeys/{id}/replans` istek gövdesi).

### B-29 · Planda sürüş profili (P1, eksik alan)

- **Uç nokta / şema:** `PlanCreate`, `PlanRequest` (`Plan.request`)
- **Mevcut durum:** kullanıcı garajındaki araç için sürüş profilleri tanımlıyor (ör. "Otoyol", "Kış"). Plan isteğinde
  profil seçilemiyor; backend aracın o anki etkin profilini kullanıyor. Plan yanıtının `request`'inde de profil yok.
  Sonuçları:
  - Sürücü yolda profili değiştirirse "Buraya" ve yeniden plan farklı bir profille hesaplanıyor; sürücü bunu bilmiyor.
  - Kayıtlı plan yeniden hesaplanırken hangi profille yapıldığı bilinmiyor.
- **Beklenen:** `PlanCreate`'e isteğe bağlı `driving_profile_id` (yoksa etkin profil). `PlanRequest`'te de çözülmüş
  hali: `"driving_profile_id": "…"`, katalog aracında `null`.
- **Uygulamada etkilenen ekran:** plan sonucu, navigasyon ("Buraya", yeniden plan), kayıtlı planlar.
- **Kanıt:** sözleşme 1.4.0 (`PlanCreate`, `PlanRequest` alanları).

### B-30 · Bağlantı koparken açık kalan eski yolculuk (P1, davranış)

- **Uç nokta / şema:** `POST /journeys`, `Journey.state`
- **Mevcut durum:** "Buraya"da yeni yolculuk açıldıktan sonra eski yolculuğun iptali bağlantı koptuğu için
  gönderilemezse eski yolculuk sunucuda sonsuza kadar bitmemiş kalıyor. Aynı durum uygulama silinir ya da telefon
  kapanırsa her yolculukta olabilir.
- **Beklenen (biri yeterli):**
  - `POST /journeys`'e isteğe bağlı `replaces_journey_id`. Yeni yolculuk açılırken eskisi aynı işlemde
    `cancelled` olur. Bu, B-27'deki ara durumu da kaldırır.
  - Ya da uzun süre (ör. 12 saat) checkpoint gelmeyen yolculuğun sunucuda kendiliğinden kapanması. Hangi duruma
    geçeceği (`cancelled` ya da yeni bir `abandoned`) ve süresi sözleşmeye yazılsın.
- **Uygulamada etkilenen ekran:** açılıştaki "yarım kalan navigasyonu sürdür" sorusu, yolculuk geçmişi.
- **Kanıt:** sözleşme 1.4.0; sınanmadı (B-07).

### B-22 · "Son planlar" listesi (P1, yeni uç)

- **Önerilen uçlar:**
  - `GET /me/recent-plans?limit=` → `200 {"plans": [RecentPlan]}`, en yeni başta.
  - `RecentPlan`:
    - `plan_id`, `origin`, `destination`, `via` (`Waypoint`), `user_vehicle_id` (nullable), `start_soc_fraction`;
    - `distance_m`, `total_duration_s`, `charge_stop_count` (uygun plan yoksa `null`);
    - `created_at`.
  - Alan adları `SavedPlan` ile aynı; ad yok. Kullanıcı başına en çok 20 kayıt. Aynı noktalarla tekrarlanan plan tek
    satırdır ve en son haliyle başa çıkar.
  - Yeniden hesap: `POST /me/recent-plans/{plan_id}/plans` (kayıtlı plandaki gibi) ya da uygulama aynı girdiyle
    `POST /plans` atar. Backend hangisini seçerse sözleşmeye yazsın.
  - Silme: `DELETE /me/recent-plans/{plan_id}` → `204`.
  - Yalnızca kayıtlı kullanıcı (`403 registration_required`); misafirin listesi boş.
- **Mevcut durum:** böyle bir uç yok. Planlar `expires_at` sonrasında silindiği için sonradan da erişilemiyor. Ürün
  kararı: liste cihazda değil backend'de tutulur, cihaz değişse de aynı kalır.
- **Uygulamada etkilenen ekran:** Kaydedilenler → "Son planlar" sekmesi (backend gelene kadar boş).
- **Kanıt:** sözleşme 1.4.0 (2026-12-19).

---

## 4. P2–P3: veri, belge ve küçük alanlar

### B-31 · Navigasyonda batarya tahmini sunucuda (P2)

- **Uç nokta / şema:** `Checkpoint.soc_fraction`, `POST /journeys/{id}/replans` `soc_fraction`
- **Mevcut durum:** araçtan canlı batarya okunmuyor. Uygulama checkpoint'te bataryayı göndermiyor. Yeniden planda ise
  plandan kaba bir ara değer hesaplayıp gönderiyor: önceki durağın çıkış bataryasından sıradaki durağın varış
  bataryasına, gidilen yolla doğru orantılı.
- **Beklenen:** backend son checkpoint'lerden ve planın enerji modelinden daha iyi tahmin yapabiliyorsa:
  - `/replans`'ta `soc_fraction` isteğe bağlı olsun; gelmezse sunucu tahmin etsin.
  - Tahmin B-26'daki `forecast` olayıyla uygulamaya dönsün.
- **Kanıt:** sözleşme 1.4.0.

### B-41 · `no_road_route` uyarısında hangi nokta ve neden (P2)

- **Uç nokta / şema:** `PlanWarning` (`Plan.result.warnings`), `feasibility: no_feasible_plan_found`
- **Mevcut durum:** sözleşmeye göre `no_road_route` üç ayrı durumda geliyor: noktalar arasında karayolu yok, bir nokta
  yola bağlanamıyor (ör. denizde, yola 5 km'den uzak) ya da nokta hizmet bölgesinin dışında (en yakın şarj
  istasyonuna 300 km'den uzak). Uyarı yalnızca `code` ve serbest metin `message` taşıyor. Uygulama hangi noktanın
  sorunlu olduğunu ve nedenini bilemiyor; kullanıcıya yalnızca "Bu rota için plan bulunamadı" + "Hedefleri düzenle"
  gösterebiliyor. Planın başlangıcı çoğunlukla sürücünün o anki konumu olduğu için kullanıcı neyi düzelteceğini
  anlamıyor.
- **Beklenen:** `PlanWarning`'e isteğe bağlı iki alan (yalnızca `no_road_route`'ta dolu, diğer uyarılarda `null`):

  ```json
  {"code": "no_road_route", "message": "…",
   "waypoint_index": 0, "reason": "too_far_from_road"}
  ```

  - `waypoint_index`: isteğin `waypoints` sırasındaki sorunlu nokta (0 başlangıç). Sorun iki nokta arasındaysa
    (karayolu yoksa) ilk noktanın sırası.
  - `reason`: `too_far_from_road` (yola 5 km'den uzak), `outside_service_area` (hizmet bölgesi dışında),
    `no_road_connection` (noktalar arasında karayolu yok). Tanınmayan değer uygulamada genel mesaja düşer.

  Böylece uygulama "Başlangıç noktanız hizmet bölgesinin dışında" ya da "Hedef yola bağlanamıyor" gibi neyin
  düzeltileceğini söyleyen bir mesaj gösterir.
- **Uygulamada etkilenen ekran:** plan sonucu ("Bu rota için plan bulunamadı"), navigasyonda yeniden plan.
- **Kanıt:** sözleşme 1.4.0 (`PlanWarning.code` açıklaması); denizdeki hedefte `no_road_route` ·
  `3f97e2df-ccd3-4bfd-b1cf-a26af71d26b4` (2026-12-16). Bugün yeniden sınanmadı.

### B-20 · İstasyon özetinde `amenities` hep boş (P2)

- **Uç nokta / şema:** `StationSummary.amenities` (`GET /stations/nearby`, `GET /stations/map`)
- **Mevcut durum:** sözleşme 1.3.0 olanakların OpenStreetMap'ten dolduğunu söylüyor.
  - Bugün Ankara'da 30 istasyonluk yakındakiler yanıtında hiçbir özette olanak yok.
  - Aynı istasyonların detayında `amenities` dolu.
- **Beklenen:**
  - Özetteki `amenities` detaydakiyle aynı olsun.
  - `amenities=` süzgeci bu veriye göre çalışsın.
- **Uygulamada etkilenen ekran:** yakındaki istasyonlar kartı, olanak süzgeçleri, plan durak kartı.
- **Kanıt:** `GET /stations/nearby` → 200 · `ef7e98dc-89df-4a17-892a-df7e64b5f1b1` (2026-12-22).

### B-21 · İstasyon detayında olanaklar her istasyonda aynı (P2)

- **Uç nokta / şema:** `StationDetail.amenities`, `StationDetail.nearby_amenities`
- **Mevcut durum:** Ankara'daki üç farklı istasyonun detayında da `amenities` `["cafe", "food"]` ve `nearby_amenities` 6
  kayıt. 16 Aralık'ta İstanbul, Ankara ve Antalya'da da aynıydı. Gerçek veriye benzemiyor.
- **Beklenen:**
  - Verinin gerçek OSM eşleşmesinden geldiğinin teyidi.
  - Test verisiyse, yayından önce değiştirileceğinin teyidi.
- **Kanıt:** `GET /stations/{id}` → 200 · `ff8bbdcb-a3d9-4e65-90fb-5d100648eb81`,
  `2b6ade79-7aa0-4ac4-8ea0-1e6f402b77f2`, `fd6e23da-1c2b-41db-b77e-8d021002d0af` (2026-12-22).

### B-18 · Ağ logosu, araç görseli, canlı doluluk boş (P2)

| Alan | Bugün | Kanıt (2026-12-22) |
|---|---|---|
| `ChargingNetwork.logo_url` | 192 ağın 7'sinde dolu | `GET /charging-networks` → 200 · `a8b8ca53-ad0e-4ec2-ac67-adc68cc8a44b` |
| `StationSummary.network_logo_url` | Ankara'da 30 istasyonun 10'unda | `GET /stations/nearby` → 200 · `ef7e98dc-89df-4a17-892a-df7e64b5f1b1` |
| `VehicleVariant.image_url` | Katalogdaki ilk 100 varyantın hiçbirinde yok (toplam 721). `make_logo_url` 100'ünde dolu | `GET /vehicle-catalog` → 200 · `25b7cd14-ca06-4b93-a677-260b17df5e92` |
| `available_evse_count`, `status` | Hepsi `null` / `unknown` (`live_availability: false`) | `ef7e98dc-…` |

**Beklenen:**
- Logoların tamamlanması ya da logosu olmayan ağların sözleşmede belirtilmesi.
- Araç görsellerinin ne zaman dolacağı.
- Canlı doluluk verisinin ne zaman geleceği.

Değer yoksa uygulama genel simge gösteriyor, ekran bozulmuyor.

### B-25 · Push bildiriminde uygulamanın kendi sesi (P2)

- **Beklenen:** APNs yükünde `"aps": {"sound": "yanki.wav", …}`.
  - Dosya uygulama paketinde, 16 bit PCM ve 0,84 sn.
  - Yükte ses yoksa iOS sessiz bildirir, `"default"` ise sistem sesini çalar.
  - Android kendi kanal sesini kullanır; aynı dosya Android ekibine verilecek.
- **Kanıt:** ürün sahibinin kararı (2026-12-20).

### B-33 · Kaydedilen yer ve planlarda sağlayıcı şartları (P2, soru)

- **Uç nokta / şema:** `POST /me/saved-places`, `POST /me/saved-plans`, B-22 (son planlar)
- **Mevcut durum:** yer araması backend üzerinden yapılıyor (`/places/*`) ve sözleşme "sonuçlar cihazda kalıcı
  saklanmaz" diyor. Kayıtlı yer ve kayıtlı plan ise bu aramadan gelen ad ve koordinatı backend'de kalıcı saklıyor.
  Mapbox Search Box sonuçları geçicidir (Mapbox Product Terms 1.9(v), 2.7.2).
- **Soru:** `/places/*` arkasında hangi sağlayıcı ve hangi yöntem var? Kalıcı saklama o sağlayıcının şartlarına uygun
  mu? Gerekirse kalıcı saklamaya izin veren yöntem (ör. Mapbox'ın kalıcı geocoding'i) mi kullanılmalı?
- **Kanıt:** sözleşme 1.4.0 (`/places/suggest` açıklaması). 14 Aralık'tan beri açık.

### B-23 · Profil fotoğrafı, ayrı ad ve soyad (P3)

- **Beklenen:**
  - `User`'a şu alanlar eklensin:
    - `avatar_url` (nullable);
    - `given_name` ve `family_name` (nullable). `full_name` uyum için kalabilir.
  - Önerilen `PUT /me/avatar`: `multipart/form-data`, tek `image` alanı (JPEG, HEIC ya da PNG, en çok 5 MB). Sunucu
    kare kırpar, küçültür ve `200 User` döner.
  - `DELETE /me/avatar` → `200 User`.
  - `PATCH /me` `given_name` ve `family_name` alanlarını kabul etsin.
  - Bunların hepsi yalnızca kayıtlı kullanıcıya açık.
- **Mevcut durum:** yalnızca `full_name` var. Uygulama son kelimeyi soyad sayarak ayırıyor; çok kelimeli soyadlarda bu
  bir tahmin.
- **Kanıt:** `GET /me` → 200 · `06981233-3fc2-4698-9c62-244aa838525b`, alanlar yok (2026-12-22).

### B-34 · İstasyon fotoğrafı (P3)

- **Mevcut durum:** `AppConfig.features.station_photos` anahtarı var (bugün `false`), ama `StationDetail`'de fotoğraf
  alanı yok.
- **Beklenen:**
  - `StationDetail.photos`: `[{"url", "width", "height", "attribution", "uploaded_at"}]`.
  - Kullanıcı fotoğraf yükleyebilecekse yükleme ucu da tanımlansın.
  - Bayrak açılmadan önce alan sözleşmeye eklensin.
- **Kanıt:** `GET /app-config` → 200 · `e7842113-7f10-42db-9f95-ade2cd1908e5` (2026-12-22); sözleşme 1.4.0.

---

## 5. İleride gerekecekler

Bugün mobil tarafta bunlar için bekleyen bir ekran yok. Ancak kararlar şimdiden konuşulursa iki taraf da sonradan
yeniden iş yapmaz. Her biri kendi işinde ayrıntılandırılacak.

### B-35 · Push bildirim türleri ve yük biçimi

`PUT /me/push-device` var, `features.push_notifications` bugün `false`. Mobil ekibin kararı (K-09): iOS'ta doğrudan
APNs, Android'de FCM, hedefleme backend'de. Konuşulacaklar:
- Hangi bildirimler gönderilecek? Örnekler: plan hazır, şarj durağı arızalandı, şarj bitti, yeni yasal metin.
- Yük biçimi iki platformda ortak olsun:

  ```json
  {"aps": {"alert": {"title": "…", "body": "…"}, "sound": "yanki.wav"},
   "type": "station_status", "target": {"screen": "station_detail", "id": "…"}, "notification_id": "…"}
  ```

- Sessiz bildirime kritik iş yüklenmez.
- Kullanıcı tercihleri `GET`/`PUT /me/notification-settings` ile bağlantılı olsun.

### B-36 · Yolculuk paylaşma

Sürücünün bulunduğu konumu ve varış saatini bir bağlantıyla paylaşması (Yandex ve Google Maps'teki gibi). Önerilen
uçlar:
- `POST /journeys/{id}/share` → `{"url", "expires_at"}`;
- `DELETE /journeys/{id}/share`.

Bağlantıyı açan, yolculuk bitene ya da paylaşım kapanana kadar son checkpoint'i ve tahmini varış saatini görür. Web
sayfası backend'de. Gizlilik: konum yalnızca paylaşım açıkken ve en düşük ayrıntıyla gösterilir.

### B-37 · Toprak yoldan kaçınma

`RouteAvoidance` bugün `tolls`, `highways`, `ferries` ve `borders` değerlerini alıyor. Toprak ya da asfaltsız yoldan
kaçınma için `unpaved` değeri istenecek.

### B-38 · Haritada seçilen tahmini yolun plana aktarılması

Hedefler ekranında sürücü bir tahmini yol seçebiliyor (en çok 3 alternatif; Mapbox Directions'tan). "Plan"a basınca
backend'e yalnızca noktalar gidiyor, seçilen yol plana aktarılmıyor; şarj planı farklı bir yoldan çıkabiliyor.
Konuşulacak: `PlanCreate`'e bir yol ipucu eklenmesi. Örneğin seçilen yolun sadeleştirilmiş çizgisi
(`route_hint_polyline6`) ya da yolu belirleyen ara noktalar.

### B-39 · Türkiye dışında yer araması

Sözleşmeye göre yer araması sağlayıcıya `country=tr` gönderiyor ve Türkiye ile sınırlı. Uygulama birden fazla ülkede
yayınlanacak. Arama ülkesi `AppConfig.country_codes`'tan ya da kullanıcının konumundan gelmeli, sabit olmamalı.

### B-40 · Abonelik (Faz 2)

MVP'de her şey ücretsiz. Abonelik geldiğinde gerekecekler:
- App Store satın alımlarının sunucuda doğrulanması (App Store Server API ve Server Notifications);
- kullanıcının haklarını döndüren bir uç (ör. `GET /me/entitlements`);
- kapalı özelliklerde ortak bir hata kodu (ör. `403 entitlement_required`).

Android için Google Play doğrulaması da aynı uçtan dönmeli.

---

## 6. Sözleşmede kapandı, mobil taraf canlıda sınamadı

Backend'den bir şey beklenmiyor. Mobil taraf sınayınca bu listeden çıkacak.

| Konu | Sözleşme 1.4.0 | Neden sınanmadı |
|---|---|---|
| B-01 `Plan.failure`, SSE `failure_reason` | Tanımlı | Başarısız biten plan oluşturulamadı |
| B-05 `too_many_active_plans` / `rate_limited` (30 istek/dk) | Tanımlı | Sınır bilerek zorlanmadı |
| Kayıtlı numarayla giren misafirin kayıtlarının taşınması | Tanımlı | SMS gönderilmedi (B-07) |
| Misafirde `POST /journeys`, `/replans` ve kayıtlı plan uçlarında `403` | Tanımlı | Yazma yapılmadı |

## 7. Kapananlar (teşekkürler)

14 Aralık listesindeki şu maddeler sözleşme 1.2.0–1.4.0'da kapandı ve 16 Aralık'ta test ortamında doğrulandı:

| # | Konu |
|---|---|
| B-02 | Yolu olmayan hedef |
| B-03 | Alternatif planın kendi kimliği |
| B-04 | SSE'de uç olaydan sonra olay |
| B-06 | Misafirin plan hakkı |
| B-08 | Plan yanıtının boyutu |
| B-09 | Bilinmeyen yer kimliği |
| B-10 | `X-Request-ID` tanımı |
| B-11 | `422` `fields` anahtarları |
| B-12 | Sürüm numarası |
| B-13 | `features` ve `limits` anahtarları |
| B-14 | Nokta adında `""` |
| B-15 | Deniz ve aynı nokta |
| B-16 | Öneride `limit` ve ülke önceliği |
| B-17 | Kümede `expansion_zoom` |
| B-19 | Ürün alanları |

Ayrıntı ve `X-Request-ID`'ler `backend-eksikler.md`'nin "Kapananlar" tablosunda.

**Rica:** sözleşme değiştikçe yeni `info.version` ile aynı dosya adıyla (`onsarj-api.json`) ve belgenin başındaki
sürüm notuyla gönderilmeye devam edilsin.
