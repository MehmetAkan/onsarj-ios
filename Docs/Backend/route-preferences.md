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
| `avoid` | string[] | Kaçınılan yol türleri; tanınmayan değer istemcide atlanır | `tolls`, `highways`, `ferries`, `borders` |
| `preferred_network_ids` | uuid[] | Tercih edilen şarj ağları, ekleme sırasıyla; en çok 50 | |
| `avoided_network_ids` | uuid[] | Kaçınılan şarj ağları, ekleme sırasıyla; en çok 50 | |

**Düzeltme (sunucu):** tekrar eden kimlikler atılır; iki listede birden geçen ağ tercih edilende kalır. İstemci aynı
kuralı kendisi de uygular (`RoutePreferences`) ve yanıtı esas alır.

## Cihazda kalanlar

- **Kalıcı kaçınılan istasyonlar** (plandaki "Durağı düzenle" → "Her zaman"): sözleşmede alanı yok; cihazda
  (`UserDefaultsRoutePreferencesStore`, anahtar `onsarj.routePreferences`, alan `avoidedStationIds`) kalır. Yalnızca
  istasyon listesi değiştiyse istek atılmaz. Backend'e taşınması API-6'da konuşulacak (`api-inceleme.md` 10.2).
- **Son bilinen değer:** backend'den okunan ya da saklanan son hal uygulama açık kaldıkça bellekte tutulur. Okuma
  başarısızsa o kullanılır; hiç yoksa plan seçenekleri "Tercihler yüklenemedi" ve "Tekrar dene" gösterir, düzenleme
  kapalıdır (varsayılanları göstermek, nesnenin tamamını gönderen bir sonraki kayıtla backend'deki kaydı ezerdi). Plan
  sonucu da aynı durumda "Tekrar dene" ile hata gösterir.

Okuma zamanları: açılışta oturum hazır olunca bir kez ve plan seçenekleri (ya da Ayarlar'daki tercih sayfaları) her
açıldığında.

## Tek seferlik geçiş (cihazdaki eski kayıt)

API-5'ten önce tercihler cihazda saklanıyordu (aynı anahtar, `camelCase` biçim: `chargeStops`, `avoid`,
`preferredNetworks`, `avoidedNetworks`). Okumada cihazdaki kaydın backend alanları varsayılan değilse:

| Backend yanıtı | Yapılan |
|---|---|
| Varsayılanlar | Kayıt yok sayılır; cihazdaki değerler `PUT` ile taşınır |
| Varsayılandan farklı | Backend kazanır; cihazdaki değerler atılır |

İki durumda da cihazdaki kaydın backend alanları silinir, istasyonlar kalır. Taşıma başarısızsa cihazdaki kayıt kalır
ve sonraki okumada yeniden denenir. **Sınır:** backend "kayıt yok" ile "varsayılanlar saklanmış"ı ayırt ettirmez;
kullanıcı başka bir cihazda tercihlerini bilerek varsayılana döndürdüyse bu cihazdaki eski kayıt onları bir kez ezer
(`api-inceleme.md` 10.3). UUID olmayan eski ağ kimlikleri (`net_*`) okunurken zaten atılır (API-4).

## Kaldırılan alan: güçlü tercih

Önceden tercih edilen her ağ `{"id": "...", "isStrong": true}` nesnesiydi ("güçlü tercih", kalp). Özellik kaldırıldı
(Adım 38). İstemci eski biçimdeki cihaz kayıtlarını okurken yalnızca `id`'yi alır.
