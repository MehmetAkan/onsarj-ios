# Araç kataloğu

Yetkili kaynak sözleşmedir: `Docs/Backend/onsarj-api.json` (K-10). API-3'ten (2026-12-12) önceki öneri biçimi
(camelCase alanlar, `logoUrl`, `/models/{modelId}/variants` yolu) kaldırıldı.

İstemci:
- Domain: `VehicleCatalog`, `VehicleBrand`, `VehicleModel`, `VehicleVariant`.
- `Packages/Services/Sources/VehicleService`: `RemoteVehicleCatalog` (yanıtlar bellekte), `VehicleRequests`, DTO'lar
  (`VehicleCatalogDTOs`) ve `VehicleCatalogMapper`.
- Ekran: `GarageFeature` "Araç ekle" akışı. Marka → model → varyant ilerler; varyanta dokunmak aracı o varyanttan
  ekler (`vehicles.md` → `POST /me/vehicles`).

## Uç noktalar

Token istemez (`security: []`).

| Yöntem | Yol | Yanıt |
|---|---|---|
| `GET` | `/vehicle-catalog/brands` | `200 {brands: [VehicleBrand]}` |
| `GET` | `/vehicle-catalog/brands/{brand}/models` | `200 {models: [VehicleModel]}` |
| `GET` | `/vehicle-catalog/brands/{brand}/models/{model}/variants` | `200 {variants: [VehicleVariant]}` |

`{brand}` marka kimliği, `{model}` model kimliğidir (test ortamında slug: `byd`, `atto-3`). Yol parçası yüzde
kodlamayla gönderilir.

**Önbellek:** `RemoteVehicleCatalog` her yanıtı uygulama açık kaldığı sürece bellekte tutar (markalar bir kez, her
marka ve model için bir kez). Başarısız yanıt tutulmaz; "Tekrar dene" yeniden ister. Cihaza yazılmaz.

**Marka araması istemcidedir:** Türkçe kurallarıyla büyük/küçük harf ve aksan duyarsız "içerir" eşleşmesi.
Backend'den arama uç noktası beklenmez.

## Eşleme

| Şema | Alan | iOS |
|---|---|---|
| `VehicleBrand` | `id`, `name`, `model_count` | Zorunlu. Logo alanı yok; satırda genel simge (`api-inceleme.md` 2.3). |
| `VehicleModel` | `id`, `brand_id`, `name`, `variant_count`, `body_type` | Tanınmayan kasa tipi `other`. |
| `VehicleVariant` | `variant` | Ad; boşsa satırda yalnızca özet görünür ("2024 · 60,5 kWh · Type 2, CCS2"). |
| | `model_year`, `battery_capacity_kwh`, `connectors`, `max_ac_power_kw`, `max_dc_power_kw` | Özet ve araç bilgisi. Tanınmayan konektör atlanır. |
| | `consumption_wh_per_km` | **÷ 10**, bir ondalığa yuvarlanır: 183 Wh/km → 18,3 kWh/100 km (referans tüketim). |
| | `image_url` | `http(s)` ise satırda küçük görsel; test ortamında hiçbir varyantta yok (8.3). **1.6.0:** artık dolu gelebilir (Wikimedia Commons) ve yanında `image_attribution` (`text`, `license`, `source_url`) gösterilmesi lisans koşuludur; istemci atfı henüz okumuyor ([api-1.7.0-uyum.md](api-1.7.0-uyum.md) madde 1). |
| | `attribution` | Kırpılır; boşsa `nil`. Listenin altında küçük ikincil metin: "Veri: …". Farklı her atıf bir kez, ilk görüldüğü sırayla. |
| | `range_km`, `data_quality`, `revision`, `source`, `make`, `model` | Çözülüyor, ekranda kullanılmıyor. |

Zorunlu alan eksikse eşleme, kaydın türünü, sırasını ve alanın JSON adını taşıyan hata verir; ekran "Katalog
yüklenemedi" ve "Tekrar dene" gösterir.

Test ortamında `source: "openev"` olan varyantların atfı "OpenEV Data (CDLA-Permissive-2.0)", `curated` olanlarınki
`null`.

## Fixture (yalnızca Debug, `-onsarjBackend fixture`)

`FixtureVehicleBackend` katalog uç noktalarını sözleşme biçimindeki JSON'dan karşılar
(`FixtureVehicleCatalogJSON.swift` ve `FixtureVehicleCatalogMoreVariantsJSON.swift`): 10 marka, 20 model. Markalar
Türkçe sıralı döner, bilinmeyen marka `404` olur. Varyantlar modele `make` ve `model` adlarıyla bağlıdır ve yıla göre
yeniden eskiye sıralanır. BYD, Hyundai, Kia ve MG varyantları `openev` atıflı, diğerleri `curated`. Renault Zoe'nun
ilk varyantının adı bilerek boştur.
