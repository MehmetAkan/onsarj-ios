# Backend sözleşme notları

iOS istemcisinin backend'den beklediği uç noktalar, JSON biçimleri ve doğrulama kuralları.
Buradaki JSON örnekleri istemcideki fixture'larla **birebir aynı alan adlarını** taşır; backend
bu biçimi verdiğinde istemcide yalnızca depo uygulaması değişir (CLAUDE.md K-23, K-26).

**Esas belge OpenAPI sözleşmesidir:** [onsarj-api.json](onsarj-api.json) (K-10, OpenAPI 3.0.3; `info.version` 1.7.0, sürüm geçmişi belgenin başında). Bu klasördeki
diğer belgeler sözleşmeden önce yazılmış **önerilerdir**; alan adları (`camelCase`) ve hata gövdesi (`field`)
sözleşmeyle çelişir ve sözleşme geçerlidir (`snake_case`, `fields`, `request_id`). Her alan bağlandığında ilgili belge
sözleşmeye göre güncellenir. Sözleşmedeki eksik ve tutarsızlıklar [api-inceleme.md](api-inceleme.md)'de.

| Belge | Kapsam | İstemcideki durum |
|---|---|---|
| [onsarj-api.json](onsarj-api.json) | OpenAPI sözleşmesi (esas belge) | Bağlı: oturum ve `GET /app-config` (API-1), giriş ve hesap (API-2), katalog, garaj ve profiller (API-3), istasyonlar ve şarj ağları (API-4), rota tercihleri ve yer araması (API-5), şarj duraklı plan (API-6); diğerleri fixture |
| [api-1.5.0-uyum.md](api-1.5.0-uyum.md) | Sözleşme 1.5.0'ın 1.4.0'a göre farkı, iOS'u etkileyenler, sekiz adımlık uyum sırası | Adım 1 (Adım 119), 2 (Adım 120) ve 3 (Adım 121) bitti |
| [api-1.7.0-uyum.md](api-1.7.0-uyum.md) | Sözleşme 1.6.0 + 1.7.0'ın 1.5.0'a göre farkı, bugünkü uygulamayı etkileyenler, önerilen sıra, talep listesinin durumu | İnceleme (Adım 158); kod yazılmadı |
| [notifications.md](notifications.md) | APNs yükü (`type`, `target`, `notification_id`) ve `yanki.wav` | Belge; `PushNotifications` modülü henüz boş |
| [api-inceleme.md](api-inceleme.md) | Sözleşmenin iOS incelemesi: belge hataları, eksikler, sorular | — |
| [backend-talepleri-2026-12-22.md](backend-talepleri-2026-12-22.md) | Backend ekibine giden güncel tek liste (2026-12-22): açık maddeler, sorular, ileride gerekecekler (B-40'a kadar) | — |
| [backend-eksikler.md](backend-eksikler.md) | Backend'de açık eksikler: sürekli liste, yeni bulunan eksik buraya eklenir (B-20'den devam) | — |
| [backend-eksikler-2026-12.md](backend-eksikler-2026-12.md) | 2026-12-14 turu (B-01–B-19); kapananlar ve kalanlar `backend-eksikler.md`'de | — |
| [account.md](account.md) | Telefonla giriş (`otp/start`, `otp/verify`), hesap (`GET`/`PATCH`/`DELETE /me`), çıkış (`/auth/logout`) | Bağlı (Adım 61); Debug'da `-onsarjBackend fixture` ile `FixtureAuthBackend` |
| [vehicles.md](vehicles.md) | Garaj (`/me/vehicles`): liste, ekleme, güncelleme, silme, varsayılan araç; sürüş profilleri | Bağlı (Adım 62); Debug'da `-onsarjBackend fixture` ile `FixtureVehicleBackend` |
| [vehicle-catalog.md](vehicle-catalog.md) | Araç kataloğu: marka → model → varyant, kaynak atfı | Bağlı (Adım 62); Debug'da `-onsarjBackend fixture` ile `FixtureVehicleBackend` |
| [route-preferences.md](route-preferences.md) | Rota planlama tercihleri (`/me/route-preferences`), cihazdaki eski kaydın geçişi | Bağlı (Adım 65); kalıcı kaçınılan istasyonlar hesapta (Adım 92); Debug'da `-onsarjBackend fixture` ile `FixtureRoutePreferencesBackend` |
| [places.md](places.md) | Yer araması (`/places/suggest`, `/places/retrieve/{id}`), oturum belirteci; dokunulan yerin ayrıntısı (`/places/details`) | Bağlı (Adım 65, ayrıntı Adım 120); Debug'da `-onsarjBackend fixture` ile `FixturePlaceBackend` |
| [saved-places.md](saved-places.md) | Kayıtlı yerler (`/me/saved-places`): ev, iş ve diğer yerler | Bağlı (API-7c); Debug'da `-onsarjBackend fixture` ile `FixtureSavedPlaceBackend` |
| [charging-networks.md](charging-networks.md) | Şarj ağı kataloğu (`/charging-networks`): arama ve kimlikle getirme | Bağlı (Adım 63); Debug'da `-onsarjBackend fixture` ile `FixtureStationBackend` |
| [stations.md](stations.md) | Şarj istasyonları: harita (`/stations/map`, backend kümeleri), yakındakiler (`/stations/nearby`, süzgeç ve sıralama), detay (`/stations/{id}`, üniteler), favoriler (`/me/favorites`) ve oylar (`/stations/{id}/rating`) | Bağlı (Adım 63); Debug'da `-onsarjBackend fixture` ile `FixtureStationBackend` |
| [routes.md](routes.md) | Ön rota (Hedefler'deki tahmini rota, K-28: Mapbox Directions) ve şarj duraklı plan: `POST /plans`, `GET /plans/{id}`, durak alternatifleri (sözleşme 1.4.0); kayıtlı planlar (`/me/saved-plans`); son planlar (`/me/recent-plans`) | Ön rota Mapbox Directions (K-28); plan `RemoteRoutePlanner` ile backend'den (API-6 bulguları: [api-inceleme.md](api-inceleme.md) bölüm 12), Debug fixture kipinde `FixtureRoutePlanServer`'dan; kayıtlı planlar `RemoteSavedPlans`, fixture `FixtureSavedPlanBackend`; son planlar `RemoteRecentPlans`, fixture `FixtureRecentPlanBackend` |
| [journeys.md](journeys.md) | Yolculuklar (`/journeys`): oluşturma, durum eylemleri, konum bildirimi, uygulanan plan, canlı akış ve tahmin (`/events`), yolda yeniden plan; cihazdaki kayıt | Navigasyona bağlı; canlı akış ve tahmin Adım 123; Debug'da `FixtureJourneyBackend` |

## K-26 özeti

Uygulamada yerel olarak saklanmayan her veri (araçlar, sürüş profilleri, kataloglar, istasyonlar,
şarj ağları, rotalar) Domain'deki bir depo protokolü, DTO ve DTO → Domain eşlemesi üzerinden gelir. Backend
hazır olana kadar bu protokolleri JSON fixture'larla çalışan `#if DEBUG` uygulamalar karşılar.
Yazma işlemleri de backend isteği biçimindeki DTO'larla yapılır; fixture bunları bellekte bir backend
gibi doğrular, uygular ve yanıt DTO'su döner. Yeni veya değişen her DTO ve fixture, aynı görevde bu
klasördeki ilgili belgeyi günceller.

## Genel kurallar

- **Alan adları `camelCase`'dir** (`batteryHealthPercent`, `activeProfileId`). Kısaltmalarda yalnızca
  ilk harf büyüktür: `imageUrl`, `activeProfileId` (`imageURL` değil).
- **Kimlikler opak dizgelerdir.** İstemci biçimlerine anlam yüklemez (`veh_…`, `prof_…` yalnızca örnektir).
- **Sabit değer kümeleri küçük harfli dizgelerdir** (`"type2"`, `"hatchback"`, `"tolls"`). Bir kez
  yayınlanan değer değiştirilmez; yeni değer eklenebilir. İstemci tanımadığı değeri atlar veya
  belgelenen varsayılana çevirir, hata vermez.
- **Tarih ve saat:** ISO 8601, UTC, saniye hassasiyeti: `"2026-11-15T10:30:00Z"`.
- **Sayılar:** ondalık değerler JSON sayısıdır (`17.8`), dizge değildir. Birim alan adındadır
  (`consumptionKwhPer100Km`, `maxSpeedKmh`, `batteryCapacityKwh`).
- **Telefon numarası:** her zaman E.164 biçiminde: `"+905537359394"` (artı, ülke kodu, boşluksuz).
  İstemci numarayı bu biçimde gönderir ve bu biçimde bekler.
- **İsteğe bağlı alanlar:** yanıtta bilinmeyen değer `null` olabilir. Kısmi güncelleme (`PATCH`)
  gövdesinde yalnızca değişecek alanlar bulunur; gövdede olmayan alan değişmez.
- **Yazma yanıtları** değişmiş kaynağın tamamını döner (ör. araç güncellemesi aracın tamamını);
  istemci ekranı bununla günceller.

## Hata yanıtı

Hatalar HTTP durum kodu ve aşağıdaki gövdeyle döner. `code` makine içindir ve sabittir; `message`
yalnızca günlük içindir, kullanıcıya gösterilmez (metin istemcinin String Catalog'undan gelir).
`field`, hatanın ilgili olduğu istek alanıdır; yoksa `null`.

```json
{
  "error": {
    "code": "invalid_value",
    "field": "consumptionKwhPer100Km",
    "message": "consumptionKwhPer100Km must be between 5.0 and 50.0"
  }
}
```

| HTTP | Kullanım |
|---|---|
| 400 | Gövde çözülemedi |
| 401 | Oturum yok veya süresi doldu (istemci yeniler, tek noktadan) |
| 404 | Kaynak yok (`vehicle_not_found`, `variant_not_found`, `profile_not_found`) |
| 409 | Durumla çakışma (`duplicate_profile_name`, `cannot_delete_standard_profile`) |
| 422 | Geçersiz değer (`invalid_value`) |

Kaynağa özel kodlar ilgili belgededir.

## Kaldırılan alanlar

Backend'in artık beklememesi veya göndermemesi gereken alanlar:

| Kaynak | Alan | Neden | Yerine |
|---|---|---|---|
| Araç | `consumptionWhPerKm` | Sözleşmede `consumption_wh_per_km` olarak var; iOS kullanmıyor, tüketim sürüş profilinden | `driving_profiles[].consumption_kwh_per_100km` |
| Araç | `rangeKm` | Sözleşmede `range_km` olarak var; iOS kullanmıyor, kart menzili batarya yüzdesiyle istemcide hesaplanıyor | `vehicles.md` → Yanıt eşlemesi |
| Rota tercihleri | `preferredNetworks[].isStrong` ("güçlü tercih") | Özellik kaldırıldı | `preferredNetworks` düz kimlik listesi |
