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
| Müsaitlik: müsait / **kısmen dolu** / dolu / bilinmiyor + `2/4` | Özette tek `status` + `evse_count` | Pinin rengi ve `2/4` için özette **`available_evse_count` (nullable)** gerekli. Çok üniteli istasyonda özet `status`'un nasıl hesaplandığı da belgelenmeli. |
| Çalışma saatleri (24 saat / saatli, "Kapanış 22:00") | Yok | Detayda bölüm var. |
| Olanaklar (yemek, kafe, WC…) | Yok | Detayda, listede ve durak düzenlemede **süzgeç** olarak kullanılıyor. |
| Tarifeler, fiyat, ödeme yöntemleri | Yok | Detayda "Üyelikler ve fiyatlandırma" bölümü. |
| Son başarılı şarj | Yok | Detayda. |
| İstasyon fotoğrafı | Yok | Yakındaki istasyonlar listesinde. |
| İstasyon adıyla arama | Uç nokta yok | Arama sayfasında istasyonlar yerlerle birlikte listeleniyor. Örn. `GET /stations/search?q=`. |

**Not:** Canlı veri yokken tüm istasyonların `unknown` (gri) görüneceğini biliyoruz. Bu beklenen bir durum, sorun değil.

### 2.3 Araç kataloğu
| Bizde | API | Not |
|---|---|---|
| Marka logosu | `VehicleBrand`'da yok | Marka listesinde logo var (yoksa genel simge). `logo_url` önerilir. |

### 2.4 Planlama: en büyük farklar
| Bizde | API | Not |
|---|---|---|
| **En çok 3 alternatif** (Önerilen / En hızlı / En az durak) ve karşılaştırma ("−14 dk · Enerji tasarrufu") | Tek sonuç | Plan sonucu ekranı alternatiflerle tasarlandı. |
| Durak başına **varış/çıkış saati** ve "Gün 2" ayracı | Yalnızca süreler; `departure_time` yok | İstemci saati süreleri toplayarak üretebilir, ama Android ile aynı sonucu vermesi için durak başına `eta` ve istekte `departure_time` önerilir. |
| **Durağı düzenle** kısıtları: istasyon değiştir, bu yolculukta kaçın, sabitle, en az mola süresi, durak çıkış yüzdesi, yalnızca yol yönü | Yok | Ekran tamamlandı. |
| **Kalıcı kaçınılan istasyonlar** | `RoutePreferences`'ta yalnızca ağlar var | `avoided_station_ids` önerilir. |
| **Durak alternatifleri** (toplam süre etkisi, sapma, yol yönü / U dönüşü) | Uç nokta yok | Örn. `GET /plans/{id}/charge-stops/{index}/alternatives`. Yol yönü ve süre etkisi istemcide doğru hesaplanamaz. |
| Şarj durağında müsaitlik, olanak, puan | `ChargeStop`'ta yok | Durak kartında gösteriliyor. Ya `ChargeStop`'a eklensin ya da her durak için ayrı detay isteği atılacak (tercih edilmez). |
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
4. **Özet `status`:** Bir istasyonun ünitelerinden biri dolu, biri boşsa özet `status` ne döner?
5. **Plan SSE:** `/plans/{id}/events` bir `GET`, ama `Authorization` başlığı gerekiyor. Sorun yok. Yalnızca akışın da `X-Request-ID` taşıdığı teyit edilsin.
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
