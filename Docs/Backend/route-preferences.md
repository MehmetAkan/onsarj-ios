# Rota planlama tercihleri

**Durum:** Bağlı (Adım 65, API-5). Sözleşme: `GET`/`PUT /me/route-preferences`, şema `RoutePreferences`
([onsarj-api.json](onsarj-api.json)). İstemci: `RoutePreferencesStoring` (Domain), `RemoteRoutePreferencesStore`,
`UserRoutePreferencesDTO` (`Packages/Services/Sources/RoutePlanningService`). Debug'da `-onsarjBackend fixture` ile
`FixtureRoutePreferencesBackend`.

Tercihler kullanıcıya aittir (araca değil). İki istek de oturumun token'ıyla gider; misafir oturumu da kaydedebilir
(gerçek ortamda doğrulandı, `api-inceleme.md` 10.4).

## Uç noktalar

| Yöntem | Yol | Gövde | Yanıt |
|---|---|---|---|
| `GET` | `/me/route-preferences` | — | `200 RoutePreferences` (kayıt yoksa varsayılanlar) |
| `PUT` | `/me/route-preferences` | `RoutePreferences` | `200 RoutePreferences` (sunucunun düzelttiği hal) |

İstemcide kaydet düğmesi yoktur. Her değişiklik ekranda hemen görünür; kayıtlar ~500 ms bekleyip birleşir, yeni
değişiklik bekleyen ya da süren isteği iptal eder. `PUT` nesnenin **tamamını** gönderir (eksik alan varsayılana
döner); yanıttaki düzeltilmiş hal ekrana yansır. Kayıt başarısızsa ekran son saklanan hale döner ve "Değişiklik
kaydedilemedi" şeridi görünür.

## Biçim (sözleşme)

```json
{
  "charge_stops": "fewer",
  "avoid": ["tolls", "ferries"],
  "preferred_network_ids": ["4e0c7a10-0000-4000-8000-000000000001"],
  "avoided_network_ids": ["4e0c7a10-0000-4000-8000-000000000013"]
}
```

| Alan | Tip | Açıklama | Geçerli değerler |
|---|---|---|---|
| `charge_stops` | string | Şarj durağı sıklığı; tanınmayan değer istemcide `optimal` | `optimal`, `fewer`, `fewest` |
| `avoid` | string[] | Kaçınılan yol türleri; tanınmayan değer istemcide atlanır | `tolls`, `highways`, `ferries`, `borders`, `unpaved` (1.5.0; "Toprak yolu en aza indir": sağlayıcıda en iyi çaba, başka yol yoksa rota toprak yol içerebilir) |
| `preferred_network_ids` | uuid[] | Tercih edilen şarj ağları, ekleme sırasıyla; en çok 50 | |
| `avoided_network_ids` | uuid[] | Kaçınılan şarj ağları, ekleme sırasıyla; en çok 50 | |

**Düzeltme (sunucu):** tekrar eden kimlikler atılır; iki listede birden geçen ağ tercih edilende kalır. İstemci aynı
kuralı kendisi de uygular (`RoutePreferences`) ve yanıtı esas alır.

## Kalıcı kaçınılan istasyonlar ve son bilinen değer (API-6e)

- **Kalıcı kaçınılan istasyonlar** (plandaki "Durağı düzenle" → "Her zaman", Şarj ağları sayfası): hesapta,
  `avoided_station_ids` (en çok 50). `PUT` nesnenin tamamını değiştirdiği için alan **her istekte** gönderilir;
  göndermeyen istek başka cihazın kaydettiği istasyonları silerdi (`api-inceleme.md` 11.4/2).
- **Çevrimdışı:** kayıt yapılamaz; ekran değişikliği geri alır ve "Değişiklik kaydedilemedi" gösterir (istasyon
  eklemek ve çıkarmak dahil).
- **Son bilinen değer:** backend'den okunan ya da saklanan son hal uygulama açık kaldıkça bellekte tutulur. Okuma
  başarısızsa o kullanılır; hiç yoksa plan seçenekleri "Tercihler yüklenemedi" ve "Tekrar dene" gösterir, düzenleme
  kapalıdır (varsayılanları göstermek, nesnenin tamamını gönderen bir sonraki kayıtla backend'deki kaydı ezerdi). Plan
  sonucu da aynı durumda "Tekrar dene" ile hata gösterir. Değişmemiş hal için istek atılmaz.

Okuma zamanları: açılışta oturum hazır olunca bir kez ve plan seçenekleri (ya da Ayarlar'daki tercih sayfaları) her
açıldığında.

## Tek seferlik geçiş (cihazdaki eski kayıt)

API-5'ten önce tercihler, API-6e'ye kadar da kalıcı kaçınılan istasyonlar cihazda saklanıyordu
(`UserDefaultsRoutePreferencesStore`, anahtar `onsarj.routePreferences`, `camelCase` biçim: `chargeStops`, `avoid`,
`preferredNetworks`, `avoidedNetworks`, `avoidedStationIds`). Okumada cihazda kayıt varsa:

| Backend yanıtı (`GET`) | Yapılan |
|---|---|
| `updated_at: null` (kayıt yok) | Cihazdaki tercihler ve istasyonlar `PUT` ile taşınır |
| `updated_at` dolu | Backend'in tercihleri kalır; istasyonlar birleşir (önce backend'dekiler, en çok 50) ve `PUT` ile saklanır |

Birleşen hal backend'dekiyle aynıysa istek atılmaz. Başarılı taşımadan sonra cihazdaki kayıt silinir; cihaza bir daha
yazılmaz. Taşıma başarısızsa cihazdaki kayıt kalır, okuma birleşmiş hali döner ve sonraki okumada yeniden denenir.
`updated_at` sayesinde "kayıt yok" ile "varsayılanlar saklanmış" ayrılır (`api-inceleme.md` 10.3 çözüldü). UUID
olmayan eski ağ kimlikleri (`net_*`) okunurken atılır (API-4).

**Fixture** (`FixtureRoutePreferencesBackend`): `GET` kayıt yokken varsayılanları ve `updated_at: null` döner; `PUT`
en çok 50 istasyonu kabul eder, tekrarları atar ve `updated_at` ile döner. Fixture istasyon kimlikleri UUID olmadığı
için (`st_001`) istasyon kimliğinin biçimi ve varlığı denetlenmez; gerçek backend bilinmeyen istasyonda `422` döner.

## Kaldırılan alan: güçlü tercih

Önceden tercih edilen her ağ `{"id": "...", "isStrong": true}` nesnesiydi ("güçlü tercih", kalp). Özellik kaldırıldı
(Adım 38). İstemci eski biçimdeki cihaz kayıtlarını okurken yalnızca `id`'yi alır.
