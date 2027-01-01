# API 1.7.0 uyumu (2026-12-28)

Backend 1.6.0 ve 1.7.0 sürümlerini birlikte gönderdi. Depodaki sözleşme 1.5.0'dı.
- 1.6.0, mobil talepler (2026-12-23) yanıtıdır.
- 1.7.0, birleşik liste ([backend-talepleri-guncel-2026-12-25.md](backend-talepleri-guncel-2026-12-25.md)) yanıtıdır.

Bu belgede şunlar var: 1.5.0'a göre fark, bugünkü uygulamayı etkileyen noktalar, işlerin önerilen sırası ve talep listesinin durumu.

## Doğrulama

- `onsarj-api.json` → `info.version` **1.7.0**. Sürüm notları belgenin başında (1.6.0 ve 1.7.0 maddeleri).
- Fark, depodaki son commit'teki 1.5.0 belgesiyle şema şema ve uç uç karşılaştırılarak çıkarıldı. Kaldırılan uç ya da şema yok.
- Dosya backend'in gönderdiği haliyle konuldu; satır biçimi farklı olduğu için git farkı büyük görünüyor.

| Tür | 1.6.0 + 1.7.0'da |
|---|---|
| Yeni uçlar | `GET /journeys/{id}/places-ahead`, `POST /journeys/{id}/road-reports`, `GET /journeys/{id}/road-reports-ahead`, `DELETE /road-reports/{id}`, `POST /road-reports/{id}/votes`, `POST /stations/{id}/charge-feedback`, `GET /brand-logos/{file}`, **kapalı:** `GET /enforcement-points/map`, `GET /journeys/{id}/enforcement-ahead` |
| Yeni şemalar | `ImageAttribution`, `RecentReports`, `StationReportKind`, `PlaceAhead`, `PlacesAhead`, `RoadReport`, `RoadReportCreate`, `RoadReportKind`, `LonLat`, kapalı: `EnforcementPoint`, `EnforcementKind`, `EnforcementAheadList` |
| Değişen şemalar | `VehicleVariant` ve `UserVehicle` + `image_attribution` (dolu `image_url`, Wikimedia Commons); `StationDetail` + `last_successful_charge_at`, `recent_reports`, `last_charged_at` saat başına yuvarlı; `Evse.status_observed_at` 15 dk kuralı; `Place` + `brand`; `PlaceCategory` + `fuel`; `PlanWarning` + `reason`, `waypoint_index`; `AppConfig` + `enforcement_countries` ve yeni `features` anahtarları; `ChargingNetwork.logo_url` artık `/brand-logos` da olabilir; `OsmExport` + `enforcement_points` |
| Değişen uçlar | `GET /journeys/{id}/events` + `road_report` olayı; `POST /stations/{id}/reports` sınırı (saatte 10) ve `StationReportKind`; `POST /journeys/{id}/actions` (`finish_charging` 2 dakikadan kısaysa sayılmaz) |
| Yeni `features` | `charge_feedback`, `recent_reports`, `vehicle_images`, `road_reports`, `enforcement_points` (kapalı), `live_availability` (kapalı) |

## Bugünkü uygulamayı etkileyenler (kodda doğrulandı)

Uygulama çökmüyor ve hiçbir ekran boş kalmıyor. Bir lisans sorunu ve bir yanıltıcı metin var.

1. **Araç görseli atfı — istemcide yapılmayacak (proje sahibi, 2026-12-30: "arka planda halledildi").**
   Aşağıdaki tespit kayıt için duruyor; iş planından çıkarıldı.
   **Tespit:** `image_url` artık dolu gelebiliyor: Wikimedia Commons fotoğrafı.
   Yanında `image_attribution` göstermek lisans koşulu.
   - Uygulama görseli dört yerde gösteriyor: `VehicleCard` (ana sayfa), `VehicleListCard`, `VehicleSettingsPage` ve `CatalogList`.
   - Atıf hiçbirinde yok. DTO alanı okumuyor, Domain'de karşılığı da yok.
   - `features.vehicle_images` istemcide denetlenmiyor.
   - Backend görselleri doldurduğu anda TestFlight'taki sürüm de fotoğrafları atıfsız gösterir. Ya atıf hızla eklenmeli ya da backend bu sürüm için `image_url`'yi boş bırakmalı.
2. **"Son doğrulama" metni yanıltıcı.** İstasyon detayının altı `last_verified_at` için "Son doğrulama: 12 Ara 2026" yazıyor.
   Sözleşme alanın cihazın çalıştığını doğrulamadığını söylüyor ve "Kaynak listesinde son görülme" metnini öneriyor. Yalnızca metin değişikliği.
3. **15 dakika kuralı (`unknown`).** Doğrulaması eskiyen canlı durum `unknown` geliyor.
   - İstemci `unknown`'u ve tanımadığı her değeri gri nokta ve "Durum bilinmiyor" olarak gösteriyor (`StationSummaryMapper.availability`). Doğru.
   - Sonuç: canlı verisi seyrek gelen istasyonlarda yeşil ve kırmızı noktalar griye dönecek. Bu davranış değişikliği, hata değil.
4. **`fuel` kategorisi.** `AppConfig.place_categories` tanınmayan değeri atıyor (`compactMap`). Yer önerilerinde `category` düz metin.
   Bozulma yok. Arama ekranındaki "Akaryakıt" kutucuğu bugün metin aramasıyla çalışıyor. Gerçek kategoriye geçmek Domain'deki `PlaceCategory`'ye `fuel` eklemeyi gerektiriyor.
5. **Canlı akışta `road_report`.** `RemoteJourneyLiveUpdates.deliver` tanımadığı olayı `default: return false` ile yok sayıyor. Akış kapanmıyor, yoklamaya da düşmüyor.
6. **`last_charged_at` yuvarlanması.** Alan uygulamada hiç okunmuyor ve gösterilmiyor. "Az önce" gibi bir metin yok. Gösterilecekse dakika yazılmamalı ("son 1 saatte", "bugün").
7. **`no_road_route` nedeni.** Plan hâlâ genel "Bu rota için plan bulunamadı" mesajını gösteriyor. Yeni `reason` ve `waypoint_index` okunmuyor; bozulma yok.
8. **İstasyon sorun bildirimi.** `POST /stations/{id}/reports` iOS'ta hiç bağlı değil. `StationReportKind` değişikliği bir şeyi etkilemiyor.
9. **Ağ logoları.** `logo_url` hazır adres olarak geliyor; `/brand-logos` adresleri ek iş istemiyor (`https` doğrulaması yeterli).

## Önerilen sıra

| # | İş | Kısa plan | Bağımlılık / karar |
|---|---|---|---|
| ~~1~~ | ~~Araç görseli atfı~~ — **yapılmayacak** (proje sahibi, 2026-12-30: arka planda halledildi) | `image_attribution` DTO → Domain (`Vehicle`, `VehicleVariant` + atıf modeli); görselin altında küçük metin, dokununca Commons sayfası; görsel yoksa çizim | **Domain modeli değişir: proje sahibinin onayı gerekir (CLAUDE.md 2.6).** Atfın yeri (görselin altı mı, dokununca mı) tasarım kararı |
| 2 | Küçük uyumlar — **yapıldı (Adım 159)** | "Kaynak listesinde son görülme" metni; `PlaceCategory.fuel` ve "Akaryakıt" kutucuğunun gerçek kategoriye geçmesi; `no_road_route` `reason` ile hangi noktanın sorunlu olduğunu söyleyen mesaj | `fuel` Domain değişikliği (onay). Mesaj metinleri proje sahibinin onayına açık |
| 3 | Şarj sonrası ve istasyon güveni (B-43, B-44, B-45) — **yapıldı (Adım 164)** | Duraktan ayrılırken "Cihaz sorunsuz çalıştı mı?" (`charge-feedback`, yanıt yoksa istek yok); istasyon detayında "Son şarj: bugün / son 1 saatte" ve "Son başarılı şarj"; `recent_reports` özeti ("Son 7 günde 3 kişi arıza bildirdi") | Üç ayrı bayrak (`charge_feedback`, `last_charged`, `recent_reports`). Soru kartının yeri ve metni ürün kararı |
| 4 | Rota üzerinde yer arama (B-49b) — **yapıldı (Adım 165)** | `RoutePlaceSearch` bugün aracın önündeki tek noktanın çevresinde arıyor ve istemcide süzüyor; `places-ahead` ile değiştirilir (`q` veya `category`, `409 off_route` ve `plan_unavailable` eşlemesi, `route_basis.plan_id` değişince yeniden arama) | Bağımsız; navigasyon dosyalarına dokunur |
| 5 | Yol bildirimleri (B-50) | Bildirme düğmesi ve türleri, `road-reports-ahead` + SSE `road_report`, "Hâlâ orada mı?" oyu, geri alma | Plan proje belleğinde (road-reports-plan), proje sahibinin onayını bekliyor. Kayıtlı kullanıcıya açık. Radar (`speed_camera`) backend'de kapalı |
| — | Sabit denetim noktaları (B-51) | — | **Bekliyor:** hukuki görüş; `features.enforcement_points` kapalı, uç `422 not_available` |
| — | Canlı soket durumu | — | **Bekliyor:** `features.live_availability` kapalı |

**Sıra önerisi:** 1 iş planından çıkarıldı (proje sahibi, 2026-12-30). 2 küçük işler. 3, 4 ve 5 birbirinden bağımsız; dosyaları çakışmadığı için 3 ile 4 paralel yürüyebilir.

## Talep listesinin durumu ([backend-talepleri-guncel-2026-12-25.md](backend-talepleri-guncel-2026-12-25.md))

| Madde | Durum | Not |
|---|---|---|
| B-24 Yasal metinler | Açık (veri) | Sözleşme değişmedi; metinlerin yayımlanıp yayımlanmadığı test ortamında denenmeli |
| B-07 SMS test ortamında | Açık (soru) | 1.7.0'da yanıt yok |
| B-51 Sabit EDS noktaları | **Hazır, kapalı** | Uçlar ve `enforcement_countries` var; hukuki görüş bekliyor |
| B-49a Yakıt kategorisi | **Kapandı** | `fuel` ve `Place.brand` |
| B-49b Kalan rotada yer arama | **Kapandı** | `GET /journeys/{id}/places-ahead` |
| B-50 Yol bildirimleri | **Kapandı** (radar hariç) | `speed_camera` kapalı; `camera_type` hep null |
| B-18 Görsel, logo, canlı doluluk | **Kısmen** | Araç görseli ve atfı geldi; logolar `/brand-logos` ile; canlı doluluk (`live_availability`) kapalı |
| B-42 İstasyon alanlarının doluluğu | Kısmen | `last_verified_at` kaynağı ve sıklığı yazıldı (EPDK 6 saat, OCM günde bir); doluluk oranları gerçek veride denenmeli |
| B-43 `last_charged_at`, `last_verified_at` anlamı | **Kapandı** | Saat başına yuvarlama, 2 dakika alt sınırı, önerilen metin |
| B-44 Şarj sonucu geri bildirimi | **Kapandı** | `POST /stations/{id}/charge-feedback`, `last_successful_charge_at` |
| B-45 Son sorun bildirimleri | **Kapandı** | `StationDetail.recent_reports` (en az iki kullanıcı) |
| B-41 `no_road_route` nedeni | **Kapandı** | `reason`, `waypoint_index` |
| B-33 Kayıtlı yer ve planlarda sağlayıcı şartları | Açık | Yanıt yok |
| B-46 Erişim türünün ayrıntısı | Açık | `access_type` değişmedi |
| B-47 Konum doğruluğu | Açık | |
| B-34 İstasyon fotoğrafı | Açık | Bayrak (`station_photos`) önceden vardı; şema değişmedi |
| B-36, B-38, B-39, B-40, B-48 | Açık (ileride) | |
| B-20, B-21 İstasyon olanakları | Yeniden sınanacak | Sözleşmede değişiklik yok |

Uzun rota planlarında karşı yöndeki istasyon yüzünden sonuçsuz kalma hatası backend'de düzeltildi (1.7.0 notu). İstemcide değişiklik gerekmiyor.
