# Garaj ve sürüş profilleri

Yetkili kaynak sözleşmedir: `Docs/Backend/onsarj-api.json` (K-10). Bu belge iOS'un sözleşmeyi nasıl kullandığını
anlatır. API-3'ten (2026-12-12) önceki öneri biçimi (camelCase alanlar, `connectors` güncellemesi, "en son eklenen
varsayılan olur" silme kuralı, istemcide hesaplanan menzil) kaldırıldı.

İstemci:
- Domain: `VehicleRepository`, `Vehicle`, `DrivingProfile`, `DrivingProfileDraft`, `VehicleUpdate`,
  `VehicleRepositoryError`.
- `Packages/Services/Sources/VehicleService`: `RemoteVehicleRepository`, `VehicleRequests`, `VehicleErrorMapper`,
  DTO'lar (`UserVehicleDTO`, `DrivingProfileDTO`, `VehicleRequestDTOs`) ve `VehicleMapper`.
- Ekranlar: `GarageFeature` (Araçlarınız, Araç ekle, Araç ayarları, Sürüş profilleri, profil formu) ve ana sayfadaki
  araç kartı (`HomeMapFeature`).

## Uç noktalar

Hepsi oturum token'ı ister (misafir de olur).

| Yöntem | Yol | Gövde | Yanıt | iOS |
|---|---|---|---|---|
| `GET` | `/me/vehicles` | — | `200 {vehicles: [UserVehicle]}` | Kart, Araçlarınız, Araç ayarları (araç listeden seçilir) |
| `POST` | `/me/vehicles` | `UserVehicleCreate` | `201 UserVehicle` | Varyant satırına dokunmak |
| `PATCH` | `/me/vehicles/{id}` | `UserVehicleUpdate` | `200 UserVehicle` | Ad, boya, bozulma, etkin profil, varsayılan araç |
| `DELETE` | `/me/vehicles/{id}` | — | `204` | Araç ayarları → Aracı sil |
| `POST` | `/me/vehicles/{id}/driving-profiles` | `DrivingProfileInput` | `201 UserVehicle` | Profil ekle |
| `PUT` | `/me/vehicles/{id}/driving-profiles/{profile_id}` | `DrivingProfileInput` | `200 UserVehicle` | Profil formu, değer modalı (tüketim, hız) |
| `DELETE` | `/me/vehicles/{id}/driving-profiles/{profile_id}` | — | `200 UserVehicle` | Profili sil |

`GET /me/vehicles/{id}` kullanılmıyor: araç ayarları aracı listeden alıyor, her yazma aracın tamamını döndürüyor.

## İstek gövdeleri

**Araç ekleme** (`UserVehicleCreate`), her eklemede aynı:

```json
{ "variant_id": "…", "color_hex": "#F2F2F2", "is_default": true }
```

- Boya bizim beyazımız (`VehiclePaint.white`). Backend'in varsayılanı saf beyaz ve boya listemizde yok; gönderilmezse
  araç ayarlarında hiçbir boya seçili görünmezdi (`api-inceleme.md` 8.2).
- `is_default: true`: yeni eklenen araç etkin olur.

**Araç güncelleme** (`UserVehicleUpdate`), yalnızca değişen alan gider:

| Alan | Ekran | Not |
|---|---|---|
| `nickname` | Ad | Boş dizge adı kaldırır |
| `color_hex` | Boya rengi | `VehiclePaint` listesinden, `#RRGGBB` |
| `battery_health_percent` | Batarya bozulması | Bozulma `100 − sağlık`; sağlık 50–100 |
| `active_profile_id` | Profil çipleri | |
| `is_default` | Araçlarınız'da araca dokunmak | Yalnızca `true` gönderilir |

**Profil** (`DrivingProfileInput`): `{name, consumption_kwh_per_100km, max_speed_kmh}`. Sınırlar: ad 1–40 karakter,
tüketim 5–50, hız 50–250 (Domain'de aynı sınırlar; istemci geçersiz değeri göndermez). Standart profil güncellenirken
ad değişmeden gönderilir; test ortamı kabul ediyor.

## Yanıt eşlemesi (`UserVehicle` → `Vehicle`)

| Alan | iOS |
|---|---|
| `battery_capacity_kwh` | `batteryCapacityKwh`. **Sağlık uygulanmış** değer: sağlık 100 → 60,5, sağlık 80 → 48,4 (test ortamında doğrulandı). Menzil hesabı sağlığı ikinci kez uygulamaz. |
| `range_km`, `consumption_wh_per_km` | Kullanılmıyor. Kart menzili batarya yüzdesiyle değiştiği için istemcide hesaplanır: `kapasite × yüzde ÷ etkin profilin tüketimi`. |
| `consumption_multiplier` | DTO'da çözülüyor, Domain'e taşınmıyor ve gösterilmiyor. |
| `connectors` | Salt okunur; tanınmayan tür atlanır. Güncelleme alanı yok (`api-inceleme.md` 8.4). |
| `image_url` | `http(s)` ise `AsyncImage` ile gösterilir; yoksa görselsiz kart. Test ortamında hiçbir araçta yok (8.3). **1.6.0:** dolu gelebilir; yanında `image_attribution` gösterilmesi zorunlu, istemcide henüz yok ([api-1.7.0-uyum.md](api-1.7.0-uyum.md) madde 1). |
| `body_type` | Tanınmayan değer `other` olur. |
| `color_hex` | `#RRGGBB` olmalı, değilse kayıt hatalı sayılır. |
| `driving_profiles`, `active_profile_id` | Tam olarak bir standart profil olmalı. `active_profile_id` yoksa veya bilinmiyorsa standart profil etkin sayılır. Standart profilin kimliği test ortamında aracın kimliğiyle aynı geliyor (8.6). |
| `created_at`, `variant_id` | Çözülüyor, ekranda kullanılmıyor. |

Zorunlu alan eksikse veya değer geçersizse tek hatalı kayıt listenin tamamını düşürür ve ekran yükleme hatası
gösterir. Günlüğe yalnızca alan adı ve aracın kimliği yazılır.

## Kurallar

- **Varsayılan araç:** her zaman tam olarak bir tanedir. İlk araç kendiliğinden varsayılan olur.
- **Silme:** silinen araç varsayılansa kalanların **en eskisi** (`created_at`) varsayılan olur. Bu backend kuralıdır;
  iOS bir şey hesaplamaz, silmeden sonra listeyi yeniden okur.
- **Garaj ve profil sınırları:** `app-config.limits.max_vehicles` ve `max_profiles`. İstemci sınırı önceden
  denetlemez, backend'in `409` yanıtını gösterir. Sayı yapılandırmadan okunur; yapılandırma alınamadıysa sayısız
  metin gösterilir.
- **Batarya yüzdesi** cihazda kalır, backend'e gitmez.

## Hata eşlemesi

Metin `error.code`'dan seçilir; `message` kullanıcıya gösterilmez.

| HTTP / `code` | iOS (`VehicleRepositoryError`) | Ekranda |
|---|---|---|
| `409 garage_full` | `garageFull` | "En çok N araç ekleyebilirsin" (N yoksa "Araç sınırına ulaştın") |
| `409 profiles_full` | `profilesFull` | "En çok N profil ekleyebilirsin" (N yoksa "Profil sınırına ulaştın") |
| `409 duplicate_profile_name` | `duplicateProfileName` | Profil formunda ad alanının altında |
| `409 cannot_delete_standard_profile` | `cannotDeleteStandardProfile` | "Standart profil silinemez" |
| `422`, `fields.variant_id` | `variantNotFound` | "Araç eklenemedi" |
| `422`, `fields.name` / `consumption_kwh_per_100km` / `max_speed_kmh` | `invalidValue(…)` | Profil formunda ilgili alanın altında (değer modalında genel uyarı) |
| `422`, diğer alanlar | `invalidValue(…)` | "Değişiklik kaydedilemedi" |
| `404` | `vehicleNotFound` / `profileNotFound` / `variantNotFound` | "Değişiklik kaydedilemedi" |
| tanınmayan kod, bağlantı yok | `APIError` olduğu gibi | "Değişiklik kaydedilemedi"; listede "Tekrar dene" |

Tanınmayan sunucu hatasında kod, `message` ve `X-Request-ID` yalnızca günlüğe yazılır, gövde yazılmaz.

**Başarısız yazma:** ekran değeri hemen gösterir (çip, boya). İstek başarısız olursa değer eskisine döner ve
"Değişiklik kaydedilemedi" çıkar. Çevrimdışı önbellek yok: bağlantı yokken liste yükleme hatası ve "Tekrar dene"
gösterir.

## Fixture (yalnızca Debug, `-onsarjBackend fixture`)

`FixtureVehicleBackend` (`Fixtures/`) sözleşmedeki uç noktaları `FixtureTransport` üzerinde bellekte bir backend
gibi uygular: aynı doğrulamalar, aynı hata kodları, aynı silme kuralı. Fixture'da sınır 10 araç ve 10 profildir.
Kapasite `nominal × sağlık` olarak türetilir, `range_km` ve `consumption_wh_per_km` standart profilden hesaplanır.
Başlangıç aracı BYD Dolphin 2023: sağlık 95, kapasite 57,5 kWh, profiller Standart (17,8 · 120) ve Otoyol (20,5 · 130).

`-onsarjFixtureScenario`:
- `default`: başlangıç aracı, görselli;
- `noImage`: aynı araç, görselsiz;
- `noVehicles`: boş garaj;
- `failure`: `GET /me/vehicles` `503 service_unavailable` döner.

Debug ve Release derlemesinin varsayılanı gerçek backend'dir.
