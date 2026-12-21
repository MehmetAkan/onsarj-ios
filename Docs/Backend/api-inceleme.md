# onsarj API v1: iOS incelemesi

**Tarih:** 2026-12-12 · **İncelenen:** `onsarj-api.json` (OpenAPI 3.0.3, v1.0.0)
**Kapsam:** Belgenin iOS uygulamasındaki mevcut ekran ve veri modeliyle karşılaştırılması.
**İlke:** Eksik veya hatalı görülen yerler backend tarafında düzeltilir; iOS bunları kendi tarafında telafi etmez.

---

## 0. Genel değerlendirme

Sözleşme sağlam ve iyi düşünülmüş. Özellikle şunlar iOS tarafını kolaylaştırıyor:

- Tek hata biçimi (`error.code`) ve `X-Request-ID`
- Misafir oturumu ve tek seferlik refresh kuralı
- Plan için `Idempotency-Key`
- Durum ve sonucun ayrılması (`status` / `feasibility`)
- `app-config.features` ile özellik açma/kapama
- Yer aramasının backend üzerinden yapılması (Mapbox maliyet ve şart riskini istemciden alıyor)

Aşağıdaki maddeler bağlantıdan önce ya da bağlantı sırasında netleşmeli.

---

## 1. Belge hataları (OpenAPI geçersiz; kod üretimini bozar)

Bazı `description` metinleri virgülden bölünmüş ve fazladan anahtar olmuş. OpenAPI doğrulayıcıları ve
kod üreticileri bu satırlarda hata verir:

| Yer | Bozuk içerik |
|---|---|
| `GET /vehicle-catalog` → `query` parametresi | `"description": "Marka", "model veya donanım metni.": null` |
| `DrivingProfile.consumption_kwh_per_100km` | `"bir ondalık.": null` |
| `DrivingProfile.is_standard` | `"adı değişmez.": null` |
| `StationMap.clustered` | `"değilse \`stations\` doludur.": null` |
| `Place.id` | `"saklanmaz.": null` |
| `PlanSummary.setup_duration_s` | `"kablo": null, "başlatma).": null` |

**İstek:** Belge bir OpenAPI doğrulayıcısından (örn. `swagger-cli validate`, Redocly) geçirilsin.

**Çözüldü (2026-12-14)**: v2'de altı satırın hepsi düzeldi; yapı denetiminde sorun yok (11.1).

---

## 2. Ekranlarımızda kullanılan ama API'de olmayan veriler

### 2.1 Hesap
| Bizde | API | Not |
|---|---|---|
| E-posta (isteğe bağlı) | `User`'da yok | Hesap ekranında var. Olmayacaksa iOS'tan kaldırılacak; karar gerekli. **API-2 (2026-12-12):** iOS'ta e-posta satırı gizli. `AccountRepository.supportsEmail` `false` dönüyor; backend alanı eklediğinde yalnızca depo değişecek, ekran hazır. |
| Destek kimliği (kısa, örn. `3052735`) | Yalnızca UUID `id` | Ayarlar'da "Destek için hesap kimliğiniz" satırı var. Kısa bir `support_code` önerilir; UUID destek için okunaksız. **API-2:** alan gelene kadar satır gizli (`supportID` `nil`). |
| Ad uzunluğu 2–60 | 1–80 | **Çözüldü (API-2):** sözleşmedeki 1–80 esas alındı. Ad ekranında iki alan var (Ad, Soyad). Her alan kırpıldıktan sonra en az 1 karakter ve en az bir harf içerir. Backend'e tek `full_name` gider: "Ad Soyad", tek boşlukla birleşik ve kırpılmış, en fazla 80 karakter. Aşılırsa "Devam" kapalıdır. **Android aynı kuralı uygulamalı.** |

### 2.2 İstasyonlar
| Bizde | API | Not |
|---|---|---|
| Müsaitlik: müsait / **kısmen dolu** / dolu / bilinmiyor + `2/4` | Özette tek `status` + `evse_count` | Pinin rengi ve `2/4` için özette **`available_evse_count` (nullable)** gerekli. Çok üniteli istasyonda özet `status`'un nasıl hesaplandığı da belgelenmeli. **Çözüldü (2026-12-14)**: `available_evse_count` eklendi (son 15 dk'da gözlenen müsait ünite; canlı veri yoksa `null`). Özet `status`'un hesabı hâlâ yazmıyor (soru 4). |
| Çalışma saatleri (24 saat / saatli, "Kapanış 22:00") | Yok | Detayda bölüm var. |
| Olanaklar (yemek, kafe, WC…) | Yok | Detayda, listede ve durak düzenlemede **süzgeç** olarak kullanılıyor. **Çözüldü (2026-12-14)**: `Amenity`, özet ve detayda `amenities`, `nearby` ve durak alternatiflerinde süzgeç. Test ortamında değer hep boş (kaynaklar vermiyor). |
| Tarifeler, fiyat, ödeme yöntemleri | Yok | Detayda "Üyelikler ve fiyatlandırma" bölümü. |
| Son başarılı şarj | Yok | Detayda. |
| İstasyon fotoğrafı | Yok | Yakındaki istasyonlar listesinde. |
| İstasyon adıyla arama | Uç nokta yok | Arama sayfasında istasyonlar yerlerle birlikte listeleniyor. Örn. `GET /stations/search?q=`. |

**Not:** Canlı veri yokken tüm istasyonların `unknown` (gri) görüneceğini biliyoruz. Bu beklenen bir durum, sorun değil.

**API-4:** Bu tablodaki bölümler istemcide gizlendi, istasyon adıyla arama kaldırıldı (9.1, 9.7).

### 2.3 Araç kataloğu
| Bizde | API | Not |
|---|---|---|
| Marka logosu | `VehicleBrand`'da yok | Marka listesinde logo var (yoksa genel simge). `logo_url` önerilir. |

### 2.4 Planlama: en büyük farklar
| Bizde | API | Not |
|---|---|---|
| **En çok 3 alternatif** (Önerilen / En hızlı / En az durak) ve karşılaştırma ("−14 dk · Enerji tasarrufu") | Tek sonuç | Plan sonucu ekranı alternatiflerle tasarlandı. **Çözüldü (2026-12-14)**: `alternatives` (en çok 2), `label`, `comparison`. |
| Durak başına **varış/çıkış saati** ve "Gün 2" ayracı | Yalnızca süreler; `departure_time` yok | İstemci saati süreleri toplayarak üretebilir, ama Android ile aynı sonucu vermesi için durak başına `eta` ve istekte `departure_time` önerilir. **Çözüldü (2026-12-14)**: `departure_time`, `RoutePoint.eta` / `etd`. |
| **Durağı düzenle** kısıtları: istasyon değiştir, bu yolculukta kaçın, sabitle, en az mola süresi, durak çıkış yüzdesi, yalnızca yol yönü | Yok | Ekran tamamlandı. **Çözüldü (2026-12-14)**: `PlanCreate.constraints` (`PlanConstraints`), sert kısıt. |
| **Kalıcı kaçınılan istasyonlar** | `RoutePreferences`'ta yalnızca ağlar var | `avoided_station_ids` önerilir. **Çözüldü (2026-12-14)** (10.2). |
| **Durak alternatifleri** (toplam süre etkisi, sapma, yol yönü / U dönüşü) | Uç nokta yok | Örn. `GET /plans/{id}/charge-stops/{index}/alternatives`. Yol yönü ve süre etkisi istemcide doğru hesaplanamaz. **Çözüldü (2026-12-14)**: uç nokta eklendi. |
| Şarj durağında müsaitlik, olanak, puan | `ChargeStop`'ta yok | Durak kartında gösteriliyor. Ya `ChargeStop`'a eklensin ya da her durak için ayrı detay isteği atılacak (tercih edilmez). **Çözüldü (2026-12-14)**: `ChargeStop.station` (`StationSummary`). |
| Plan için sürüş profili seçimi | Yalnızca aracın etkin profili | Uygun; yalnızca bilgi. |

### 2.5 Yer araması ve kategoriler
| Bizde | API | Not |
|---|---|---|
| Ana sayfa çipleri: Restoranlar, Kafeler, Camiler, Market, ATM… | `PlaceCategory` enum | Uyumlu. |
| "Ara"ya basınca sonuç listesi | `suggest` en çok kaç sonuç dönüyor? | `limit` parametresi yok; belirtilmeli. |

---

## 3. Netleşmesi gereken sorular

1. **Yer sağlayıcısı ve saklama:** `/places/*` arkasında hangi sağlayıcı var (Mapbox Search Box mı)? Mapbox Search Box sonuçları **geçicidir** ve saklanamaz (Mapbox Product Terms, 2026-10-20, md. 1.9(v), 2.7.2). `POST /me/saved-places` ve `POST /me/saved-plans` ise bu aramadan gelen koordinatları backend'de **kalıcı** saklıyor. Bu, sağlayıcının şartlarıyla çelişebilir. Hukuki doğrulama gerekli. Saklanabilir kayıt için sağlayıcının kalıcı geocoding yöntemi gerekebilir.
2. **Navigasyon:** `POST /journeys` açıklaması Mapbox **Navigation SDK**'yı varsayıyor. Bu kararın proje sahibiyle kesinleşmesi gerekiyor (maliyet: aktif kullanıcı ve yolculuk başına).
3. **İstasyon kimlikleri:** `network_id` nullable. Ağı olmayan istasyon nasıl gösterilmeli (adı mı, "Bağımsız" mı)?
   **API-4 (proje sahibinin kararı):** ağı olmayan istasyonda başlıkta yalnızca istasyon adı durur; "Bağımsız" gibi
   bir ad uydurulmaz. `network_id` var ama `network_name` yoksa da ağ yok sayılır. Test ortamında ağsız istasyon
   görülmedi (Antalya ve İstanbul'da 1516 istasyon). Android aynı kuralı uygulamalı.
4. **Özet `status`:** Bir istasyonun ünitelerinden biri dolu, biri boşsa özet `status` ne döner?
5. **Plan SSE:** `/plans/{id}/events` bir `GET`, ama `Authorization` başlığı gerekiyor. Sorun yok. Yalnızca akışın da `X-Request-ID` taşıdığı teyit edilsin.
   **Çözüldü (2026-12-14)**: test ortamında akış yanıtı `X-Request-ID` taşıyor (`28cebb90-38b6-4254-a3f8-b848f13281c2`). Başlık
   belgede hâlâ tanımlı değil (6.1 madde 1).
6. **Hız sınırları:** `suggest` için istemci başına sınır nedir? 300 ms bekleme yeterli mi?
7. **Refresh süresi istemcide dolmuşsa:** `refresh_expires_at` istemcinin saatine göre geçmişse ne yapılmalı? Belge
   söylemiyor. iOS şu an **istek atmadan** oturumu bitiriyor: Keychain temizlenir, yeni misafir oturumu açılır. Saat
   farkı yüzünden sunucunun hâlâ geçerli saydığı bir token boşa gidebilir; sunucu tarafında bir tolerans var mı?
   Android aynı kuralı uygulamalı.
8. **`POST /auth/guest` 429:** Yeniden deneme politikası nedir, misafir oluşturma sınırı neye göre (IP, cihaz)? iOS
   açılış başına **bir kez** deniyor; başarısızsa uygulama yine açılır, ağa bağlı işlemler hata gösterir, sonraki
   açılışta yeniden denenir. Aynı açılışta `Retry-After` beklenip yeniden denenmez.
9. **Yanıtta olmayan özellik anahtarı:** `features` içinde bir anahtar yoksa özellik açık mı kapalı mı sayılmalı?
   (bkz. 6.1 madde 2). **Varsayım (API-2, proje sahibi):** backend yanıtlayana kadar yanıtta olmayan anahtar **kapalı**
   sayılır (`AppConfig.isEnabled` `false` döner). Android aynı varsayımı uygulamalı.

---

## 4. iOS'un kendi işi (bilgi; backend'den bir şey beklenmiyor)

- `snake_case` → Swift eşlemesi, birim dönüşümleri (`_m` → km, `_s` → dk, `soc_fraction` → %)
- Token'ların Keychain'de saklanması, tek seferlik refresh, `Idempotency-Key` üretimi
- Plan için SSE istemcisi ve kopmada `GET /plans/{id}` yoklaması
- `stations/map`'te `clustered: true` geldiğinde sunucu kümelerinin çizilmesi
- `app-config.features` ile kapalı özelliklerin gizlenmesi
- Tanınmayan enum değerlerinin hata sayılmaması

---

## 5. Önerilen bağlantı sırası (iOS)

1. Ağ katmanı, `app-config`, misafir oturumu, token yönetimi (**iOS'ta bağlandı**, API-1, bkz. 6)
2. Telefonla giriş (OTP), `/me`, çıkış, hesap silme
3. Araç kataloğu, garaj, sürüş profilleri
4. İstasyon haritası, yakındakiler, detay, şarj ağları
5. Rota tercihleri, yer araması (backend)
6. Plan (asenkron + SSE)
7. Kayıtlı yerler, kayıtlı planlar, favoriler, oylar, rızalar
8. Yolculuk ve navigasyon

Her adımda görülen eksikler bu belgeye eklenerek backend'e iletilir.

---

## 6. API-1 bulguları (2026-12-12): ağ katmanı, misafir oturumu, `app-config`

### 6.1 Belgede eksik

1. **`X-Request-ID` yanıt başlığı olarak tanımlı değil.** Yalnızca genel açıklamada geçiyor; hiçbir yanıtın
   `headers` bölümünde yok. Gerçek yanıtlarda var (`X-Request-Id`) ve hata gövdesindeki `request_id` ile aynı (test
   ortamında denenen iki hata yanıtında). Öneri: `components.headers` altında tanımlanıp tüm yanıtlara eklensin;
   başarılı yanıtlarda da her zaman döndüğü yazılsın (iOS günlüğe ve hata nesnesine bu başlığı yazıyor).
2. **`features` ve `limits` anahtar listesi yok** (yalnızca `additionalProperties`). Test ortamı şunları dönüyor:
   - `features`: `station_ratings`, `driving_profiles`, `pricing`, `live_availability`, `guest_planning`,
     `elevation_aware_energy`, `push_notifications`, `saved_plans`
   - `limits`: `max_vehicles`, `max_saved_plans`, `max_saved_places`, `max_profiles`

   Her anahtarın anlamı, birimi ve kararlılık kuralı (anahtar kaldırılırsa ne olur) belgede yazılmalı. iOS ve Android
   aynı listeye bakmalı. iOS tanımadığı anahtarı yok sayar; anahtar yoksa ne yapılacağı soru 9'da.

### 6.2 Belge ile gerçek yanıt (test ortamı `https://testapi.onsarj.co/v1`)

| İstek | Durum | `X-Request-ID` | Sonuç |
|---|---|---|---|
| `POST /auth/guest` (uygulama, 1. açılış) | 201 | `d58428d6-9bf5-490c-bd23-eae145b31db0` | `Session` şemasına uyuyor; iOS çözdü ve Keychain'e yazdı |
| `GET /app-config` (uygulama, 1. açılış) | 200 | `6cb34371-171b-42b6-8781-eee7f219acd1` | Tüm zorunlu alanlar var |
| `GET /app-config` (uygulama, 2. açılış) | 200 | `8a701eb4-c2e6-40b0-9a90-00ebfd751fad` | 2. açılışta `POST /auth/guest` **atılmadı**; saklı oturum kullanıldı |
| `GET /me` (token'sız) | 401 | `52349896-387d-456f-8025-fc00c05f394c` | `unauthenticated`; `Error` şemasına uyuyor |
| `POST /auth/refresh` (geçersiz token) | 401 | `5d6ebdfc-5299-443e-be5a-3e5980f2a5cb` | `invalid_refresh_token`; `Error` şemasına uyuyor |

Uyumsuzluk bulunmadı. Gövdeler ve token'lar kaydedilmedi; yalnızca alan adları ve kodlar karşılaştırıldı.

---

## 7. API-2 bulguları (2026-12-12): telefonla giriş, hesap, kayıt kuralı (K-30)

### 7.1 Sorular

1. **Var olan numarayla doğrulamada misafirin kayıtları:** Belge yalnızca "yeni numarada misafir hesaba dönüştürülür,
   kayıtları korunur" diyor. Numara zaten kayıtlıysa misafirin araçları, tercihleri ve kayıtlı yerleri ne olur
   (birleşir mi, kaybolur mu)? iOS bir şey yapmıyor; yanıtta gelen oturuma geçiyor, eski çifti bırakıyor.
2. **`429` ve `Retry-After`:** `otp/start` ve `otp/verify` için `Retry-After` her zaman dönüyor mu? iOS başlık varsa
   "x sn sonra tekrar dene", yoksa "Biraz sonra tekrar dene" gösteriyor.
3. **Telefon doğrulaması:** Sözleşmede `phone` için desen yok (yalnızca "E.164" açıklaması). Sunucu hangi kuralı
   uyguluyor (yalnızca E.164 biçimi mi, numara türü/ülke denetimi mi)? iOS numarayı libphonenumber kurallarıyla
   (`PhoneNumbers`, K-21) geçerli saymadan "Devam"ı açmıyor; sunucunun reddettiği numara alanın altında hata olarak
   gösteriliyor. Android aynı kural kaynağını kullanmalı.
4. **Adı boş kayıtlı hesap:** `is_new_user` `false` ama `full_name` `null` gelirse iOS ad adımını yine gösteriyor
   (kullanıcı ad adımında uygulamayı kapatmış olabilir). Backend bu durumu bekliyor mu? Android aynı kuralı
   uygulamalı.
5. **`expires_in_s`:** iOS kodun süresini ekranda göstermiyor. Süresi dolan kod `400 invalid_code` ile dönüyor
   (test ortamında doğrulandı). Yeterli mi, yoksa ayrı bir kod (`code_expired`) planlanıyor mu?

### 7.2 Bilgi (backend'den bir şey beklenmiyor)

- **Doğrulama misafir token'ıyla gider** (`security: [{}, bearerAuth]`). Başarılı yanıttaki çift Keychain'e yazılır,
  eski çift bırakılır.
- **Çıkış:** `POST /auth/logout` `401` dönerse (oturum sunucuda zaten geçersiz) çıkış yine yerelde tamamlanır:
  Keychain temizlenir, yeni misafir açılır. Diğer hatalarda çıkış yapılmaz, kullanıcıya hata gösterilir.
- **`403 registration_required`:** Herhangi bir istekte gelirse iOS kayıt/giriş modalını açar. Modal yalnızca ana
  harita, Hedefler ya da Ayarlar öndeyken açılır. Başka bir sayfa açıksa (arama, istasyon, garaj) modal açılmaz ve
  istek hatası o sayfada gösterilir.
- **Plan kuralı (K-30):** Misafir "Plan"a bastığında iOS plan isteği göndermez, modal açar. Bu, backend'in
  `guest_planning` bayrağından bağımsız bir ürün kararıdır.

### 7.3 Belge ile gerçek yanıt (test ortamı)

SMS gönderen istek atılmadı. Kod gönderme yalnızca geçersiz numarayla denendi.

| İstek | Durum | `X-Request-ID` | Sonuç |
|---|---|---|---|
| `POST /auth/otp/start` (`"+90123"`) | 422 | `5ad3836d-2180-433b-8577-98e2e80fbe64` | `validation_failed`, `fields.phone` var; `Error` şemasına uyuyor; iOS `invalidPhoneNumber`'a eşliyor |
| `POST /auth/otp/verify` (bilinmeyen `challenge_id`) | 400 | `9383f5d0-a8a1-4515-9086-7a180f9a9213` | `invalid_code`; iOS `invalidCode`'a eşliyor |

Uyumsuzluk bulunmadı.

---

## 8. API-3 bulguları (2026-12-12): araç kataloğu, garaj, sürüş profilleri

### 8.1 Soru: nominal batarya kapasitesi

Araçlarınız listesinde ad "BYD Dolphin 2023 60,5 kWh" biçiminde. Sağlık düşünce bu sayı da küçülecek ve kullanıcının
bildiği model kapasitesiyle uyuşmayacak. `UserVehicle`'a nominal kapasite (`nominal_battery_capacity_kwh` gibi)
eklenebilir mi? Backend cevaplayana kadar gelen değer gösterilir.

Test ortamında doğrulandı: `battery_capacity_kwh` sağlık uygulanmış geliyor (sağlık 100 → 60,5; `PATCH
battery_health_percent: 80` sonrası 48,4). iOS menzil hesabında sağlığı ikinci kez uygulamıyor.

### 8.2 Bilgi: varsayılan boya rengi

`UserVehicleCreate.color_hex` gönderilmezse backend saf beyazı (`#FFFFFF`) yazıyor. Bu değer iOS'un boya listesinde
(`VehiclePaint`: siyah, gri, beyaz `#F2F2F2`, mavi, kırmızı, turuncu, sarı, yeşil) yok; araç ayarlarında hiçbir boya
seçili görünmezdi. iOS her eklemede `#F2F2F2` gönderiyor. Ortak renk listesini iki platform da aynı bilmeli:
Android aynı sekiz değeri kullanmalı ya da liste backend'den gelmeli.

### 8.3 Görseller (K-24)

Test ortamında hiçbir varyantta ve araçta `image_url` yok (katalogda tüm varyantlar, garajda eklenen araçlar). K-24'e
göre görseller backend'den gelecekti. iOS adres geldiğinde gösteriyor, yoksa görselsiz kart ve satır çiziyor.

### 8.4 Soru: konnektör düzenleme

`UserVehicleUpdate`'te `connectors` yok; konnektörler varyanttan geliyor. Adaptör kullanan kullanıcı (ör. CHAdeMO
adaptörü olan CCS araç) bunu nasıl bildirecek? Plan isteğinde konnektörler araçtan mı okunuyor? iOS'ta "Konnektör
türleri" satırı şimdilik salt okunur; düzenleme sayfası kaldırıldı.

### 8.5 Soru: `consumption_multiplier`

`UserVehicle.consumption_multiplier` test ortamında `1` geliyor; belgede ne zaman değiştiği ve neyi etkilediği yazmıyor.
iOS DTO'da çözüyor, gösterilmiyor ve hesapta kullanılmıyor. Kullanıcı mı ayarlayacak, plan motoru mu öğrenecek?

### 8.6 Bilgi: standart profilin kimliği

Test ortamında standart profilin `id`'si aracın `id`'siyle aynı geliyor (ör. araç `01a26abe-7239-…`, standart profil
`01a26abe-7239-…`). `PUT /driving-profiles/{profile_id}` bu kimlikle çalışıyor. iOS kimlikleri opak tuttuğu için sorun
yok; bilerek mi yapıldığı ve kalıcı mı olduğu belgeye yazılmalı. Standart profil güncellenirken ad değişmeden
gönderiliyor; test ortamı kabul ediyor.

### 8.7 Bilgi: adı olmayan varyantlar

İlk 100 varyantın 5'inde `variant` `null`. iOS bu satırlarda yalnızca özeti gösteriyor ("2023 · 60,5 kWh · CCS2,
Type 2").

### 8.8 Bilgi: diğer

- **Marka logosu** hâlâ yok (2.3); satırlarda genel simge var.
- **`nickname` en çok 40 karakter** (sözleşme). iOS ad alanında sınırı istemcide denetlemiyor; daha uzun ad `422`
  alır ve "Değişiklik kaydedilemedi" gösterilir.
- **`app-config.limits`:** test ortamında `max_vehicles` 10, `max_profiles` 10, `max_saved_places` 50,
  `max_saved_plans` 50. Anahtarlar belgede yok (K-14 açık noktası). iOS `max_vehicles` ve `max_profiles`'ı `409`
  metninde kullanıyor; anahtar yoksa sayısız metin gösteriyor.

### 8.9 Belge ile gerçek yanıt (test ortamı)

Uygulama (Debug, gerçek backend, iOS 27 simülatörü, yeni misafir oturumu) ile tüm akış:
1. Marka → model → varyant ve ekleme.
2. Kart.
3. Ayarlar: ad, boya, bozulma; yeni profil, standart profilin hızı, profil silme.
4. İkinci araç ve varsayılan değiştirme.
5. Silme.

Gövdeler ve token'lar kaydedilmedi.

| İstek | Durum | `X-Request-ID` |
|---|---|---|
| `POST /auth/guest` | 201 | `de1b186f-fa01-45e8-b62e-4ae9cbc9ad78` |
| `GET /app-config` | 200 | `439669a9-13a1-4116-bd83-8a3c278c2e48` |
| `GET /me/vehicles` (boş garaj) | 200 | `3def5f52-471f-4a97-b254-ef789ffe8c0b` |
| `GET /vehicle-catalog/brands` | 200 | `f499abfc-940b-4f92-bdb5-f8acc308c8fa` |
| `GET /vehicle-catalog/brands/byd/models` | 200 | `501ef803-9ed9-44c7-a17b-a401395f828d` |
| `GET /vehicle-catalog/brands/byd/models/atto-3/variants` | 200 | `9e0c561d-bffd-49a8-bc0e-018c4c4d8f84` |
| `POST /me/vehicles` (ilk araç) | 201 | `4591778c-2ff8-407b-b85a-154b777b1943` |
| `PATCH /me/vehicles/{id}` (`nickname`) | 200 | `2ddcd1fa-8a68-4951-a11c-eb2e8dd01d0e` |
| `PATCH /me/vehicles/{id}` (`color_hex`) | 200 | `cae99abf-4992-4f80-a8bf-f8eee78abfbe` |
| `PATCH /me/vehicles/{id}` (`battery_health_percent`) | 200 | `3293fcaa-d4ab-48aa-bf1e-3836562f2954` |
| `POST /me/vehicles/{id}/driving-profiles` | 201 | `f8ca6d1f-5a60-4970-b458-de274ed6bc9f` |
| `PUT /me/vehicles/{id}/driving-profiles/{standart}` | 200 | `3e057c85-5e3e-43dc-a179-af7c0e5948da` |
| `DELETE /me/vehicles/{id}/driving-profiles/{profil}` | 200 | `6e97c967-e6f9-4e1d-94ab-4c32bffe8ced` |
| `POST /me/vehicles` (ikinci araç) | 201 | `2d0c5238-de97-46a9-aa2c-241f3a8a41de` |
| `PATCH /me/vehicles/{id}` (`is_default: true`) | 200 | `233fe8a3-3ed6-408f-82b4-359b068f2e84` |
| `DELETE /me/vehicles/{id}` | 204 | `5ceed4ef-7ab6-4c60-b866-071e149b5cfa` |

Ayrıca, kapasite denetimi için curl ile (ayrı misafir oturumu):

| İstek | Durum | `X-Request-ID` |
|---|---|---|
| `POST /me/vehicles` | 201 | `c1d1fd79-ac72-4f9f-8e21-83061b336124` |
| `PATCH /me/vehicles/{id}` (`battery_health_percent: 80`) | 200 | `a539b7b9-f1f0-49da-aa79-853b8190d90c` |
| `DELETE /me/vehicles/{id}` | 204 | `b60b5e86-5424-4e68-93ad-333271bc9a96` |

Bu yanıtlar şemaya uyuyor. Ara `GET /me/vehicles` istekleri tabloya alınmadı; hepsi 200. Belgeyle tek fark 8.6'daki
standart profil kimliği. Bu, belgede yazmayan bir davranış; çelişki değil.

---

## 9. API-4 bulguları (2026-12-13): istasyonlar ve şarj ağları

### 9.1 Gizlenen bölümler (sözleşmede yok)

İstasyon detayında çalışma saatleri, son başarılı şarj, "Üyelikler ve fiyatlandırma" (tarifeler, fiyat, ödeme
yöntemleri) ve olanaklar; yakındaki istasyonlar kartında olanak simgeleri ve fotoğraf çizilmiyor. Varsayılan ya da
tahmini değer gösterilmiyor. Alanlar sözleşmeye eklenirse yalnızca DTO ve eşleme değişir; görünümler hazır (2.2).

### 9.2 Soru: özette müsait ünite sayısı

Özette yalnızca `status` ve `evse_count` var. Liste kartı bu yüzden "2/4" değil, durum rengiyle "4 ünite" gösteriyor;
detayda müsaitlik ünitelerden sayılıyor. Kartta da "2/4" için özette `available_evse_count` (nullable) gerekli (2.2).

**Çözüldü (2026-12-14)**: alan eklendi (2.2). Bağlanması ayrı görev (11.5).

### 9.3 Bilgi: canlı durum yok

Test ortamında 1516 istasyonun hepsi `status: "unknown"`, hiçbir ünitede `status_observed_at` yok. Pinler ve kartlar
gri, detaydaki soket rozetleri gri ve yalnızca toplamı gösteriyor. `available_only=true` boş liste döndürüyor; ekran
"Bu filtrelerle istasyon bulunamadı" gösteriyor. Canlı veri gelince istemcide değişiklik gerekmiyor.

### 9.4 Soru: sunucu kümesine dokununca ne olmalı

**Çözüldü (sözleşme 1.2.0, 2026-12-16):** kümede `bbox` ve `expansion_zoom` var; iOS `expansion_zoom`'u kullanıyor
(`stations.md`). Aşağısı eski metin.

`StationCluster` yalnızca `count` ve konum taşıyor; kümenin kapsadığı kutu ya da dağıldığı yakınlaşma yok. iOS
kümeye dokununca haritayı sabit iki düzey yakınlaştırıyor (`StationLayer.serverClusterZoomStep`). Kümeye
`expansion_zoom` ya da `bbox` eklenebilir mi? Kümeleme eşiği de belgelenmeli: test ortamında 797 istasyonluk bölge
kümesiz, 3631 istasyonluk bölge (İstanbul, zoom 8) kümeli geldi; eşik `zoom`'a değil eşleşme sayısına bağlı görünüyor
(Türkiye'nin tamamı zoom 14'te de kümeli).

### 9.5 Bilgi: istemcinin harita istekleri

İstemci yakınlaşma 5'in altında istek atmıyor (proje sahibinin kararı). Kümesiz yanıt alınan bölge yakınlaşmadan
bağımsız hatırlanıyor; kümeli yanıt yalnızca aynı tam sayı yakınlaşmada. Android aynı kuralı uygulamalı.

### 9.6 Bilgi: eski kimlikler

`GET /charging-networks?ids=` UUID olmayan bir kimlik görünce isteğin tamamını `422 validation_failed` ile reddediyor
(`fields.ids`). iOS, sözleşmeden önceki fixture kimliklerini (`net_*`) kayıtlı rota tercihlerinden bir kez siliyor;
aramadaki istasyon geçmişinde eski kimlik (`st_*`) `404` alınca kayıt sessizce siliniyor. Plan hâlâ fixture'dan
geldiği için (API-6) plandan açılan istasyon detayı gerçek ortamda `404` alıyor.

### 9.7 Bilgi: istasyon adıyla arama

Uç nokta yok (2.2); arama sayfası yazarken yalnızca yer önerisi gösteriyor, istasyonlar yalnızca geçmişte.


### 9.8 Gerçek ortam denemesi (`testapi.onsarj.co`, 2026-12-13)

Sözleşmeyle gerçek yanıt arasında alan farkı yok: harita, yakındakiler, detay ve ağ yanıtlarındaki anahtarlar şemayla
birebir. Detay token'sız da `200` dönüyor (sözleşmede güvenlik isteğe bağlı); uygulama misafir token'ıyla istiyor.

| İstek | Sonuç | X-Request-ID |
|---|---|---|
| `GET /stations/map` Antalya merkez, zoom 13 | 200, kümesiz, 237 istasyon | `ce50bd9f-3a90-45fb-a54d-6929cf498746` |
| `GET /stations/map` Antalya bölgesi, zoom 8 | 200, kümesiz, 797 | `6cff52de-0fd5-44ec-b422-70757991fd1a` |
| `GET /stations/map` İstanbul bölgesi, zoom 8 | 200, kümeli, toplam 3631, 77 küme | `1b310f5f-4fa1-4233-ae50-fb6904c22913` |
| `GET /stations/map` Türkiye, zoom 5,2 | 200, kümeli, toplam 13325, 79 küme | `a01b199c-2031-43a5-8eb5-dbed243895fc` |
| `GET /stations/nearby` `sort=power&min_power_kw=50&min_evse_count=4` | 200, 50 | `0e50f665-050e-4f6d-b3f6-5aaaca69922d` |
| `GET /stations/nearby` `available_only=true` | 200, 0 (9.3) | `b4c9fab9-d0ba-4fdf-b65b-49225719763f` |
| `GET /stations/{id}` | 200 | `750a511c-4d8e-45e4-b2e1-ee83d41809ad` |
| `GET /stations/{id}` eski kimlik (`st_050`) | 404 `not_found` | `554585e5-357a-4a9f-942a-ae55746edf3e` |
| `GET /charging-networks` | 200, 177 ağ, hiçbirinde logo yok | `03d0b95b-b79c-44a7-904e-540f6035f2c0` |
| `GET /charging-networks?query=ESARJ` | 200, "Eşarj" (aksan ve büyük harf duyarsız) | `7f5b9bcb-0f95-4b8b-b0c1-ac8cb3f42be7` |
| `GET /charging-networks?ids=` (2 var, 1 yok) | 200, 2 ağ; bilinmeyen kimlik sessizce atlanıyor | `c776c6b0-7e19-4505-96fa-b025c5b1f8a2` |
| `GET /charging-networks?ids=net_zes` | 422 `validation_failed`, `fields.ids` (9.6) | `f827f2e9-378f-42f8-bb6a-8f157dfb33fe` |
| Uygulama (iOS 27): listeden detay `GET /stations/01a260af-…` | 200 | `9b05c2fe-4bbb-4d9d-98f4-732c90f561b4` |
| Uygulama (iOS 18): Antalya ve İstanbul'da uzaklaşma, 16 harita isteği | hepsi 200; ör. son İstanbul isteği | `bc5abfcc-7f36-4b28-b9f2-e16a6d254fc5` |

Antalya ve İstanbul'daki 1516 istasyonda: her istasyonun ağ kimliği ve adı var; `network_logo_url` hep `null`;
`max_power_kw` ve `evse_count` hep dolu; konnektör türleri `type2`, `ccs2`, `chademo`.

## 10. API-5 bulguları (2026-12-13): rota tercihleri ve yer araması

### 10.1 Belge hatası: `Place.id`

`components.schemas.Place.properties.id` içinde açıklama ikiye bölünmüş: `"description": "Sağlayıcı kimliği; yalnızca
retrieve için kullanılır"` ve ayrı bir anahtar olarak `"saklanmaz.": null`. JSON geçerli ama şemada anlamsız bir anahtar
var; açıklama "… kullanılır, saklanmaz." olmalı.

**Çözüldü (2026-12-14)**: v2'de düzeldi.

### 10.2 Soru: kalıcı kaçınılan istasyonlar

Plandaki "Durağı düzenle" → "Her zaman" ile eklenen istasyonlar (`avoided_station_ids`) `RoutePreferences` şemasında
yok. İstemci onları şimdilik cihazda tutuyor; kullanıcı cihaz değiştirince kaybolur. Plan isteğine (`POST /routes/plan`)
nasıl gideceği de belirsiz. API-6'da (plan) konuşulacak.

**Çözüldü (2026-12-14)**: `RoutePreferences.avoided_station_ids` (≤50, sert kısıt) eklendi; planda kullanılmadığı test ortamında
doğrulandı. İstasyonlar API-6'da cihazdan backend'e taşınacak; dikkat: `PUT` nesnenin tamamıdır, alanı göndermeyen
istemci kayıtlı istasyonları siler (11.4).

### 10.3 Bilgi: "kayıt yok" ile "varsayılanlar" ayırt edilemiyor

`GET /me/route-preferences` kayıt yokken de varsayılanları döndürüyor. Cihazdaki eski tercihlerin tek seferlik geçişi
için istemci varsayılan yanıtı "kayıt yok" sayıyor: cihazdaki kayıt varsayılan değilse `PUT` ile taşınıyor. Kullanıcı
başka bir cihazda tercihlerini bilerek varsayılana döndürdüyse eski cihazdaki kayıt onları bir kez ezer. Backend bir
`updated_at` ya da `is_default` alanı verirse bu belirsizlik kalkar (isteğe bağlı).

**Çözüldü (2026-12-14)**: yanıt `StoredRoutePreferences`; kayıt yoksa `updated_at: null`, varsayılana bilerek dönülünce dolu (test
ortamında doğrulandı). iOS geçiş kuralı henüz buna çevrilmedi (11.5).

### 10.4 Bilgi: misafir kaydı

Misafir oturumu tercihleri okuyup yazabiliyor (`GET` ve `PUT` 200); token'sız istek `401 unauthenticated`. Sözleşmeyle
uyumlu.

### 10.5 Belge ile gerçek yanıt

| Durum | Belge | Gerçek | X-Request-ID |
|---|---|---|---|
| `PUT /me/route-preferences`, UUID olmayan ağ kimliği | `422 validation_failed` | `400 invalid_json` ("invalid UUID length") | `8a60f86a-d818-40a5-942a-fa07963ec99a` |
| `GET /places/retrieve/{id}`, bilinmeyen kimlik | `404` | `500 internal_error` | `a253dcee-c07a-44f7-ac6c-ca83b2177a6b` |
| `GET /places/suggest`, sonuç sayısı | `limit` yok, belirtilmemiş | 8 sonuç | `f56a6d16-66a9-46b5-8b69-8fd6c30afab7` |
| `suggest` adres önerilerinde `address` | — | Adı da içeriyor ("X Sokak, Selçuk, X Sokak, …"); satırda ad iki kez görünüyor | `63049a97-af65-43a3-a2bd-496d25c28d60` |

**Durum (2026-12-14):** UUID biçimli bilinmeyen ağ artık `422` (`6e2f16f4-4b72-4edb-b71c-0e9db4d8bb12`), ama UUID
olmayan değer hâlâ `400 invalid_json` (`aabb7a0e-0bd2-476b-bfc8-dd29fd65789b`): Açık. Bilinmeyen yer kimliği hâlâ `500`
(`464081b9-c982-42d4-bf5a-63386bc4e54b`): Açık. `limit` belgede yok, gönderilen `limit=3` yok sayılıyor (8 sonuç,
`ed16ffa7-5421-40e6-9be5-ccf4a710a1b0`): Açık. Adres önerilerinde ad tekrarı sürüyor (5 öneriden 4'ünde,
`798144f3-0f8e-4dca-89dd-7f4b3890b0d9`): Açık.

İstemci bunları telafi etmiyor: `400` ve `500` "kaydedilemedi" / "yer alınamadı" olarak görünüyor; satır "ad, adres"
biçiminde gösteriliyor. Önerilen: geçersiz değerde `422`, bilinmeyen kimlikte `404`, öneride `address` adı tekrar
etmesin (Mapbox `place_formatted` gibi). `PUT` eksik alanı varsayılana döndürüyor (belgedeki "tamamı" kuralıyla uyumlu).

### 10.6 Gerçek ortam denemesi (`testapi.onsarj.co`, 2026-12-13)

curl ile (misafir oturumu `24a8de63-91ae-4de4-8df5-07172b99b3f3`):

| İstek | Sonuç | X-Request-ID |
|---|---|---|
| `GET /me/route-preferences` (kayıt yok) | 200, varsayılanlar | `88a8b4d8-aeae-4812-aac4-acfc5e077ed1` |
| `PUT /me/route-preferences` (tekrar eden kaçınma, iki listede aynı ağ) | 200, düzeltilmiş: tekrar atıldı, ağ tercih edilende kaldı | `06f44e07-e3fd-463c-a982-5ec1a66f8508` |
| `GET /me/route-preferences` (yeniden) | 200, saklanan hal | `f2e42bae-9863-4925-adc2-52fcbb8f6043` |
| `PUT` yalnızca `charge_stops` | 200, diğer alanlar varsayılana döndü | `f4a6ada5-3660-4305-8d13-1b9c592cd766` |
| `GET /places/suggest` 1 karakter | 422 `validation_failed`, `fields.q` | `4ebdc622-cf30-47a0-9c0f-b9d6c69722cc` |
| `GET /places/retrieve/{id}` (öneriden) | 200, koordinatlı | `d951dffe-202b-48af-ba5c-9a16448a272f` |

Uygulama (iOS 27 simülatörü, Debug, gerçek backend, misafir): şehir, işletme ve adres araması → Hedefler ve tahmini rota;
durak stratejisi, kaçınma ve ağ değişikliği → yeniden açılış → tercihler korundu.

| Adım | İstek | Sonuç | X-Request-ID |
|---|---|---|---|
| Şehir | `GET /places/suggest` | 200 | `63049a97-af65-43a3-a2bd-496d25c28d60` |
| | `GET /places/retrieve/{id}` | 200 | `e09c9607-587a-44b0-95eb-cc12c7c07f9d` |
| İşletme | `GET /places/suggest` | 200 | `1c8af9a9-9c4d-4be0-a877-3908d3af3173` |
| | `GET /places/retrieve/{id}` | 200 | `56476ae7-4ae0-49b6-8cb6-229d8fe712c2` |
| Adres | `GET /places/suggest` | 200 | `cd29cdca-6b6d-45ec-a5cd-8e900a487497` |
| | `GET /places/retrieve/{id}` | 200 | `fe073c0e-5a98-4ce4-a34e-9abfc38e0878` |
| Plan seçenekleri açıldı | `GET /me/route-preferences` | 200 | `679f68f2-62b6-4f44-affe-bde246ab5a01` |
| "En az" + "Otoyollar" (tek istekte birleşti) | `PUT /me/route-preferences` | 200 | `cef8d37b-f381-4000-bdd7-f28540a9f4c0` |
| ZES kaçınılanlara | `PUT /me/route-preferences` | 200 | `5bc8a845-8cab-4164-b6fd-bcd2ff088ffa` |
| Yeniden açılış, plan seçenekleri | `GET /me/route-preferences` | 200, değişiklikler korunmuş | `f2ba7893-8f8a-4619-a3b6-6d6be829d2c7` |
| Varsayılana dönüş | `PUT` ×2 | 200 | `8638c7a3-29c9-4056-a915-7e8e7253e225`, `055361c2-88ee-44f9-a3c5-d35494f7ee4c` |

Önerilerin ilk isteği sayfanın 300 ms beklemesinden ve 2 karakter sınırından sonra gidiyor; yazma boyunca tek
`suggest` görüldü. Açılıştaki ilk `GET` `401 invalid_token` aldı, token yenilenip tekrarlandı (`b5eaddf2-…` →
`8839b1e8-…`).

---

## 11. Backend güncellemesi (2026-12-14): sözleşme v2 doğrulaması

Backend'in güncel sözleşmesi `onsarj-api-v2.json` adıyla teslim edildi; içeriği esas belge `onsarj-api.json`'a
yazıldı ve ayrı dosya kaldırıldı (11.4 madde 4). Bu bölüm neyin gerçekten değiştiğini ve test ortamındaki karşılığını kaydeder.

### 11.1 Sözleşme doğrulaması

**Yöntem:** üçüncü parti araç kurulmadı. Python standart kütüphanesiyle yazılan bir betik denetledi:
- JSON ayrıştırma ve yinelenen anahtarlar;
- OpenAPI 3.0.3 nesnelerinde izinli anahtarlar (kök, `info`, yol, işlem, parametre, istek gövdesi, yanıt, başlık,
  şema, `components`) ve `null` değerli anahtarlar;
- tüm `$ref`'lerin çözülmesi;
- yoldaki `{ad}` ile path parametrelerinin eşleşmesi ve `required: true` olması;
- yanıt kodlarının biçimi ve `operationId` tekliği;
- `required` listesindeki alanların tanımlı olması (`allOf` komşuları dahil);
- `array` şemalarında `items` bulunması.

Betik v1'de bölüm 1'deki altı bozuk satırın hepsini buluyor (14 bulgu), v2'de **sorun yok**. v2: OpenAPI 3.0.3, 48
yol, 66 işlem, 63 şema. Bu, resmî bir doğrulayıcının (Redocly, `swagger-cli`) yerine geçmez; tür ve biçim
kurallarının hepsini kapsamaz.

### 11.2 Değişiklik özeti (v1 → v2)

Kalkan uç nokta, şema ya da alan yok; adı ya da türü değişen alan yok. Kalkan yalnızca bölüm 1'deki bozuk anahtarlar.

- **Yeni uç nokta:** `GET /plans/{id}/charge-stops/{waypoint_index}/alternatives`.
- **Değişen yanıt:** `GET` ve `PUT /me/route-preferences` artık `StoredRoutePreferences` döndürüyor
  (`RoutePreferences` + `updated_at`). `PUT` açıklamasına "bilinmeyen ağ veya istasyon `422`" eklendi.
- **Yeni şemalar:** `Amenity`, `RatingBrief`, `PlanComparison`, `PlanConstraints`, `StationReplacement`,
  `ChargeStopAlternative`, `StoredRoutePreferences`.
- **Yeni parametre:** `Amenities` (`GET /stations/nearby` ve durak alternatifleri).
- **Yeni alanlar:**
  - `StationSummary`: `available_evse_count`, `amenities`, `rating` (zorunlu; `StationDetail` ve haritadaki
    istasyonlar da taşıyor).
  - `ChargeStop`: `station`, `stop_duration_s`.
  - `Plan`: `alternatives`.
  - `PlanResult`: `label`, `comparison`.
  - `PlanSummary`: `wait_duration_s`; toplam süre formülüne eklendi.
  - `RoutePoint`: `eta`, `etd`.
  - `PlanCreate`: `departure_time`, `constraints`.
  - `PlanRequest`: `departure_time`, `constraints`.
  - `RoutePreferences`: `avoided_station_ids`.
- **Açıklamalar:**
  - `PlanWarning.code`'a `constraints_unsatisfiable` ve `constraint_station_unavailable` eklendi.
  - Bozuk açıklamalar düzeldi.
- **Değişmeyenler:**
  - `info.version` hâlâ `1.0.0`.
  - `X-Request-ID` başlığı tanımsız.
  - `features` ve `limits` anahtar listesi yok.

### 11.3 Kırıcı değişiklik

**Yok.** iOS'un çözdüğü yanıtlara eklenen zorunlu alanlar (`StationSummary`, `StoredRoutePreferences`) DTO'larda
bilinmeyen anahtar olarak atlanıyor. Gerçek ortam turunda (11.7) bağlı ekranlar sorunsuz çalıştı.

### 11.4 Yeni bulgular

1. **`422` alan adları tutarsız** (`PUT /me/route-preferences`):
   - bilinmeyen istasyon `fields.avoided_station_ids` (`c1b218d7-4540-4c84-89b2-ae07d079b9a1`);
   - bilinmeyen ağ `fields.preferences` (`6e2f16f4-4b72-4edb-b71c-0e9db4d8bb12`);
   - 51 istasyon `fields.preferences.avoided_station_ids` (`4303e2c9-1568-4b63-81e0-ef3dc6566c77`).

   Öneri: alan yolu her zaman gövdedeki ad olsun (`avoided_network_ids`, `avoided_station_ids`).
2. **`PUT` nesnenin tamamıdır:** `avoided_station_ids` göndermeyen istek kayıtlı istasyonları siliyor
   (`ab330441-51a8-49b3-837c-3a7078b251f0`). Sözleşmeyle uyumlu. Ancak iOS şu an alanı göndermiyor; başka bir
   istemcinin (Android) kaydettiği istasyonları siler. İstasyonlar API-6'da backend'e taşınınca kendiliğinden kalkar.
3. **Sürüm numarası:** sözleşme değiştiği hâlde `info.version` `1.0.0`. Değişikliklerin izlenebilmesi için artırılmalı
   (ör. `1.1.0`).
4. **Dosya adı:** sözleşme ayrı bir dosyayla (`onsarj-api-v2.json`) geldi. **Çözüldü (2026-12-14):** tek esas belge
   `onsarj-api.json` (K-10 ek notu ve DTO başlıklarıyla uyumlu); v2 içeriği oraya yazıldı, ayrı dosya kaldırıldı.
   Backend'den istek: sonraki sürümler aynı dosya adıyla ve artırılmış `info.version` ile gelsin.
5. **Bilgi:** `StationDetail`, `StationSummary`'deki `rating`'i (`RatingBrief`) `allOf` ile `RatingSummary`'ye
   genişletiyor. Geçerli, çünkü `RatingSummary` `RatingBrief`'in alanlarını içeriyor. Kod üreticileri bu tür alan
   ezmesinde uyarı verebilir.

### 11.5 Hemen bağlanabilecek alanlar (bu görevde bağlanmadı)

| Alan | Ekran | Gereken |
|---|---|---|
| `StationSummary.amenities` | Yakındaki istasyonlar kartındaki olanak simgeleri | Yalnızca DTO ve eşleme; `StationListItem.amenities` hazır |
| `StationDetail.amenities` | Detaydaki "Olanaklar" bölümü | Yalnızca DTO ve eşleme; `StationDetail.amenities` hazır |
| `StoredRoutePreferences.updated_at` | Rota tercihlerinin tek seferlik geçişi | **Bağlandı (API-6e, 2026-12-20)** |
| `StationSummary.available_evse_count` | Liste kartında "2/4", pinde "kısmen dolu" | Domain'de sayı alanı yok (`Station`, `StationListItem`); Domain değişikliği |
| `amenities` süzgeci (`/stations/nearby`) | Yakındaki istasyonlar ek filtreleri | `StationQuery`'de alan yok; Domain değişikliği |
| `RoutePreferences.avoided_station_ids` | Şarj ağları sayfasındaki kalıcı kaçınılan istasyonlar | **Bağlandı (API-6e, 2026-12-20)**: her `PUT`'ta gönderiliyor, cihazdaki liste bir kez taşındı |
| Plan alanları (`eta`/`etd`, `alternatives`, `label`, `comparison`, `ChargeStop.station`, `constraints`, durak alternatifleri) | Plan sonucu, durak listesi, Durağı düzenle | API-6 |

Test ortamında `amenities` hep boş, `available_evse_count` ve `rating` hep `null`. Bağlansa da ekranda şimdilik bir şey
değişmez.

### 11.6 Madde madde durum

"Bilgi" satırları backend'den bir şey beklemiyor. Plan ekleri ayrıntısıyla `plan-gereksinimleri.md`'de.

| Madde | Belgede | Test ortamında | Durum |
|---|---|---|---|
| 1 · Bozuk `description` satırları (6) | Düzeldi | — | Çözüldü |
| 2.1 E-posta | Yok | Yok (`/me` anahtarları değişmedi, `96c7ae5d-a12e-49f8-a04a-61bd89cc9c8b`) | Açık |
| 2.1 Kısa destek kimliği | Yok | Yok | Açık |
| 2.1 Ad uzunluğu | Var (1–80) | API-2'de doğrulandı | Çözüldü (API-2) |
| 2.2 / 9.2 Müsait ünite sayısı | Var (`available_evse_count`) | Alan var, değer hep `null` (`cae58bcb-918a-4811-8dbd-b4bf5fc10809`) | Çözüldü |
| 2.2 Çalışma saatleri | Yok | Yok | Açık |
| 2.2 Olanaklar | Var (`amenities`, `Amenity`, süzgeç) | Alan var, değer boş; süzgeç çalışıyor (`ea0f04ad-3dc8-4d2f-9335-42e7ff1d9045`, `25472726-1763-4543-8dd2-8e9c8c2bbe4c`) | Çözüldü |
| 2.2 Tarifeler, fiyat, ödeme | Yok | Yok (`app-config.features.pricing: false`) | Açık |
| 2.2 Son başarılı şarj | Yok | Yok | Açık |
| 2.2 İstasyon fotoğrafı | Yok | Yok | Açık |
| 2.2 / 9.7 İstasyon adıyla arama | Yok | Yok | Açık |
| 2.3 / 8.8 Marka logosu | Yok | Yok (`e55d1c8c-0c13-48da-932e-cc7298522c88`) | Açık |
| 2.4 Alternatifler ve karşılaştırma | Var | Doğrulandı (`14d1214e-f5dd-4bd2-ab75-429142f4d71c`) | Çözüldü |
| 2.4 Durak saatleri, `departure_time` | Var (`eta`, `etd`, `departure_time`) | Doğrulandı (`14d1214e-…`) | Çözüldü |
| 2.4 Durağı düzenle kısıtları | Var (`PlanConstraints`) | Altı kısıt doğrulandı (`plan-gereksinimleri.md` 4) | Çözüldü |
| 2.4 / 10.2 Kalıcı kaçınılan istasyonlar | Var (`avoided_station_ids`) | Kaydediliyor, planda kullanılmıyor (`cc42e670-47f9-4798-8674-d1a957fbeeb0`, `c7ded83d-9312-4296-ab73-041dd5cf4f86`) | Çözüldü |
| 2.4 Durak alternatifleri | Var | Doğrulandı (`5f999b2a-1982-4190-bd0b-0e32e19ece05`) | Çözüldü |
| 2.4 Durakta müsaitlik, olanak, puan | Var (`ChargeStop.station`) | Dolu; değerler boş/`null` | Çözüldü |
| 2.4 Plan için profil seçimi | — | — | Bilgi |
| 2.5 Kategoriler | — | — | Bilgi |
| 2.5 / 10.5 `suggest` sonuç sayısı | Yok (`limit` yok) | 8 sonuç; `limit=3` yok sayılıyor (`ed16ffa7-5421-40e6-9be5-ccf4a710a1b0`) | Açık |
| 3.1 Yer sağlayıcısı ve saklama | Kısmen: `Place.id` "saklanmaz"; sağlayıcı ve kayıtlı yer/plan saklaması yanıtsız | — | Açık |
| 3.2 Navigation SDK | Değişmedi | — | Açık |
| 3.3 Ağsız istasyon | — | API-4'te doğrulandı | Çözüldü (proje sahibi kararı) |
| 3.4 Özet `status` hesabı | Yok (yalnızca `available_evse_count` tanımlandı) | Hepsi `unknown` | Kısmen |
| 3.5 SSE'de `X-Request-ID` | Belgede başlık yok | Var (`28cebb90-38b6-4254-a3f8-b848f13281c2`) | Çözüldü |
| 3.6 `suggest` hız sınırı | Yok | Sınanmadı | Açık |
| 3.7 Refresh süresinde saat farkı | Yok | Sınanmadı | Açık |
| 3.8 `POST /auth/guest` 429 | Yok | Sınanmadı | Açık |
| 3.9 Yanıtta olmayan özellik anahtarı | Yok | — | Açık (iOS: kapalı sayılır) |
| 6.1.1 `X-Request-ID` başlık tanımı | Yok | Her yanıtta var | Açık |
| 6.1.2 / 8.8 `features` ve `limits` anahtarları | Yok | Aynı 8 ve 4 anahtar (`06159af4-d7b8-431e-b02e-45c64d041e91`) | Açık |
| 7.1.1 Var olan numarada misafir kayıtları | Yok | Sınanmadı (SMS) | Açık |
| 7.1.2 OTP `429` `Retry-After` | Değişmedi | Sınanmadı (SMS) | Açık |
| 7.1.3 Telefon doğrulama kuralı | Yok | — | Açık |
| 7.1.4 Adı boş kayıtlı hesap | Yok | — | Açık |
| 7.1.5 Süresi dolan kod | Değişmedi | — | Açık |
| 8.1 Nominal batarya kapasitesi | Yok | — | Açık |
| 8.2 Boya rengi listesi | — | — | Bilgi |
| 8.3 Araç görselleri | Alan var | Değer yok (BYD Atto 3, `83480073-a5bd-4fa0-b46e-8fbb1a903f3e`) | Açık |
| 8.4 Konnektör düzenleme | Yok | — | Açık |
| 8.5 `consumption_multiplier` | Açıklama yok | — | Açık |
| 8.6 Standart profil kimliği | Belgede yok | — | Açık |
| 8.8 `nickname` sınırı | — | — | Bilgi |
| 9.3 Canlı durum | — | Hepsi `unknown`, `live_availability: false` | Bilgi |
| 9.4 Küme `expansion_zoom` / `bbox` | Var (1.2.0) | Var (`f05c3af9-52b2-4fd8-b998-821f43031e85`) | Çözüldü (iOS `expansion_zoom` kullanıyor) |
| 10.1 `Place.id` belge hatası | Düzeldi | — | Çözüldü |
| 10.3 "Kayıt yok" ile "varsayılan" | Var (`updated_at`) | Kayıt yokken `null`, varsayılan kaydedilince dolu (`19a7a9ea-44a8-40f2-91ff-82a6a77e0734`, `fb53d346-c382-46c1-a91e-f5fbd995d7ef`) | Çözüldü |
| 10.4 Misafir kaydı | — | Yine doğrulandı | Bilgi |
| 10.5 UUID olmayan ağ kimliği | `422` | UUID biçimli bilinmeyen ağ `422` (`6e2f16f4-…`), UUID olmayan değer hâlâ `400 invalid_json` (`aabb7a0e-0bd2-476b-bfc8-dd29fd65789b`) | Kısmen |
| 10.5 Bilinmeyen yer kimliği | `404` | Hâlâ `500 internal_error` (`464081b9-c982-42d4-bf5a-63386bc4e54b`) | Açık |
| 10.5 Öneride adın tekrarı | — | 5 öneriden 4'ünde (`798144f3-0f8e-4dca-89dd-7f4b3890b0d9`) | Açık |
| Plan ekleri 1–6 (`plan-gereksinimleri.md`) | Var | Doğrulandı | Çözüldü |

### 11.7 Gerçek ortam turu (2026-12-14)

**Yöntem:** geçici UI testi (`RealEnvTourProbe`, iş bitince silindi), `verify.sh ui`, iOS 27 simülatörü (iPhone 17),
Debug derlemesi, gerçek backend (`testapi.onsarj.co`), misafir oturumu, konum Antalya. Ekran görüntüleri
`ui-last.xcresult`'tan çıkarılıp tek tek incelendi; istekler uygulamanın kendi günlüğünden (yöntem, yol şablonu,
durum, süre, `X-Request-ID`) alındı.

**Sonuç:** tur geçti (`build 0:13 · ui 1:35 · toplam 1:49`). Altı ekranın hepsi gerçek veriyle doğru çizildi; 12
isteğin hepsi `200`. v2'deki yeni zorunlu alanlar hiçbir ekranı bozmadı (11.3).

| Ekran | Görülen | İstek → durum · `X-Request-ID` |
|---|---|---|
| Açılış | Saklı misafir oturumu; araç kartı (`%42`, `≈196 km`); haritada istasyon pinleri | `GET /me/vehicles` → 200 · `61e7a40c-5f09-4b17-818a-4cfc09bf822e`; `GET /app-config` → 200 · `b2c9ec5e-5ca2-43be-a0bc-367239ed571c`; `GET /me/route-preferences` → 200 · `5bbe8b55-520f-4cff-8143-72ed2415fee7`; `GET /stations/map` → 200 · `1a005a93-5c86-434d-8c67-7e3d4f186896` |
| Yakındaki istasyonlar | Süzgeç çipleri; kartlarda ad, güç, ünite sayısı, uzaklık | `GET /me/vehicles` → 200 · `b8b21ac1-7c0c-47bc-b592-13ad21834f66`; `GET /charging-networks` → 200 · `e76f124b-664c-49b1-b2d0-e5c40833d065`; `GET /stations/nearby` → 200 · `09e739bf-d04b-4797-bba9-f94c2c725ef5` |
| İstasyon detayı | Ad, açıklama, güç, ünite, "Tüm EV'lere açık", adres; haritada seçili pin | `GET /stations/{id}` → 200 · `8551b7f3-8512-4120-88c8-0226f5f36759` |
| Arama ("İzmir") | 8 yer önerisi, ilki "İzmir, Türkiye" | `GET /places/suggest` → 200 · `0fc21498-9e0b-40b9-9303-27c20fd9f445` |
| Plan seçenekleri | Şarj duraklamaları, kaçınma çipleri, "Tercih edilen ağ yok." | `GET /me/route-preferences` → 200 · `65b15972-f103-4ff7-a6d4-51bf41ea0e8e` |
| Şarj ağları | Tercih edilen ve kaçınılan ağ listeleri boş | Yeni istek yok (ağ listesi yakındakilerde alınmıştı) |

**Notlar:**
- İlk koşu aramayı kapatma adımında durdu. Sebep testin kendisiydi: arama alanında metin varken "Kapat" yerine
  "Ara" görünüyor (bilinen davranış, `SearchPresentationTests`). Test önce metni temizleyecek şekilde düzeltildi;
  uygulamada değişiklik yok.
- Test ortamında `amenities` boş, `available_evse_count` ve `rating` `null` (11.5); ekranlarda bu alanlara bağlı bir
  şey yok.
- Bilinen yük: arama önerisinde ad tekrarı sürüyor ("Izmirli Ali Efendi Sokak, Selçuk, Izmirli Ali Efendi Sokak…";
  11.6, 10.5).

## 12. API-6 bulguları (2026-12-20): şarj duraklı plan

API-6 boyunca plan uçları (sözleşme 1.4.0) iOS'a bağlandı: `POST /plans`, `GET /plans/{id}/events` (SSE),
`GET /plans/{id}`, `POST /plans/{id}/cancel`, durak alternatifleri ve `GET`/`PUT /me/route-preferences`'taki
`avoided_station_ids`. Adımlar `PROGRESS.md`'de: Adım 71 (SSE okuyucu), 72 (DTO ve eşleme), 73 (Domain: hata ve
aşama), 74–75 (`RemoteRoutePlanner`, fixture taşıma katmanında), 92 (kaçınılan istasyonlar hesapta), 93 (ekranda hata
ayrımı, aşamalar, uyarılar).

### 12.1 İstemcinin davranışı

| Durum | Backend'den gelen | iOS'ta |
|---|---|---|
| Hesap sürüyor | SSE `stage`: `routing`, `optimizing`, `verifying` | "Rota hesaplanıyor → Duraklar seçiliyor → Doğrulanıyor" adımları |
| Karayolu yok | `no_feasible_plan_found` + `no_road_route` | "Bu rota için plan bulunamadı" + "Hedefleri düzenle" |
| Menzil yetmiyor | `no_feasible_plan_found` + `no_reachable_charger` | "Bu hedefe mevcut şarj durumuyla ulaşılamıyor" + plan seçenekleri |
| İstek sınırı | `429 rate_limited` (+ `Retry-After`) | "Çok fazla istek gönderildi…" + "Tekrar dene" |
| Planlayıcı dolu | `429 too_many_active_plans` | Bir kez `Retry-After` kadar (en çok sınır kadar) bekleyip yeniden dener |
| Bağlantı yok | — | Bir kez yeniden dener; olmazsa "İnternet bağlantısı yok…" + "Tekrar dene" |
| Plan sunucuda yok | `404` (süresi dolmuş plan) | Kullanıcıya göstermeden bir kez yeniden ister |
| Başarılı plandaki uyarılar | `PlanResult.warnings` | `start_below_reserve`, `vehicle_data_incomplete`, `slow_chargers_used` turuncu bildirimle bir kez; varsayım uyarıları gösterilmez |

### 12.2 Sınanamayanlar

- **Gerçek ortamda uçtan uca plan:** K-30 gereği plan yalnızca kayıtlı kullanıcıya açık, kayıt ise SMS ister ve test
  ortamında SMS çalışmıyor (B-07). Bu yüzden gerçek ortam turu yapılmadı; plan akışı fixture backend'iyle
  (`-onsarjBackend fixture`, `FixtureRoutePlanServer`) ve birim testleriyle sınandı. B-07 düzelince tur yapılmalı.
- **Kısıt uyarıları** (`constraints_unsatisfiable`, `constraint_station_unavailable`) yalnızca plan çıkmayan işte
  geliyor (B-02 turu); başarılı planda iOS bunları bildirmez. Backend başarılı planda da gönderirse ayrıca ele alınır.

### 12.3 Fixture senaryoları

UI testleri `-onsarjRouteScenario` ile: `default`, `slow` (aşamalar 1,5 sn arayla), `evening`, `unreachable`, `noRoute`,
`offline`, `rateLimited`, `failed`, `warnings` (önerilen planda `slow_chargers_used` ve `weather_not_modeled`).
