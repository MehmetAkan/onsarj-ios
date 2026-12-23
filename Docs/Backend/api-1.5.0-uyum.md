# API 1.5.0 uyumu (2026-12-23)

Backend'in 1.5.0 sürümü, mobil talep listesinin ([backend-talepleri-2026-12-22.md](backend-talepleri-2026-12-22.md),
B-20–B-40) yanıtıdır. Bu belge sözleşmenin 1.4.0'a göre farkını, iOS'u etkileyen noktaları ve işlerin sırasını tutar.

## Doğrulama

- `onsarj-api.json` → `info.version` **1.5.0**; sürüm notu backend'in mobil özetiyle (MOBIL_OZET 1.5.0) uyuşuyor.
- Fark, depodaki son commit'teki 1.4.0 belgesiyle şema şema karşılaştırılarak çıkarıldı. Kaldırılan uç ya da şema yok.

| Tür | 1.5.0'da |
|---|---|
| Yeni uçlar | `GET /places/details`, `GET /journeys/{id}/events`, `GET /me/recent-plans`, `DELETE /me/recent-plans/{id}`, `POST /me/recent-plans/{id}/plans`, `PUT` / `DELETE /me/avatar`, `GET /avatars/{id}` |
| Yeni şemalar | `PlaceDetails`, `PlacePhoto`, `PlaceRating`, `PlaceReview`, `JourneyDetail`, `JourneyForecast`, `ForecastPoint`, `RecentPlan`, `LegalDocument` |
| Değişen şemalar | `Journey` + `end_reason`; `User` + `given_name`, `family_name`, `avatar_url`; `PlanCreate` + isteğe bağlı `driving_profile_id`; `PlanRequest` ve `SavedPlan` + `driving_profile_id`; `RouteAvoidance` + `unpaved`; `AppConfig` + `legal_documents` |
| Değişen uçlar | `GET /journeys/{id}` → `JourneyDetail`; `POST /journeys` + `replaces_journey_id` (ve `422`); `/replans`'ta `soc_fraction` isteğe bağlı, `destination` yeni; `PATCH /me` ad alanları; `GET /app-config` `Accept-Language`'e göre değişir; bildirim yükü (`PUT /me/push-device` açıklaması) |

## Mevcut kodu etkileyenler

Hiçbir değişiklik bugünkü istemciyi bozmuyor: yeni alanlar yanıtlarda yok sayılıyor, gönderilen gövdeler hâlâ
geçerli. Dikkat edilecekler:

1. **Yolculuk durumu:** `abandoned` ve `replaced` yeni bir `state` değil; `state` `cancelled` olur, nedeni `end_reason`'da.
   Açılıştaki "yarım kalan navigasyonu sürdür" sorusu sunucunun bitmiş dediği yolculuğu zaten sormuyordu. Adım 1'de
   alan DTO'ya eklendi ve davranış testle korundu.
2. **Bildirim yükü:** `PushNotifications` modülü boş; kırılan kod yok. Yeni biçim [notifications.md](notifications.md)'de.
   CLAUDE.md K-09 eski anahtar adlarını (`tip`, `hedef`) yazıyor; karar defterini proje sahibi güncellemeli.
3. **`unpaved` kaçınması (çözüldü, Adım 129):** istemci tanımadığı kaçınma değerini atıyor ve `PUT /me/route-preferences`'te yalnızca
   bildiklerini gönderiyor. Başka bir cihaz (Android) `unpaved` seçerse iOS'ta tercih kaydedildiğinde bu değer silinir.
   Adım 7'de kapanır.
4. **`soc_fraction`:** adım 3–4'te kapandı. İstemci yalnızca sürücünün verdiği değeri gönderiyor; sunucu
   hesaplayamazsa (`422`) sürücüye soruluyor ya da (sapma, rezerv) bir kez istemci tahminiyle yineleniyor.
5. **Ad ve soyad:** istemci `PATCH /me`'de yalnızca `full_name` gönderiyor (eski istemci yolu, hâlâ geçerli).
6. **Yasal metinler:** `legal_documents` bugün `[]`; B-24 (P0) metinler yayımlanana kadar açık kalır.

## Sıra ve adım planları

| # | Adım | Kısa plan | Bağımlılık / risk |
|---|---|---|---|
| 1 | Uyum | `JourneyDTO.endReason`; fixture'da `end_reason` ve 12/36 saat kapanışı; açılış davranışının testi; yük biçimi ve `yanki.wav` denetimi; belgeler | Bitti (PROGRESS Adım 119) |
| 2 | Yer detayı (B-32) | `PlaceDetails` DTO → Domain; `PlaceService`'e `details(name:coordinate:mapboxID:)`; `404` "bilgi yok", `503` yeniden denenebilir; atıflar ve fotoğraf atıfları kartta görünür; yanıt cihazda saklanmaz; açılmayan fotoğraf sessizce gizlenir. Sonra commit edilmemiş Google kartı ve `GooglePlacesKit` kaldırılır | **Bitti (Adım 120).** `mapbox_id` gönderilmiyor (harita simgesi vermiyor). `GooglePlacesKit`'i Xcode projesinden Mehmet çıkarır; `reviews` ve `rating.count` gösterilmez |
| 3 | "Buraya" (B-27, B-28) | Hedef değişimi `/replans` + `destination` ile tek yolculukta; uygulama `applied-plan`; `soc_fraction` gönderilmez, `422`'de sürücüye batarya sorulur | **Bitti (Adım 121).** Soru ayrı ekran değil: yer kartında "Şarj bitti"nin ±5 satırı, başlangıç değeri uygulamanın tahmini. Metin ve tasarım proje sahibinin onayına açık |
| 4 | Canlı yolculuk (B-26, B-31) | SSE (`Last-Event-ID`, en çok 5 dk'da yeniden bağlan), olmazsa 15 sn yoklama; `forecast` → alt şeritte varış saati ve sıradaki durağın bataryası; `below_reserve` → yeniden plan önerisi; sunucunun bekleyen planı öneri kartında; eylemlerin cihazda saklanması ve düğmeye basmadan ayrılma; `soc_fraction` yalnızca sürücü verdiyse | **Bitti (Adım 123).** Akış `TripService/RemoteJourneyLiveUpdates`'te (`LiveUpdateService` boş kaldı: eşleme ve istekler `TripService`'te). Domain'e `JourneyForecast`, `JourneyLiveUpdating`, `JourneyReplanning.pendingPlan` eklendi. Açık: "güncel değil" gösterimi, `on_route: false` için ayrı plan |
| 5 | Son planlar (B-22) | `RecentPlan` DTO → Domain; Kaydedilenler → "Son planlar" sekmesi; silme; yeniden hesapta `Idempotency-Key`; misafirde boş | **Bitti (Adım 124).** Sekme değil, Kaydedilenler'in en altında bölüm. Açmak `POST /plans` ile (yeni `Idempotency-Key`); `POST /me/recent-plans/{id}/plans` kullanılmıyor. Liste cihazda tutulmuyor; "güncel değil" işareti yok |
| 6 | Profil (B-23) | `User`'a ad, soyad, fotoğraf; `PATCH /me` iki alanı birlikte; fotoğraf HEIC → JPEG, uzun kenar ~2048 px, ≤ 5 MB; `avatar_url` göreliyse API adresine göre çözülür; `DELETE /me/avatar` | **Kısmen (Adım 129).** Ad ve soyad ayrı okunup yazılıyor (`given_name`, `family_name`). Fotoğraf proje sahibinin kararıyla ertelendi; altyapısı (multipart, `AvatarImage`, sahte backend) Adım 125'te hazır |
| 7 | Plan seçenekleri (B-29, B-37) | `PlanCreate.driving_profile_id`; plan sonucunda profilin gösterimi; `RouteAvoidance.unpaved` ("toprak yoldan en aza indir" metni) | **Bitti (Adım 129).** `driving_profile_id` her plan isteğinde gidiyor (Adım 125); `unpaved` "Toprak yolu en aza indir" çipi olarak eklendi, başka cihazda seçilen değer artık korunuyor. Plan sonucunda profil gösterimi yapılmadı |
| 8 | Yasal metinler (B-24) | `AppConfig.legal_documents` ↔ `GET /me/consents` sürüm karşılaştırması; kayıtta onay kutuları ve "Şartlar güncellendi" | **Bitti (Adım 125).** Akış önceden vardı (onay kutusu yok, not + "Şartlar güncellendi"). Eklenen: sürüm uzunluğu denetimi, notun yalnızca listedeki belgeleri anması. Liste boşken hiçbir şey sorulmaz ve yazılmaz |

**Sıra önerisi:** Koordinatörün sırası korunuyor. Tek not: 8. adım yayını engelleyen tek madde olduğu için mantığı
metinler gelmeden de yazılabilir; boş listede ekran kapalı kalır. Metinler geldiğinde öne alınması önerilir. 7. adımdaki
`unpaved` kaybı (yukarıda 3. madde) küçük bir iş; istenirse 2. adımdan önce yapılabilir.

## Bekleyenler (backend)

B-33 (kayıtlı yer ve planlarda saklama izni), B-18 (logolar, araç görselleri, canlı doluluk), B-34 (istasyon
fotoğrafı), B-36, B-38, B-39, B-40 ve B-41. Gerçek cihaza bildirim ve gerçek SMS backend tarafında henüz denenmedi.
