# Rota planlama tercihleri

İstemci: `RoutePreferencesStoring` (Domain), `UserDefaultsRoutePreferencesStore`
(`Packages/Services/Sources/RoutePlanningService`).

**Durum:** Tercihler şimdilik **cihazda** (`UserDefaults`, anahtar `onsarj.routePreferences`) saklanır.
Tercihler kullanıcıya aittir (araca değil). Backend'e taşındığında aşağıdaki biçim önerilir; cihazdaki
kayıt biçimi de bununla aynıdır, böylece taşıma bir kerelik yüklemeyle yapılabilir.

## Uç noktalar (öneri)

| Yöntem | Yol | Gövde | Yanıt |
|---|---|---|---|
| `GET` | `/me/route-preferences` | — | `200` Tercihler (kayıt yoksa varsayılanlar) |
| `PUT` | `/me/route-preferences` | Tercihler | `200` Tercihler |

İstemcide kaydet düğmesi yoktur; her değişiklik hemen gönderilir. `PUT` tercihlerin tamamını değiştirir.

## Biçim

```json
{
  "chargeStops": "fewer",
  "avoid": ["tolls", "ferries"],
  "preferredNetworks": ["4e0c7a10-0000-4000-8000-000000000001", "4e0c7a10-0000-4000-8000-000000000002"],
  "avoidedNetworks": ["4e0c7a10-0000-4000-8000-000000000013"],
  "avoidedStationIds": ["st_050"]
}
```

| Alan | Tip | Zorunlu | Açıklama | Geçerli değerler |
|---|---|---|---|---|
| `chargeStops` | string | evet | Şarj durağı sıklığı. Varsayılan `optimal`; tanınmayan değer istemcide `optimal` | `optimal`, `fewer`, `fewest` |
| `avoid` | string[] | evet | Kaçınılan yol türleri; sırasızdır. Tanınmayan değer istemcide atlanır | `tolls`, `highways`, `ferries`, `borders` |
| `preferredNetworks` | string[] | evet | Tercih edilen şarj ağlarının kimlikleri (`charging-networks.md`), **ekleme sırasıyla** | |
| `avoidedNetworks` | string[] | evet | Kaçınılan şarj ağlarının kimlikleri, ekleme sırasıyla | |
| `avoidedStationIds` | string[] | hayır | Her yolculukta kaçınılan istasyonlar ([stations.md](stations.md) kimlikleri), ekleme sırasıyla. Yalnızca plandaki "Durağı düzenle" → "Her zaman" ile eklenir; plan seçeneklerinin "Şarj ağları" sayfasında kaldırılır. Alan Adım 56'da eklendi: önceki cihaz kayıtlarında yoktur, istemci boş liste okur. Backend yokluğu boş liste saymalıdır | |

## Doğrulama kuralları

- Bir ağ aynı anda hem `preferredNetworks` hem `avoidedNetworks` içinde olamaz.
- Bir listede aynı kimlik iki kez bulunamaz (`avoidedStationIds` dahil).
- İstemci okurken bu kuralları kendisi de uygular: tekrar edenlerden ilki kalır; iki listede geçen ağ
  yalnızca tercih edilenlerde kalır. Backend aynı kuralları uygulamalı veya `422 invalid_value` dönmelidir.
- UUID olmayan ağ kimliği (sözleşmeden önceki `net_*` fixture kimlikleri) okunurken bir kez silinir ve tercihler
  yeniden yazılır (API-4).
- Katalogda artık bulunmayan ağ kimliği listeden **silinmez**; istemci onu "Bilinmeyen ağ" olarak gösterir
  ve kullanıcı kaldırabilir. Kaldırılmış istasyon kimliği de silinmez; istemci adını istasyon detayından
  (`GET /stations/{id}`) çözer, çözülemezse "Bilinmeyen istasyon" gösterir.

## Kaldırılan alan: güçlü tercih

Önceden tercih edilen her ağ `{"id": "...", "isStrong": true}` nesnesiydi ("güçlü tercih", kalp).
Özellik kaldırıldı (Adım 38): `preferredNetworks` artık **düz kimlik listesidir**. İstemci eski biçimdeki
cihaz kayıtlarını okurken yalnızca `id`'yi alır. Backend `isStrong` alanını beklememeli ve göndermemelidir.
